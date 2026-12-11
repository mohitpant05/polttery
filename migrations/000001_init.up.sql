-- Seed-only placeholder. owner_dashboard_snapshot stands in for the real
-- daily_financial_metrics / daily_farm_metrics read-models described in
-- AGENTS.md section 4.9 and is NOT the final schema.
CREATE TABLE owner_dashboard_snapshot (
    tenant_id               text          NOT NULL,
    live_bird_count         bigint        NOT NULL,
    hen_day_production_pct  numeric(5,2)  NOT NULL,
    eggs_collected_mtd      bigint        NOT NULL,
    egg_revenue_mtd         numeric(14,2) NOT NULL,
    feed_cost_mtd           numeric(14,2) NOT NULL,
    mortality_rate_pct      numeric(5,2)  NOT NULL,
    net_margin_pct          numeric(5,2)  NOT NULL,
    pending_approvals_count int           NOT NULL,
    snapshot_date           date          NOT NULL,
    PRIMARY KEY (tenant_id, snapshot_date)
);
