package recovery

import (
	"context"
	"errors"
	"fmt"
	"runtime/debug"

	"connectrpc.com/connect"

	"farmops/internal/platform/observability/logging"
)

type recoveryInterceptor struct {
	log logging.Logger
}

func NewRecoveryInterceptor(log logging.Logger) connect.Interceptor {
	return &recoveryInterceptor{log: log}
}

func asConnectError(err error, target **connect.Error) bool {
	return errors.As(err, target)
}

func (r *recoveryInterceptor) report(ctx context.Context, procedure string, recovered any) error {
	r.log.Error("panic recovered in rpc handler",
		"procedure", procedure,
		"panic", fmt.Sprint(recovered),
		"stack", string(debug.Stack()),
		"correlation_id", CorrelationID(ctx),
	)
	return connect.NewError(connect.CodeInternal, errors.New("internal error"))
}

func (r *recoveryInterceptor) WrapUnary(next connect.UnaryFunc) connect.UnaryFunc {
	return func(ctx context.Context, req connect.AnyRequest) (resp connect.AnyResponse, err error) {
		defer func() {
			if rec := recover(); rec != nil {
				resp = nil
				err = r.report(ctx, req.Spec().Procedure, rec)
			}
		}()
		return next(ctx, req)
	}
}

func (r *recoveryInterceptor) WrapStreamingClient(next connect.StreamingClientFunc) connect.StreamingClientFunc {
	return next
}

func (r *recoveryInterceptor) WrapStreamingHandler(next connect.StreamingHandlerFunc) connect.StreamingHandlerFunc {
	return func(ctx context.Context, conn connect.StreamingHandlerConn) (err error) {
		defer func() {
			if rec := recover(); rec != nil {
				err = r.report(ctx, conn.Spec().Procedure, rec)
			}
		}()
		return next(ctx, conn)
	}
}
