-- FICTIONAL demo data for local development ONLY. Never run against a real
-- or production database. Safe to re-run (idempotent upserts).
--
-- Every demo user shares the password 'Demo12345!'. password_hash below is a
-- real argon2id hash of it, produced with:
--   printf '%s' 'Demo12345!' | (cd backend && go run ./cmd/hashpw)

-- Demo tenant -----------------------------------------------------------------
INSERT INTO tenants (id, name)
VALUES ('11111111-1111-1111-1111-111111111111', 'Sundar Poultry Group')
ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name;

-- Roles (one set per tenant) --------------------------------------------------
INSERT INTO roles (id, tenant_id, name) VALUES
    ('22222222-2222-2222-2222-000000000001', '11111111-1111-1111-1111-111111111111', 'owner'),
    ('22222222-2222-2222-2222-000000000002', '11111111-1111-1111-1111-111111111111', 'manager'),
    ('22222222-2222-2222-2222-000000000003', '11111111-1111-1111-1111-111111111111', 'supervisor'),
    ('22222222-2222-2222-2222-000000000004', '11111111-1111-1111-1111-111111111111', 'worker')
ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name;

-- Permissions: only the owner role may view the owner summary ------------------
INSERT INTO permissions (code) VALUES ('dashboard.view_owner_summary')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions (role_id, permission_id)
SELECT '22222222-2222-2222-2222-000000000001', p.id
FROM permissions p
WHERE p.code = 'dashboard.view_owner_summary'
ON CONFLICT DO NOTHING;

-- Users -----------------------------------------------------------------------
INSERT INTO users (id, email, password_hash, display_name) VALUES
    ('33333333-3333-3333-3333-000000000001', 'pranav.mittal@demo.sundarpoultry.test', '$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU', 'Pranav Mittal'),
    ('33333333-3333-3333-3333-000000000002', 'asha.rao@demo.sundarpoultry.test',      '$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU', 'Asha Rao'),
    ('33333333-3333-3333-3333-000000000003', 'vikram.shah@demo.sundarpoultry.test',   '$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU', 'Vikram Shah'),
    ('33333333-3333-3333-3333-000000000004', 'ramesh.kumar@demo.sundarpoultry.test',  '$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU', 'Ramesh Kumar')
ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    password_hash = EXCLUDED.password_hash,
    display_name = EXCLUDED.display_name;

-- Memberships and role assignments ---------------------------------------------
INSERT INTO tenant_memberships (id, tenant_id, user_id) VALUES
    ('44444444-4444-4444-4444-000000000001', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-000000000001'),
    ('44444444-4444-4444-4444-000000000002', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-000000000002'),
    ('44444444-4444-4444-4444-000000000003', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-000000000003'),
    ('44444444-4444-4444-4444-000000000004', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-000000000004')
ON CONFLICT (id) DO NOTHING;

INSERT INTO user_roles (tenant_membership_id, role_id) VALUES
    ('44444444-4444-4444-4444-000000000001', '22222222-2222-2222-2222-000000000001'),
    ('44444444-4444-4444-4444-000000000002', '22222222-2222-2222-2222-000000000002'),
    ('44444444-4444-4444-4444-000000000003', '22222222-2222-2222-2222-000000000003'),
    ('44444444-4444-4444-4444-000000000004', '22222222-2222-2222-2222-000000000004')
ON CONFLICT DO NOTHING;

-- Owner dashboard snapshot for the demo tenant ----------------------------------
INSERT INTO owner_dashboard_snapshot (
    tenant_id, live_bird_count, hen_day_production_pct, eggs_collected_mtd,
    egg_revenue_mtd, feed_cost_mtd, mortality_rate_pct, net_margin_pct,
    pending_approvals_count, snapshot_date
) VALUES (
    '11111111-1111-1111-1111-111111111111', 48230, 87.4, 1360000,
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
