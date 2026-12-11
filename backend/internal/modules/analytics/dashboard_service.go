package analytics

import (
	"context"
	"errors"
	"fmt"

	"connectrpc.com/connect"
	"github.com/jackc/pgx/v5"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
)

type rowQuerier interface {
	QueryRow(ctx context.Context, sql string, args ...any) pgx.Row
}

type DashboardService struct {
	db  rowQuerier
	log logging.Logger
}

var _ farmv1connect.DashboardServiceHandler = (*DashboardService)(nil)

func NewDashboardService(db rowQuerier, log logging.Logger) *DashboardService {
	return &DashboardService{db: db, log: log.WithScope("analytics")}
}

const ownerSummaryQuery = `
SELECT live_bird_count,
       hen_day_production_pct::text,
       eggs_collected_mtd,
       egg_revenue_mtd::text,
       feed_cost_mtd::text,
       mortality_rate_pct::text,
       net_margin_pct::text,
       pending_approvals_count
FROM owner_dashboard_snapshot
WHERE tenant_id = $1
ORDER BY snapshot_date DESC
LIMIT 1`

func (s *DashboardService) GetOwnerSummary(ctx context.Context, req *connect.Request[farmv1.GetOwnerSummaryRequest]) (*connect.Response[farmv1.GetOwnerSummaryResponse], error) {
	tenantID := req.Msg.GetTenantId()
	if tenantID == "" {
		return nil, connect.NewError(connect.CodeInvalidArgument, errors.New("tenant_id is required"))
	}

	var out farmv1.GetOwnerSummaryResponse
	err := s.db.QueryRow(ctx, ownerSummaryQuery, tenantID).Scan(
		&out.LiveBirdCount,
		&out.HenDayProductionPct,
		&out.EggsCollectedMtd,
		&out.EggRevenueMtd,
		&out.FeedCostMtd,
		&out.MortalityRatePct,
		&out.NetMarginPct,
		&out.PendingApprovalsCount,
	)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil, connect.NewError(connect.CodeNotFound, fmt.Errorf("no owner dashboard snapshot for tenant %q", tenantID))
	}
	if err != nil {
		s.log.Error("query owner dashboard snapshot failed",
			"error", err,
			"tenant_id", tenantID,
			"correlation_id", recovery.CorrelationID(ctx),
		)
		return nil, connect.NewError(connect.CodeInternal, errors.New("failed to load owner summary"))
	}
	return connect.NewResponse(&out), nil
}
