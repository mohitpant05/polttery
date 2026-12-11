package auth

import (
	"context"
	"errors"

	"connectrpc.com/connect"

	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/platform/auth/session"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
)

// Access describes how a procedure treats authentication.
type Access int

const (
	// Required: a valid session and matching CSRF token, else rejected.
	Required Access = iota
	// Public: no session is consulted at all (Login, Health).
	Public
	// Optional: a missing/invalid session is not an error and the handler runs
	// without a principal (Me). A valid session still must pass the CSRF check.
	Optional
)

// DefaultAccess is the per-procedure policy. Anything not listed is Required,
// so a newly added RPC is authenticated by default.
var DefaultAccess = map[string]Access{
	farmv1connect.AuthServiceLoginProcedure:   Public,
	farmv1connect.HealthServiceCheckProcedure: Public,
	farmv1connect.AuthServiceMeProcedure:      Optional,
}

// Interceptor authenticates unary RPCs from the session cookie, enforces the
// CSRF double-submit, and puts the Principal on the context.
type Interceptor struct {
	sessions *session.Service
	db       DB
	log      logging.Logger
	access   map[string]Access
}

func NewInterceptor(sessions *session.Service, db DB, log logging.Logger, access map[string]Access) *Interceptor {
	return &Interceptor{sessions: sessions, db: db, log: log.WithScope("auth"), access: access}
}

func (i *Interceptor) WrapUnary(next connect.UnaryFunc) connect.UnaryFunc {
	return func(ctx context.Context, req connect.AnyRequest) (connect.AnyResponse, error) {
		mode := i.access[req.Spec().Procedure] // zero value is Required
		if mode == Public {
			return next(ctx, req)
		}

		p, err := i.authenticate(ctx, req)
		switch {
		case err == nil:
			// A live session: the CSRF token must accompany every call.
			if !csrfOK(p, req) {
				i.log.Warn("csrf check failed",
					"procedure", req.Spec().Procedure,
					"user_id", p.UserID.String(),
					"tenant_id", p.TenantID.String(),
					"correlation_id", recovery.CorrelationID(ctx))
				return nil, connect.NewError(connect.CodePermissionDenied, errors.New("invalid or missing CSRF token"))
			}
			return next(WithPrincipal(ctx, p), req)
		case errors.Is(err, session.ErrInvalid) || IsNoMembership(err):
			if mode == Optional {
				return next(ctx, req)
			}
			return nil, connect.NewError(connect.CodeUnauthenticated, errors.New("authentication required"))
		default:
			i.log.Error("authentication lookup failed",
				"error", err, "procedure", req.Spec().Procedure,
				"correlation_id", recovery.CorrelationID(ctx))
			return nil, connect.NewError(connect.CodeInternal, errors.New("internal error"))
		}
	}
}

func (i *Interceptor) authenticate(ctx context.Context, req connect.AnyRequest) (*Principal, error) {
	sess, err := i.sessions.Validate(ctx, session.TokenFromHeader(req.Header()))
	if err != nil {
		return nil, err
	}
	return LoadPrincipal(ctx, i.db, sess.UserID, sess.TenantID, sess.CSRFToken)
}

func csrfOK(p *Principal, req connect.AnyRequest) bool {
	return (&session.Session{CSRFToken: p.CSRFToken}).CSRFMatches(req.Header().Get(session.CSRFHeader))
}

func (i *Interceptor) WrapStreamingClient(next connect.StreamingClientFunc) connect.StreamingClientFunc {
	return next
}

// WrapStreamingHandler rejects all streaming RPCs: this service exposes none,
// and failing closed means one added later cannot bypass authentication.
func (i *Interceptor) WrapStreamingHandler(connect.StreamingHandlerFunc) connect.StreamingHandlerFunc {
	return func(context.Context, connect.StreamingHandlerConn) error {
		return connect.NewError(connect.CodeUnimplemented, errors.New("streaming is not supported"))
	}
}
