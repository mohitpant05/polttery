-- Fictional demo data for the 'demo-tenant' development tenant.
INSERT INTO owner_dashboard_snapshot (
    tenant_id, live_bird_count, hen_day_production_pct, eggs_collected_mtd,
    egg_revenue_mtd, feed_cost_mtd, mortality_rate_pct, net_margin_pct,
    pending_approvals_count, snapshot_date
) VALUES (
    'demo-tenant', 48230, 87.4, 1360000,
    4280000.00, 1860000.00, 0.42, 28.4,
    7, current_date
)
ON CONFLICT (tenant_id, snapshot_date) DO UPDATE SET
    live_bird_count = EXCLUDED.live_bird_count,
    hen_day_production_pct = EXCLUDED.hen_day_production_pct,
    eggs_collected_mtd = EXCLUDED.eggs_collected_mtd,
    egg_revenue_mtd = EXCLUDED.egg_revenue_mtd,
    feed_cost_mtd = EXCLUDED.feed_cost_mtd,
    mortality_rate_pct = EXCLUDED.mortality_rate_pct,
    net_margin_pct = EXCLUDED.net_margin_pct,
    pending_approvals_count = EXCLUDED.pending_approvals_count;
