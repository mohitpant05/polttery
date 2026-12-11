package session_test

import (
	"context"
	"encoding/base64"
	"errors"
	"net/http"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"

	"farmops/internal/platform/auth/session"
	"farmops/internal/platform/testdb"
)

func fixture(t *testing.T) (pool *pgxpool.Pool, userID, tenantID uuid.UUID) {
	t.Helper()
	pool = testdb.New(t, testdb.Options{})
	ctx := context.Background()
	if err := pool.QueryRow(ctx, `INSERT INTO tenants (name) VALUES ('T') RETURNING id`).Scan(&tenantID); err != nil {
		t.Fatal(err)
	}
	if err := pool.QueryRow(ctx,
		`INSERT INTO users (email, password_hash, display_name) VALUES ('u@x.test','h','U') RETURNING id`).Scan(&userID); err != nil {
		t.Fatal(err)
	}
	return pool, userID, tenantID
}

func TestIssueValidateRoundTrip(t *testing.T) {
	pool, userID, tenantID := fixture(t)
	svc := session.NewService(pool)
	ctx := context.Background()

	raw, csrf, exp, err := svc.Issue(ctx, userID, tenantID)
	if err != nil {
		t.Fatal(err)
	}
	for name, tok := range map[string]string{"session": raw, "csrf": csrf} {
		b, err := base64.RawURLEncoding.DecodeString(tok)
		if err != nil || len(b) != 32 {
			t.Fatalf("%s token: want 32 base64url bytes, got len=%d err=%v", name, len(b), err)
		}
	}
	if raw == csrf {
		t.Fatal("session and csrf tokens must be independent")
	}
	if d := time.Until(exp); d < 23*time.Hour+59*time.Minute || d > 24*time.Hour {
		t.Fatalf("expiry %v from now; want ~24h", d)
	}

	got, err := svc.Validate(ctx, raw)
	if err != nil {
		t.Fatal(err)
	}
	if got.UserID != userID || got.TenantID != tenantID || got.CSRFToken != csrf {
		t.Fatalf("validated session mismatch: %+v", got)
	}
	if !got.CSRFMatches(csrf) || got.CSRFMatches("") || got.CSRFMatches(csrf+"x") || got.CSRFMatches(raw) {
		t.Fatal("CSRFMatches accepted a wrong/empty value or rejected the right one")
	}
}

func TestRawTokenIsNeverStored(t *testing.T) {
	pool, userID, tenantID := fixture(t)
	svc := session.NewService(pool)
	raw, _, _, err := svc.Issue(context.Background(), userID, tenantID)
	if err != nil {
		t.Fatal(err)
	}
	var hash string
	if err := pool.QueryRow(context.Background(), `SELECT token_hash FROM sessions`).Scan(&hash); err != nil {
		t.Fatal(err)
	}
	if hash == raw || len(hash) != 64 {
		t.Fatalf("token_hash = %q; want 64-char sha256 hex that differs from the raw token", hash)
	}
}

func TestValidateRejectsUnknownEmptyExpiredRevoked(t *testing.T) {
	pool, userID, tenantID := fixture(t)
	ctx := context.Background()
	svc := session.NewService(pool)

	if _, err := svc.Validate(ctx, "never-issued"); !errors.Is(err, session.ErrInvalid) {
		t.Fatalf("unknown token err = %v; want ErrInvalid", err)
	}
	if _, err := svc.Validate(ctx, ""); !errors.Is(err, session.ErrInvalid) {
		t.Fatalf("empty token err = %v; want ErrInvalid", err)
	}

	// Expired: issue while the clock says 25h ago, validate with the real clock.
	past := session.NewService(pool, session.WithClock(func() time.Time { return time.Now().Add(-25 * time.Hour) }))
	expiredRaw, _, _, err := past.Issue(ctx, userID, tenantID)
	if err != nil {
		t.Fatal(err)
	}
	_, expErr := svc.Validate(ctx, expiredRaw)

	// Revoked.
	revRaw, _, _, err := svc.Issue(ctx, userID, tenantID)
	if err != nil {
		t.Fatal(err)
	}
	if err := svc.Revoke(ctx, revRaw); err != nil {
		t.Fatal(err)
	}
	_, revErr := svc.Validate(ctx, revRaw)

	_, unkErr := svc.Validate(ctx, "never-issued")
	for name, e := range map[string]error{"expired": expErr, "revoked": revErr} {
		if !errors.Is(e, session.ErrInvalid) {
			t.Fatalf("%s err = %v; want ErrInvalid", name, e)
		}
		if e.Error() != unkErr.Error() {
			t.Fatalf("%s error text %q differs from unknown-token text %q (enumeration leak)", name, e, unkErr)
		}
	}
}

func TestRevokeIsIdempotentAndOnlyAffectsThatSession(t *testing.T) {
	pool, userID, tenantID := fixture(t)
	ctx := context.Background()
	svc := session.NewService(pool)
	a, _, _, _ := svc.Issue(ctx, userID, tenantID)
	b, _, _, _ := svc.Issue(ctx, userID, tenantID)

	if err := svc.Revoke(ctx, a); err != nil {
		t.Fatal(err)
	}
	if err := svc.Revoke(ctx, a); err != nil {
		t.Fatalf("second revoke: %v", err)
	}
	if err := svc.Revoke(ctx, "unknown"); err != nil {
		t.Fatalf("revoke unknown: %v", err)
	}
	if _, err := svc.Validate(ctx, a); !errors.Is(err, session.ErrInvalid) {
		t.Fatal("revoked session still valid")
	}
	if _, err := svc.Validate(ctx, b); err != nil {
		t.Fatalf("other session was affected by revoke: %v", err)
	}
}

func TestCookieAttributes(t *testing.T) {
	for _, secure := range []bool{true, false} {
		s := session.NewSessionCookie("tok", secure)
		if s.Name != "session" || !s.HttpOnly || s.Secure != secure || s.SameSite != http.SameSiteLaxMode || s.Path != "/" || s.MaxAge != 86400 {
			t.Fatalf("session cookie wrong: %+v", s)
		}
		c := session.NewCSRFCookie("tok", secure)
		if c.Name != "csrf_token" || c.HttpOnly || c.Secure != secure || c.SameSite != http.SameSiteLaxMode || c.Path != "/" || c.MaxAge != 86400 {
			t.Fatalf("csrf cookie wrong: %+v", c)
		}
	}
	for _, c := range session.ClearCookies(true) {
		if c.MaxAge >= 0 || c.Value != "" {
			t.Fatalf("clear cookie %q not expiring: %+v", c.Name, c)
		}
	}
}
