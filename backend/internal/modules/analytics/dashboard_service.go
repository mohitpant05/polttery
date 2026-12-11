package analytics

import (
	"context"
	"errors"

	"connectrpc.com/connect"
	"github.com/jackc/pgx/v5"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/platform/auth"
	"farmops/internal/platform/database"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
)

// PermViewOwnerSummary is the permission required to read the owner summary.
const PermViewOwnerSummary = "dashboard.view_owner_summary"

type DashboardService struct {
	db  database.TxBeginner
	log logging.Logger
}

var _ farmv1connect.DashboardServiceHandler = (*DashboardService)(nil)

func NewDashboardService(db database.TxBeginner, log logging.Logger) *DashboardService {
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

func (s *DashboardService) GetOwnerSummary(ctx context.Context, _ *connect.Request[farmv1.GetOwnerSummaryRequest]) (*connect.Response[farmv1.GetOwnerSummaryResponse], error) {
	// The tenant comes only from the authenticated session; the request
	// message carries no tenant identifier.
	p, ok := auth.PrincipalFrom(ctx)
	if !ok {
		return nil, connect.NewError(connect.CodeUnauthenticated, errors.New("authentication required"))
	}
	if !p.Has(PermViewOwnerSummary) {
		return nil, connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
	}

	var out farmv1.GetOwnerSummaryResponse
	err := database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		return tx.QueryRow(ctx, ownerSummaryQuery, p.TenantID).Scan(
			&out.LiveBirdCount,
			&out.HenDayProductionPct,
			&out.EggsCollectedMtd,
			&out.EggRevenueMtd,
			&out.FeedCostMtd,
			&out.MortalityRatePct,
			&out.NetMarginPct,
			&out.PendingApprovalsCount,
		)
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return nil, connect.NewError(connect.CodeNotFound, errors.New("no owner dashboard snapshot for this tenant"))
	}
	if err != nil {
		s.log.Error("query owner dashboard snapshot failed",
			"error", err,
			"tenant_id", p.TenantID.String(),
			"correlation_id", recovery.CorrelationID(ctx),
		)
		return nil, connect.NewError(connect.CodeInternal, errors.New("failed to load owner summary"))
	}
	return connect.NewResponse(&out), nil
}
