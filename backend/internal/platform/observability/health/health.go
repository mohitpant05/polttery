package health

import (
	"context"
	"errors"

	"connectrpc.com/connect"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/platform/observability/logging"
)

type Pinger interface {
	Ping(ctx context.Context) error
}

type Service struct {
	db  Pinger
	log logging.Logger
}

var _ farmv1connect.HealthServiceHandler = (*Service)(nil)

func NewService(db Pinger, log logging.Logger) *Service {
	return &Service{db: db, log: log.WithScope("health_check")}
}

func (s *Service) Check(ctx context.Context, _ *connect.Request[farmv1.CheckRequest]) (*connect.Response[farmv1.CheckResponse], error) {
	if err := s.db.Ping(ctx); err != nil {
		s.log.Error("database ping failed", "error", err)
		return nil, connect.NewError(connect.CodeUnavailable, errors.New("database unavailable"))
	}
	return connect.NewResponse(&farmv1.CheckResponse{Status: "ok"}), nil
}
