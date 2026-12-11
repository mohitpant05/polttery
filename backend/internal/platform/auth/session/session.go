// Package session implements server-side sessions. The browser holds a random
// bearer token in an HttpOnly cookie; only sha256(token) is stored, so a leak
// of the sessions table does not yield usable tokens. Each session also has a
// CSRF token (double-submit: cookie + X-CSRF-Token header must match the
// stored value).
package session

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
)

const (
	// TTL is the fixed session lifetime from issuance (no sliding renewal).
	TTL        = 24 * time.Hour
	tokenBytes = 32
)

// ErrInvalid is returned for every reason a token cannot be used (unknown,
// expired, revoked). Callers must not distinguish them: doing so would let a
// client enumerate which tokens ever existed.
var ErrInvalid = errors.New("session: invalid or expired")

// DB is the subset of pgxpool.Pool the service needs. It must be a privileged
// connection: sessions are looked up by token hash before any tenant is known.
type DB interface {
	Exec(ctx context.Context, sql string, args ...any) (pgconn.CommandTag, error)
	QueryRow(ctx context.Context, sql string, args ...any) pgx.Row
}

type Session struct {
	ID        uuid.UUID
	UserID    uuid.UUID
	TenantID  uuid.UUID
	CSRFToken string
	ExpiresAt time.Time
}

type Service struct {
	db  DB
	now func() time.Time
}

type Option func(*Service)

// WithClock overrides the time source (tests).
func WithClock(now func() time.Time) Option { return func(s *Service) { s.now = now } }

func NewService(db DB, opts ...Option) *Service {
	s := &Service{db: db, now: time.Now}
	for _, o := range opts {
		o(s)
	}
	return s
}

// Issue creates a session and returns the raw cookie token and CSRF token.
// The raw token exists only in the return value; it is never persisted.
func (s *Service) Issue(ctx context.Context, userID, tenantID uuid.UUID) (rawToken, csrfToken string, expiresAt time.Time, err error) {
	rawToken, err = randomToken()
	if err != nil {
		return "", "", time.Time{}, err
	}
	csrfToken, err = randomToken()
	if err != nil {
		return "", "", time.Time{}, err
	}
	expiresAt = s.now().Add(TTL).UTC()
	_, err = s.db.Exec(ctx,
		`INSERT INTO sessions (user_id, tenant_id, token_hash, csrf_token, created_at, expires_at)
		 VALUES ($1, $2, $3, $4, $5, $6)`,
		userID, tenantID, hashToken(rawToken), csrfToken, s.now().UTC(), expiresAt)
	if err != nil {
		return "", "", time.Time{}, fmt.Errorf("session: insert: %w", err)
	}
	return rawToken, csrfToken, expiresAt, nil
}

// Validate returns the live session for rawToken, or ErrInvalid. Database
// failures are returned as distinct errors (they are not enumeration signals).
func (s *Service) Validate(ctx context.Context, rawToken string) (*Session, error) {
	if rawToken == "" {
		return nil, ErrInvalid
	}
	var (
		sess      Session
		revokedAt *time.Time
	)
	err := s.db.QueryRow(ctx,
		`SELECT id, user_id, tenant_id, csrf_token, expires_at, revoked_at
		 FROM sessions WHERE token_hash = $1`, hashToken(rawToken)).
		Scan(&sess.ID, &sess.UserID, &sess.TenantID, &sess.CSRFToken, &sess.ExpiresAt, &revokedAt)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil, ErrInvalid
	}
	if err != nil {
		return nil, fmt.Errorf("session: lookup: %w", err)
	}
	if revokedAt != nil || !sess.ExpiresAt.After(s.now()) {
		return nil, ErrInvalid
	}
	return &sess, nil
}

// Revoke marks the session revoked. Revoking an unknown or already revoked
// token is not an error (idempotent logout).
func (s *Service) Revoke(ctx context.Context, rawToken string) error {
	_, err := s.db.Exec(ctx,
		`UPDATE sessions SET revoked_at = $2 WHERE token_hash = $1 AND revoked_at IS NULL`,
		hashToken(rawToken), s.now().UTC())
	if err != nil {
		return fmt.Errorf("session: revoke: %w", err)
	}
	return nil
}

// CSRFMatches compares the presented CSRF header value to the stored one in
// constant time.
func (sess *Session) CSRFMatches(presented string) bool {
	if presented == "" {
		return false
	}
	return subtle.ConstantTimeCompare([]byte(presented), []byte(sess.CSRFToken)) == 1
}

func randomToken() (string, error) {
	b := make([]byte, tokenBytes)
	if _, err := rand.Read(b); err != nil {
		return "", fmt.Errorf("session: read random: %w", err)
	}
	return base64.RawURLEncoding.EncodeToString(b), nil
}

func hashToken(raw string) string {
	sum := sha256.Sum256([]byte(raw))
	return hex.EncodeToString(sum[:])
}
