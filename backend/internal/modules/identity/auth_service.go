// Package identity implements the AuthService: login, logout and "who am I".
package identity

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"net"
	"strings"

	"connectrpc.com/connect"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/platform/audit"
	"farmops/internal/platform/auth"
	"farmops/internal/platform/auth/password"
	"farmops/internal/platform/auth/ratelimit"
	"farmops/internal/platform/auth/session"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
)

const (
	maxEmailLen    = 254
	maxPasswordLen = 1024

	errInvalidCredentials = "invalid email or password"
)

type Service struct {
	db       auth.DB
	sessions *session.Service
	limiter  *ratelimit.Limiter
	log      logging.Logger
	secure   bool
	// dummyHash is verified against when the email is unknown so that unknown
	// and known-email failures cost the same argon2 work.
	dummyHash string
}

var _ farmv1connect.AuthServiceHandler = (*Service)(nil)

// NewService builds the service. db must be the privileged pool: login and
// session lookup happen before any tenant context exists. secureCookies
// controls the Secure cookie attribute (config COOKIE_SECURE).
func NewService(db auth.DB, sessions *session.Service, limiter *ratelimit.Limiter, log logging.Logger, secureCookies bool) (*Service, error) {
	dummy, err := password.Hash("dummy-password-for-timing-equalisation")
	if err != nil {
		return nil, err
	}
	return &Service{
		db: db, sessions: sessions, limiter: limiter,
		log: log.WithScope("identity"), secure: secureCookies, dummyHash: dummy,
	}, nil
}

func (s *Service) Login(ctx context.Context, req *connect.Request[farmv1.LoginRequest]) (*connect.Response[farmv1.LoginResponse], error) {
	email := strings.TrimSpace(req.Msg.GetEmail())
	pw := req.Msg.GetPassword()
	if email == "" || pw == "" || len(email) > maxEmailLen || len(pw) > maxPasswordLen {
		return nil, connect.NewError(connect.CodeInvalidArgument, errors.New("email and password are required"))
	}

	key := ratelimit.Key(email, remoteIP(req.Peer().Addr))
	// Checked before any user lookup or password hashing, so lockout does not
	// depend on (or leak through) hash timing.
	if !s.limiter.Allow(key) {
		s.audit(ctx, nil, nil, "auth.login_failure", map[string]any{"reason": "rate_limited", "email_sha256": emailDigest(email)})
		return nil, connect.NewError(connect.CodeResourceExhausted, errors.New("too many failed login attempts; try again later"))
	}

	var (
		userID      uuid.UUID
		hash        string
		displayName string
	)
	err := s.db.QueryRow(ctx, `SELECT id, password_hash, display_name FROM users WHERE email = $1`, email).
		Scan(&userID, &hash, &displayName)
	if errors.Is(err, pgx.ErrNoRows) {
		_, _ = password.Verify(s.dummyHash, pw)
		return nil, s.failLogin(ctx, key, nil, nil, "unknown_email", email)
	}
	if err != nil {
		return nil, s.internal(ctx, "look up user", err)
	}

	ok, err := password.Verify(hash, pw)
	if err != nil {
		return nil, s.internal(ctx, "verify stored password hash", err)
	}
	if !ok {
		return nil, s.failLogin(ctx, key, &userID, nil, "bad_password", email)
	}
	s.limiter.Reset(key)

	tenants, err := s.tenantsOf(ctx, userID)
	if err != nil {
		return nil, s.internal(ctx, "list memberships", err)
	}
	switch len(tenants) {
	case 0:
		s.audit(ctx, nil, &userID, "auth.login_failure", map[string]any{"reason": "no_membership"})
		return nil, connect.NewError(connect.CodeUnauthenticated, errors.New("no tenant membership"))
	case 1:
	default:
		// Tenant picker is out of scope for this pass.
		s.audit(ctx, nil, &userID, "auth.login_failure", map[string]any{"reason": "multiple_tenants"})
		return nil, connect.NewError(connect.CodeFailedPrecondition, errors.New("account belongs to more than one tenant; tenant selection is not supported yet"))
	}
	tenant := tenants[0]

	rawToken, csrfToken, _, err := s.sessions.Issue(ctx, userID, tenant.id)
	if err != nil {
		return nil, s.internal(ctx, "issue session", err)
	}
	perms, err := auth.LoadPermissions(ctx, s.db, userID, tenant.id)
	if err != nil {
		_ = s.sessions.Revoke(ctx, rawToken)
		return nil, s.internal(ctx, "load permissions", err)
	}
	roles, err := auth.LoadRoles(ctx, s.db, userID, tenant.id)
	if err != nil {
		_ = s.sessions.Revoke(ctx, rawToken)
		return nil, s.internal(ctx, "load roles", err)
	}
	assigned, err := auth.LoadAssignedFacilities(ctx, s.db, userID, tenant.id)
	if err != nil {
		_ = s.sessions.Revoke(ctx, rawToken)
		return nil, s.internal(ctx, "load assigned facilities", err)
	}
	// A login that cannot be audited must not succeed.
	if err := audit.Record(ctx, s.db, audit.Entry{TenantID: &tenant.id, UserID: &userID, Event: "auth.login_success"}); err != nil {
		_ = s.sessions.Revoke(ctx, rawToken)
		return nil, s.internal(ctx, "audit login", err)
	}

	resp := connect.NewResponse(&farmv1.LoginResponse{
		UserId:             userID.String(),
		DisplayName:        displayName,
		TenantId:           tenant.id.String(),
		TenantName:         tenant.name,
		Permissions:        perms,
		Roles:              roles,
		AssignedFacilities: toProtoAssignedFacilities(assigned),
	})
	resp.Header().Add("Set-Cookie", session.NewSessionCookie(rawToken, s.secure).String())
	resp.Header().Add("Set-Cookie", session.NewCSRFCookie(csrfToken, s.secure).String())
	return resp, nil
}

func (s *Service) Logout(ctx context.Context, req *connect.Request[farmv1.LogoutRequest]) (*connect.Response[farmv1.LogoutResponse], error) {
	p, ok := auth.PrincipalFrom(ctx)
	if !ok {
		return nil, connect.NewError(connect.CodeUnauthenticated, errors.New("authentication required"))
	}
	if err := s.sessions.Revoke(ctx, session.TokenFromHeader(req.Header())); err != nil {
		return nil, s.internal(ctx, "revoke session", err)
	}
	s.audit(ctx, &p.TenantID, &p.UserID, "auth.logout", nil)

	resp := connect.NewResponse(&farmv1.LogoutResponse{})
	for _, c := range session.ClearCookies(s.secure) {
		resp.Header().Add("Set-Cookie", c.String())
	}
	return resp, nil
}

// Me reports the current identity. "Not logged in" is a normal state, not an error.
func (s *Service) Me(ctx context.Context, _ *connect.Request[farmv1.MeRequest]) (*connect.Response[farmv1.MeResponse], error) {
	p, ok := auth.PrincipalFrom(ctx)
	if !ok {
		return connect.NewResponse(&farmv1.MeResponse{Authenticated: false}), nil
	}
	roles, err := auth.LoadRoles(ctx, s.db, p.UserID, p.TenantID)
	if err != nil {
		return nil, s.internal(ctx, "load roles", err)
	}
	assigned, err := auth.LoadAssignedFacilities(ctx, s.db, p.UserID, p.TenantID)
	if err != nil {
		return nil, s.internal(ctx, "load assigned facilities", err)
	}
	return connect.NewResponse(&farmv1.MeResponse{
		Authenticated:      true,
		UserId:             p.UserID.String(),
		DisplayName:        p.DisplayName,
		TenantId:           p.TenantID.String(),
		TenantName:         p.TenantName,
		Permissions:        p.Permissions(),
		Roles:              roles,
		AssignedFacilities: toProtoAssignedFacilities(assigned),
	}), nil
}

func toProtoAssignedFacilities(assigned []auth.AssignedFacility) []*farmv1.AssignedFacility {
	out := make([]*farmv1.AssignedFacility, len(assigned))
	for i, a := range assigned {
		out[i] = &farmv1.AssignedFacility{
			FacilityId:   a.FacilityID.String(),
			FacilityName: a.FacilityName,
			FarmId:       a.FarmID.String(),
			FarmName:     a.FarmName,
		}
	}
	return out
}

type tenantRef struct {
	id   uuid.UUID
	name string
}

func (s *Service) tenantsOf(ctx context.Context, userID uuid.UUID) ([]tenantRef, error) {
	rows, err := s.db.Query(ctx, `
		SELECT t.id, t.name FROM tenant_memberships m
		JOIN tenants t ON t.id = m.tenant_id
		WHERE m.user_id = $1 ORDER BY t.created_at, t.id LIMIT 2`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []tenantRef
	for rows.Next() {
		var t tenantRef
		if err := rows.Scan(&t.id, &t.name); err != nil {
			return nil, err
		}
		out = append(out, t)
	}
	return out, rows.Err()
}

// failLogin records the failure, audits it, and returns the single generic
// error used for every credential failure (unknown email and wrong password
// are indistinguishable to the caller).
func (s *Service) failLogin(ctx context.Context, key string, userID, tenantID *uuid.UUID, reason, email string) error {
	s.limiter.RecordFailure(key)
	s.audit(ctx, tenantID, userID, "auth.login_failure", map[string]any{"reason": reason, "email_sha256": emailDigest(email)})
	return connect.NewError(connect.CodeUnauthenticated, errors.New(errInvalidCredentials))
}

// audit writes best-effort for failure-type events (the request is already
// being refused); the success path audits inline and fails closed instead.
func (s *Service) audit(ctx context.Context, tenantID, userID *uuid.UUID, event string, meta map[string]any) {
	if err := audit.Record(ctx, s.db, audit.Entry{TenantID: tenantID, UserID: userID, Event: event, Metadata: meta}); err != nil {
		s.log.Error("audit write failed", "event", event, "error", err, "correlation_id", recovery.CorrelationID(ctx))
	}
}

func (s *Service) internal(ctx context.Context, what string, err error) error {
	s.log.Error("login flow failed", "step", what, "error", err, "correlation_id", recovery.CorrelationID(ctx))
	return connect.NewError(connect.CodeInternal, errors.New("internal error"))
}

// emailDigest lets operators correlate repeated failures without storing the
// raw attempted address (which may be a mistyped password) in the audit log.
func emailDigest(email string) string {
	sum := sha256.Sum256([]byte(strings.ToLower(email)))
	return hex.EncodeToString(sum[:])
}

// remoteIP returns the peer IP. X-Forwarded-For is deliberately NOT consulted:
// it is client-controlled unless a trusted proxy is configured, and none is yet.
// Behind a reverse proxy every client will therefore share the proxy's IP.
func remoteIP(addr string) string {
	host, _, err := net.SplitHostPort(addr)
	if err != nil {
		return addr
	}
	return host
}
