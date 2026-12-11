package recovery

import (
	"context"
	"regexp"

	"connectrpc.com/connect"
	"github.com/google/uuid"
)

const CorrelationHeader = "X-Request-Id"

type ctxKey struct{}

var validCorrelationID = regexp.MustCompile(`^[A-Za-z0-9_-]{1,64}$`)

func WithCorrelationID(ctx context.Context, id string) context.Context {
	return context.WithValue(ctx, ctxKey{}, id)
}

func CorrelationID(ctx context.Context) string {
	id, _ := ctx.Value(ctxKey{}).(string)
	return id
}

type correlationInterceptor struct{}

func NewCorrelationInterceptor() connect.Interceptor {
	return correlationInterceptor{}
}

func resolveID(incoming string) string {
	if validCorrelationID.MatchString(incoming) {
		return incoming
	}
	return uuid.NewString()
}

func (correlationInterceptor) WrapUnary(next connect.UnaryFunc) connect.UnaryFunc {
	return func(ctx context.Context, req connect.AnyRequest) (connect.AnyResponse, error) {
		id := resolveID(req.Header().Get(CorrelationHeader))
		resp, err := next(WithCorrelationID(ctx, id), req)
		if err != nil {
			var ce *connect.Error
			if asConnectError(err, &ce) {
				ce.Meta().Set(CorrelationHeader, id)
			}
			return resp, err
		}
		if resp != nil {
			resp.Header().Set(CorrelationHeader, id)
		}
		return resp, nil
	}
}

func (correlationInterceptor) WrapStreamingClient(next connect.StreamingClientFunc) connect.StreamingClientFunc {
	return next
}

func (correlationInterceptor) WrapStreamingHandler(next connect.StreamingHandlerFunc) connect.StreamingHandlerFunc {
	return func(ctx context.Context, conn connect.StreamingHandlerConn) error {
		id := resolveID(conn.RequestHeader().Get(CorrelationHeader))
		conn.ResponseHeader().Set(CorrelationHeader, id)
		return next(WithCorrelationID(ctx, id), conn)
	}
}
