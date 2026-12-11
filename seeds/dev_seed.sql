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

-- Phase 2: farms, facilities, batches, assignments ------------------------------
-- Every row uses a fixed id with ON CONFLICT DO NOTHING, so re-running is safe.

-- Permission grants for the four demo roles (codes come from migration 000003).
-- worker intentionally gets none of them.
INSERT INTO role_permissions (role_id, permission_id)
SELECT g.role_id::uuid, p.id
FROM (VALUES
    ('22222222-2222-2222-2222-000000000001', 'farms.view'),
    ('22222222-2222-2222-2222-000000000001', 'farms.create'),
    ('22222222-2222-2222-2222-000000000001', 'farms.update'),
    ('22222222-2222-2222-2222-000000000001', 'facilities.view'),
    ('22222222-2222-2222-2222-000000000001', 'facilities.create'),
    ('22222222-2222-2222-2222-000000000001', 'facilities.assign'),
    ('22222222-2222-2222-2222-000000000001', 'batches.view'),
    ('22222222-2222-2222-2222-000000000001', 'batches.create'),
    ('22222222-2222-2222-2222-000000000001', 'batches.transfer'),
    ('22222222-2222-2222-2222-000000000001', 'batches.close'),
    ('22222222-2222-2222-2222-000000000002', 'farms.view'),
    ('22222222-2222-2222-2222-000000000002', 'facilities.view'),
    ('22222222-2222-2222-2222-000000000002', 'facilities.assign'),
    ('22222222-2222-2222-2222-000000000002', 'batches.view'),
    ('22222222-2222-2222-2222-000000000002', 'batches.create'),
    ('22222222-2222-2222-2222-000000000002', 'batches.transfer'),
    ('22222222-2222-2222-2222-000000000003', 'facilities.view'),
    ('22222222-2222-2222-2222-000000000003', 'batches.view'),
    ('22222222-2222-2222-2222-000000000003', 'batches.transfer')
) AS g(role_id, code)
JOIN permissions p ON p.code = g.code
ON CONFLICT DO NOTHING;

INSERT INTO farms (id, tenant_id, name) VALUES
    ('55555555-5555-5555-5555-000000000001', '11111111-1111-1111-1111-111111111111', 'Rampur Layer Farm'),
    ('55555555-5555-5555-5555-000000000002', '11111111-1111-1111-1111-111111111111', 'Greenfield Farm')
ON CONFLICT (id) DO NOTHING;

INSERT INTO facilities (id, tenant_id, farm_id, facility_type, name) VALUES
    ('66666666-6666-6666-6666-000000000001', '11111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-000000000001', 'layer_shed', 'Shed 3'),
    ('66666666-6666-6666-6666-000000000002', '11111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-000000000002', 'layer_shed', 'Greenfield Shed 2')
ON CONFLICT (id) DO NOTHING;

-- Facility assignments. The owner (Pranav Mittal) has none: no rows means
-- unrestricted tenant-wide scope.
INSERT INTO user_assignments (id, tenant_id, tenant_membership_id, scope_type, scope_id) VALUES
    ('77777777-7777-7777-7777-000000000001', '11111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-000000000002', 'facility', '66666666-6666-6666-6666-000000000001'),
    ('77777777-7777-7777-7777-000000000002', '11111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-000000000002', 'facility', '66666666-6666-6666-6666-000000000002'),
    ('77777777-7777-7777-7777-000000000003', '11111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-000000000003', 'facility', '66666666-6666-6666-6666-000000000001'),
    ('77777777-7777-7777-7777-000000000004', '11111111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-000000000004', 'facility', '66666666-6666-6666-6666-000000000001')
ON CONFLICT (id) DO NOTHING;

-- Batch R3-04: 12,000 birds placed at Shed 3 by the supervisor (fictional).
INSERT INTO batches (id, tenant_id, code, source_type) VALUES
    ('88888888-8888-8888-8888-000000000001', '11111111-1111-1111-1111-111111111111', 'Batch R3-04', 'own_rearing')
ON CONFLICT (id) DO NOTHING;

INSERT INTO batch_placements (id, tenant_id, batch_id, facility_id, quantity, placed_at, placed_by) VALUES
    ('99999999-9999-9999-9999-000000000001', '11111111-1111-1111-1111-111111111111',
     '88888888-8888-8888-8888-000000000001', '66666666-6666-6666-6666-000000000001',
     12000, '2026-09-01 06:00:00+00', '33333333-3333-3333-3333-000000000003')
ON CONFLICT (id) DO NOTHING;
