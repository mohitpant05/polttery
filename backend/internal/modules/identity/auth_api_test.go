package identity_test

import (
	"context"
	"net/http"
	"net/http/httptest"
	"slices"
	"strings"
	"testing"

	"connectrpc.com/connect"
	"github.com/jackc/pgx/v5/pgxpool"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/modules/analytics"
	"farmops/internal/modules/identity"
	"farmops/internal/platform/auth"
	"farmops/internal/platform/auth/password"
	"farmops/internal/platform/auth/ratelimit"
	"farmops/internal/platform/auth/session"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
	"farmops/internal/platform/testdb"
)

const (
	demoPassword = "Demo12345!"
	ownerEmail   = "mohit.pant@demo.sundarpoultry.test"
	workerEmail  = "ramesh.kumar@demo.sundarpoultry.test"
	managerEmail = "asha.rao@demo.sundarpoultry.test"
)

type env struct {
	pool      *pgxpool.Pool
	authC     farmv1connect.AuthServiceClient
	dashC     farmv1connect.DashboardServiceClient
	secureCfg bool
}

func newEnv(t *testing.T) *env {
	t.Helper()
	pool := testdb.New(t, testdb.Options{Seed: true})
	log, err := logging.New("error", "")
	if err != nil {
		t.Fatal(err)
	}
	sessions := session.NewService(pool)
	svc, err := identity.NewService(pool, sessions, ratelimit.New(), log, true)
	if err != nil {
		t.Fatal(err)
	}
	interceptors := connect.WithInterceptors(
		recovery.NewCorrelationInterceptor(),
		recovery.NewRecoveryInterceptor(log),
		auth.NewInterceptor(sessions, pool, log, auth.DefaultAccess),
	)
	mux := http.NewServeMux()
	mux.Handle(farmv1connect.NewAuthServiceHandler(svc, interceptors))
	mux.Handle(farmv1connect.NewDashboardServiceHandler(analytics.NewDashboardService(pool, log), interceptors))
	srv := httptest.NewServer(mux)
	t.Cleanup(srv.Close)
	return &env{
		pool:  pool,
		authC: farmv1connect.NewAuthServiceClient(srv.Client(), srv.URL),
		dashC: farmv1connect.NewDashboardServiceClient(srv.Client(), srv.URL),
	}
}

// creds are the cookie values a browser would hold after login.
type creds struct{ session, csrf string }

func (c creds) apply(h http.Header, withCSRF bool) {
	if c.session != "" {
		h.Add("Cookie", (&http.Cookie{Name: session.SessionCookieName, Value: c.session}).String())
		h.Add("Cookie", (&http.Cookie{Name: session.CSRFCookieName, Value: c.csrf}).String())
	}
	if withCSRF {
		h.Set(session.CSRFHeader, c.csrf)
	}
}

func (e *env) login(t *testing.T, email, pw string) (*connect.Response[farmv1.LoginResponse], creds, error) {
	t.Helper()
	resp, err := e.authC.Login(context.Background(), connect.NewRequest(&farmv1.LoginRequest{Email: email, Password: pw}))
	if err != nil {
		return nil, creds{}, err
	}
	var c creds
	for _, ck := range (&http.Response{Header: resp.Header()}).Cookies() {
		switch ck.Name {
		case session.SessionCookieName:
			c.session = ck.Value
		case session.CSRFCookieName:
			c.csrf = ck.Value
		}
	}
	return resp, c, nil
}

func (e *env) mustLogin(t *testing.T, email string) creds {
	t.Helper()
	_, c, err := e.login(t, email, demoPassword)
	if err != nil {
		t.Fatalf("login %s: %v", email, err)
	}
	return c
}

func (e *env) summary(c creds, withCSRF bool) (*farmv1.GetOwnerSummaryResponse, error) {
	req := connect.NewRequest(&farmv1.GetOwnerSummaryRequest{})
	c.apply(req.Header(), withCSRF)
	resp, err := e.dashC.GetOwnerSummary(context.Background(), req)
	if err != nil {
		return nil, err
	}
	return resp.Msg, nil
}

func (e *env) me(c creds, withCSRF bool) (*farmv1.MeResponse, error) {
	req := connect.NewRequest(&farmv1.MeRequest{})
	c.apply(req.Header(), withCSRF)
	resp, err := e.authC.Me(context.Background(), req)
	if err != nil {
		return nil, err
	}
	return resp.Msg, nil
}

func wantCode(t *testing.T, err error, want connect.Code) {
	t.Helper()
	if err == nil {
		t.Fatalf("got success; want code %v", want)
	}
	if got := connect.CodeOf(err); got != want {
		t.Fatalf("code = %v (%v); want %v", got, err, want)
	}
}

func (e *env) auditCount(t *testing.T, event string) int {
	t.Helper()
	var n int
	if err := e.pool.QueryRow(context.Background(), `SELECT count(*) FROM audit_logs WHERE event = $1`, event).Scan(&n); err != nil {
		t.Fatal(err)
	}
	return n
}

// allPermissionCodes returns every permission code in the catalogue, sorted
// -- the owner role's permission set in every phase's seed data so far.
func allPermissionCodes(t *testing.T, pool *pgxpool.Pool) []string {
	t.Helper()
	rows, err := pool.Query(context.Background(), `SELECT code FROM permissions ORDER BY code`)
	if err != nil {
		t.Fatal(err)
	}
	defer rows.Close()
	codes := []string{}
	for rows.Next() {
		var c string
		if err := rows.Scan(&c); err != nil {
			t.Fatal(err)
		}
		codes = append(codes, c)
	}
	if err := rows.Err(); err != nil {
		t.Fatal(err)
	}
	return codes
}

func TestLoginLockoutOnSixthFailure(t *testing.T) {
	e := newEnv(t)
	for i := 1; i <= 5; i++ {
		_, _, err := e.login(t, ownerEmail, "wrong-password")
		wantCode(t, err, connect.CodeUnauthenticated)
	}
	_, _, err := e.login(t, ownerEmail, "wrong-password")
	wantCode(t, err, connect.CodeResourceExhausted)

	// Locked out even with the correct password: the hash is never consulted.
	_, _, err = e.login(t, ownerEmail, demoPassword)
	wantCode(t, err, connect.CodeResourceExhausted)

	// Email case does not dodge the limiter.
	_, _, err = e.login(t, "MOHIT.PANT@demo.sundarpoultry.test", demoPassword)
	wantCode(t, err, connect.CodeResourceExhausted)

	// Another account is unaffected.
	if _, _, err := e.login(t, managerEmail, demoPassword); err != nil {
		t.Fatalf("unrelated account locked out: %v", err)
	}
	if n := e.auditCount(t, "auth.login_failure"); n != 8 {
		t.Fatalf("login_failure audit rows = %d; want 8 (5 bad + 3 rate-limited)", n)
	}
}

func TestUnknownEmailIsIndistinguishableFromWrongPassword(t *testing.T) {
	e := newEnv(t)
	_, _, errKnown := e.login(t, ownerEmail, "wrong-password")
	_, _, errUnknown := e.login(t, "nobody@demo.sundarpoultry.test", "wrong-password")
	wantCode(t, errKnown, connect.CodeUnauthenticated)
	wantCode(t, errUnknown, connect.CodeUnauthenticated)
	if connect.NewError(0, errKnown).Message() != connect.NewError(0, errUnknown).Message() {
		t.Fatalf("messages differ: %q vs %q", errKnown, errUnknown)
	}
	if n := e.auditCount(t, "auth.login_failure"); n != 2 {
		t.Fatalf("failed logins must be audited; got %d rows, want 2", n)
	}
}

func TestLoginSuccessResponseCookiesAndAudit(t *testing.T) {
	e := newEnv(t)
	// Email lookup is case-insensitive (citext).
	resp, c, err := e.login(t, "Mohit.Pant@Demo.SundarPoultry.test", demoPassword)
	if err != nil {
		t.Fatal(err)
	}
	m := resp.Msg
	if m.TenantId != "11111111-1111-1111-1111-111111111111" || m.TenantName != "Sundar Poultry Group" ||
		m.DisplayName != "Mohit Pant" {
		t.Fatalf("unexpected login response: %+v", m)
	}
	// The demo seed's convention (every phase so far) is "owner role = every
	// permission in the catalogue" -- assert against the catalogue itself
	// rather than a literal list, so this doesn't need editing every time a
	// later phase adds its own permission codes.
	wantPerms := allPermissionCodes(t, e.pool)
	if !slices.Equal(m.Permissions, wantPerms) {
		t.Fatalf("owner permissions = %v; want %v (every catalogue permission)", m.Permissions, wantPerms)
	}
	cookies := (&http.Response{Header: resp.Header()}).Cookies()
	if len(cookies) != 2 {
		t.Fatalf("got %d Set-Cookie headers; want 2", len(cookies))
	}
	for _, ck := range cookies {
		if !ck.Secure || ck.SameSite != http.SameSiteLaxMode || ck.Path != "/" || ck.MaxAge != 86400 {
			t.Fatalf("bad cookie attributes: %+v", ck)
		}
		if (ck.Name == session.SessionCookieName) != ck.HttpOnly {
			t.Fatalf("HttpOnly wrong for %s: %+v", ck.Name, ck)
		}
	}
	if c.session == "" || c.csrf == "" {
		t.Fatal("missing cookie values")
	}
	if n := e.auditCount(t, "auth.login_success"); n != 1 {
		t.Fatalf("login_success audit rows = %d; want 1", n)
	}
}

func TestGetOwnerSummaryWithoutSessionIsUnauthenticated(t *testing.T) {
	e := newEnv(t)
	_, err := e.summary(creds{}, false)
	wantCode(t, err, connect.CodeUnauthenticated)

	// A garbage cookie is treated the same as no cookie.
	_, err = e.summary(creds{session: "garbage", csrf: "garbage"}, true)
	wantCode(t, err, connect.CodeUnauthenticated)
}

func TestGetOwnerSummaryRequiresPermission(t *testing.T) {
	e := newEnv(t)
	for _, email := range []string{workerEmail, managerEmail} {
		_, err := e.summary(e.mustLogin(t, email), true)
		wantCode(t, err, connect.CodePermissionDenied)
	}
}

func TestGetOwnerSummaryAsOwnerReturnsSeededNumbers(t *testing.T) {
	e := newEnv(t)
	got, err := e.summary(e.mustLogin(t, ownerEmail), true)
	if err != nil {
		t.Fatal(err)
	}
	if got.LiveBirdCount != 48230 || got.EggsCollectedMtd != 1360000 || got.PendingApprovalsCount != 7 ||
		got.HenDayProductionPct != "87.40" || got.EggRevenueMtd != "4280000.00" ||
		got.FeedCostMtd != "1860000.00" || got.MortalityRatePct != "0.42" || got.NetMarginPct != "28.40" {
		t.Fatalf("unexpected summary: %+v", got)
	}
}

func TestOwnerOfAnotherTenantSeesOnlyTheirOwnData(t *testing.T) {
	e := newEnv(t)
	ctx := context.Background()
	hash, err := password.Hash(demoPassword)
	if err != nil {
		t.Fatal(err)
	}
	// Fixture tenant B (not in the committed seed) with its own owner and numbers.
	stmts := []string{
		`INSERT INTO tenants (id, name) VALUES ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Tenant B')`,
		`INSERT INTO users (id, email, password_hash, display_name) VALUES ('bbbbbbbb-0000-0000-0000-000000000001', 'owner@b.test', '` + hash + `', 'B Owner')`,
		`INSERT INTO tenant_memberships (id, tenant_id, user_id) VALUES ('bbbbbbbb-1111-0000-0000-000000000001', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'bbbbbbbb-0000-0000-0000-000000000001')`,
		`INSERT INTO roles (id, tenant_id, name) VALUES ('bbbbbbbb-2222-0000-0000-000000000001', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'owner')`,
		`INSERT INTO role_permissions SELECT 'bbbbbbbb-2222-0000-0000-000000000001', id FROM permissions WHERE code = 'dashboard.view_owner_summary'`,
		`INSERT INTO user_roles VALUES ('bbbbbbbb-1111-0000-0000-000000000001', 'bbbbbbbb-2222-0000-0000-000000000001')`,
		`INSERT INTO owner_dashboard_snapshot VALUES ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 111, 1, 2, 3, 4, 5, 6, 9, current_date)`,
	}
	for _, s := range stmts {
		if _, err := e.pool.Exec(ctx, s); err != nil {
			t.Fatalf("%s: %v", s, err)
		}
	}
	_, c, err := e.login(t, "owner@b.test", demoPassword)
	if err != nil {
		t.Fatal(err)
	}
	got, err := e.summary(c, true)
	if err != nil {
		t.Fatal(err)
	}
	if got.LiveBirdCount != 111 || got.PendingApprovalsCount != 9 {
		t.Fatalf("tenant B owner saw %+v; want tenant B's own snapshot", got)
	}
}

func TestCSRFIsEnforced(t *testing.T) {
	e := newEnv(t)
	c := e.mustLogin(t, ownerEmail)

	_, err := e.summary(c, false) // header missing
	wantCode(t, err, connect.CodePermissionDenied)

	wrong := c
	wrong.csrf = c.csrf + "x"
	req := connect.NewRequest(&farmv1.GetOwnerSummaryRequest{})
	req.Header().Add("Cookie", (&http.Cookie{Name: session.SessionCookieName, Value: c.session}).String())
	req.Header().Set(session.CSRFHeader, wrong.csrf) // header mismatch
	_, err = e.dashC.GetOwnerSummary(context.Background(), req)
	wantCode(t, err, connect.CodePermissionDenied)

	// Using the session token as the CSRF value must not work either.
	req = connect.NewRequest(&farmv1.GetOwnerSummaryRequest{})
	req.Header().Add("Cookie", (&http.Cookie{Name: session.SessionCookieName, Value: c.session}).String())
	req.Header().Set(session.CSRFHeader, c.session)
	_, err = e.dashC.GetOwnerSummary(context.Background(), req)
	wantCode(t, err, connect.CodePermissionDenied)

	// Me is checked too when a session is present.
	_, err = e.me(c, false)
	wantCode(t, err, connect.CodePermissionDenied)

	if _, err := e.summary(c, true); err != nil {
		t.Fatalf("correct CSRF token rejected: %v", err)
	}
}

func TestMe(t *testing.T) {
	e := newEnv(t)

	got, err := e.me(creds{}, false)
	if err != nil || got.Authenticated {
		t.Fatalf("Me without session = %+v, %v; want authenticated=false and no error", got, err)
	}
	got, err = e.me(creds{session: "garbage", csrf: "x"}, true)
	if err != nil || got.Authenticated {
		t.Fatalf("Me with garbage session = %+v, %v; want authenticated=false and no error", got, err)
	}

	got, err = e.me(e.mustLogin(t, workerEmail), true)
	if err != nil {
		t.Fatal(err)
	}
	// The worker role picks up operational permissions as later phases grant
	// them (eggs.collect in Phase 3, mortality.record in Phase 4) -- the
	// invariant worth asserting isn't "zero permissions" (that broke the
	// first time a phase legitimately gave workers something to do), it's
	// that a worker never holds anything farms/batches/accounting-level.
	if !got.Authenticated || got.DisplayName != "Ramesh Kumar" || got.TenantName != "Sundar Poultry Group" {
		t.Fatalf("unexpected Me: %+v", got)
	}
	for _, perm := range got.Permissions {
		if strings.HasPrefix(perm, "farms.") || strings.HasPrefix(perm, "facilities.") ||
			strings.HasPrefix(perm, "batches.") || strings.HasPrefix(perm, "dashboard.") {
			t.Fatalf("worker must not hold management permission %q; got %v", perm, got.Permissions)
		}
	}
}

func TestLogoutInvalidatesSession(t *testing.T) {
	e := newEnv(t)
	c := e.mustLogin(t, ownerEmail)
	if _, err := e.summary(c, true); err != nil {
		t.Fatal(err)
	}

	// Logout requires the CSRF header like any authenticated call.
	req := connect.NewRequest(&farmv1.LogoutRequest{})
	c.apply(req.Header(), false)
	_, err := e.authC.Logout(context.Background(), req)
	wantCode(t, err, connect.CodePermissionDenied)

	req = connect.NewRequest(&farmv1.LogoutRequest{})
	c.apply(req.Header(), true)
	resp, err := e.authC.Logout(context.Background(), req)
	if err != nil {
		t.Fatal(err)
	}
	cleared := (&http.Response{Header: resp.Header()}).Cookies()
	if len(cleared) != 2 {
		t.Fatalf("logout set %d cookies; want 2", len(cleared))
	}
	for _, ck := range cleared {
		if ck.Value != "" || ck.MaxAge >= 0 {
			t.Fatalf("cookie %s not cleared: %+v", ck.Name, ck)
		}
	}

	// The old token is dead server-side, not merely deleted client-side.
	_, err = e.summary(c, true)
	wantCode(t, err, connect.CodeUnauthenticated)
	if got, err := e.me(c, true); err != nil || got.Authenticated {
		t.Fatalf("Me after logout = %+v, %v; want authenticated=false", got, err)
	}
	if n := e.auditCount(t, "auth.logout"); n != 1 {
		t.Fatalf("logout audit rows = %d; want 1", n)
	}

	// Logging out again without a valid session is rejected, not a crash.
	req = connect.NewRequest(&farmv1.LogoutRequest{})
	c.apply(req.Header(), true)
	_, err = e.authC.Logout(context.Background(), req)
	wantCode(t, err, connect.CodeUnauthenticated)
}

func TestRemovedMembershipEndsAccessImmediately(t *testing.T) {
	e := newEnv(t)
	c := e.mustLogin(t, ownerEmail)
	ctx := context.Background()
	if _, err := e.pool.Exec(ctx, `DELETE FROM user_roles WHERE tenant_membership_id = '44444444-4444-4444-4444-000000000001'`); err != nil {
		t.Fatal(err)
	}
	if _, err := e.pool.Exec(ctx, `DELETE FROM tenant_memberships WHERE id = '44444444-4444-4444-4444-000000000001'`); err != nil {
		t.Fatal(err)
	}
	_, err := e.summary(c, true)
	wantCode(t, err, connect.CodeUnauthenticated)
}

func TestRequestMessageHasNoTenantField(t *testing.T) {
	var req farmv1.GetOwnerSummaryRequest
	if f := req.ProtoReflect().Descriptor().Fields(); f.Len() != 0 {
		t.Fatalf("GetOwnerSummaryRequest has %d fields; the tenant must come only from the session", f.Len())
	}
}
