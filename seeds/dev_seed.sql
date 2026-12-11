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
    ('33333333-3333-3333-3333-000000000001', 'mohit.pant@demo.sundarpoultry.test', '$argon2id$v=19$m=19456,t=2,p=1$Ee+C3hQcZ4Pz2uXnCj84uA$2wj/vEhSBlp19MebI8w7sxedmqVfYJZisUF5adEBhuU', 'Mohit Pant'),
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

-- Facility assignments. The owner (Mohit Pant) has none: no rows means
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

-- Phase 3: Egg production, inventory, stock ledger ------------------------------

-- Permission grants for egg/inventory operations.
-- Owner gets all egg + inventory perms. Manager gets view + transfer + sell.
-- Supervisor gets view + collect + transfer. Worker gets collect only.
INSERT INTO role_permissions (role_id, permission_id)
SELECT g.role_id::uuid, p.id
FROM (VALUES
    ('22222222-2222-2222-2222-000000000001', 'eggs.view'),
    ('22222222-2222-2222-2222-000000000001', 'eggs.collect'),
    ('22222222-2222-2222-2222-000000000001', 'eggs.grade'),
    ('22222222-2222-2222-2222-000000000001', 'eggs.transfer'),
    ('22222222-2222-2222-2222-000000000001', 'eggs.approve'),
    ('22222222-2222-2222-2222-000000000001', 'eggs.sell'),
    ('22222222-2222-2222-2222-000000000001', 'inventory.view'),
    ('22222222-2222-2222-2222-000000000001', 'inventory.transfer'),
    ('22222222-2222-2222-2222-000000000001', 'inventory.adjust'),
    ('22222222-2222-2222-2222-000000000002', 'eggs.view'),
    ('22222222-2222-2222-2222-000000000002', 'eggs.transfer'),
    ('22222222-2222-2222-2222-000000000002', 'eggs.sell'),
    ('22222222-2222-2222-2222-000000000002', 'inventory.view'),
    ('22222222-2222-2222-2222-000000000003', 'eggs.view'),
    ('22222222-2222-2222-2222-000000000003', 'eggs.collect'),
    ('22222222-2222-2222-2222-000000000003', 'eggs.transfer'),
    ('22222222-2222-2222-2222-000000000003', 'inventory.view'),
    ('22222222-2222-2222-2222-000000000004', 'eggs.collect')
) AS g(role_id, code)
JOIN permissions p ON p.code = g.code
ON CONFLICT DO NOTHING;

-- Add a godown facility for egg storage and transfers
INSERT INTO facilities (id, tenant_id, farm_id, facility_type, name) VALUES
    ('66666666-6666-6666-6666-000000000003', '11111111-1111-1111-1111-111111111111',
     '55555555-5555-5555-5555-000000000001', 'godown', 'Rampur Main Godown')
ON CONFLICT (id) DO NOTHING;

-- Units of measure
INSERT INTO units_of_measure (id, tenant_id, code, name) VALUES
    ('aa000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'egg', 'Egg'),
    ('aa000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'kg', 'Kilogram'),
    ('aa000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111', 'g', 'Gram'),
    ('aa000000-0000-0000-0000-000000000004', '11111111-1111-1111-1111-111111111111', 'bag_50kg', 'Bag (50 kg)')
ON CONFLICT (id) DO NOTHING;

-- Inventory categories
INSERT INTO inventory_categories (id, tenant_id, code, name) VALUES
    ('bb000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'eggs', 'Eggs'),
    ('bb000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'feed', 'Feed'),
    ('bb000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111', 'medicine', 'Medicine')
ON CONFLICT (id) DO NOTHING;

-- Inventory items for each egg grade (linked to egg_grades below)
INSERT INTO inventory_items (id, tenant_id, category_id, unit_id, code, name) VALUES
    ('cc000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'bb000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'egg_grade_a', 'Eggs — Grade A'),
    ('cc000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     'bb000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'egg_grade_b', 'Eggs — Grade B'),
    ('cc000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111',
     'bb000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'egg_grade_c', 'Eggs — Grade C')
ON CONFLICT (id) DO NOTHING;

-- Egg grades
INSERT INTO egg_grades (id, tenant_id, code, name, inventory_item_id, sort_order) VALUES
    ('dd000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'A', 'Grade A', 'cc000000-0000-0000-0000-000000000001', 1),
    ('dd000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     'B', 'Grade B', 'cc000000-0000-0000-0000-000000000002', 2),
    ('dd000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111',
     'C', 'Grade C', 'cc000000-0000-0000-0000-000000000003', 3)
ON CONFLICT (id) DO NOTHING;

-- Demo egg collection sessions (fictional, several days' worth)
INSERT INTO egg_collection_sessions (id, tenant_id, facility_id, batch_id, collected_at, collected_by, notes) VALUES
    ('ee000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     '66666666-6666-6666-6666-000000000001', '88888888-8888-8888-8888-000000000001',
     '2026-12-08 07:00:00+00', '33333333-3333-3333-3333-000000000004', 'Morning collection'),
    ('ee000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     '66666666-6666-6666-6666-000000000001', '88888888-8888-8888-8888-000000000001',
     '2026-12-08 15:00:00+00', '33333333-3333-3333-3333-000000000004', 'Afternoon collection'),
    ('ee000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111',
     '66666666-6666-6666-6666-000000000001', '88888888-8888-8888-8888-000000000001',
     '2026-12-09 07:00:00+00', '33333333-3333-3333-3333-000000000004', NULL)
ON CONFLICT (id) DO NOTHING;

-- Collection lines (eggs by grade per session)
INSERT INTO egg_collection_lines (id, tenant_id, session_id, grade_id, quantity) VALUES
    ('ef000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000001', 'dd000000-0000-0000-0000-000000000001', 3200),
    ('ef000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000001', 'dd000000-0000-0000-0000-000000000002', 800),
    ('ef000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000001', 'dd000000-0000-0000-0000-000000000003', 200),
    ('ef000000-0000-0000-0000-000000000004', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000002', 'dd000000-0000-0000-0000-000000000001', 2900),
    ('ef000000-0000-0000-0000-000000000005', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000002', 'dd000000-0000-0000-0000-000000000002', 600),
    ('ef000000-0000-0000-0000-000000000006', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000003', 'dd000000-0000-0000-0000-000000000001', 3400),
    ('ef000000-0000-0000-0000-000000000007', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000003', 'dd000000-0000-0000-0000-000000000002', 750)
ON CONFLICT (id) DO NOTHING;

-- Rejections
INSERT INTO egg_rejections (id, tenant_id, session_id, quantity, reason) VALUES
    ('f0000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000001', 45, 'cracked'),
    ('f0000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     'ee000000-0000-0000-0000-000000000003', 30, 'thin shell')
ON CONFLICT (id) DO NOTHING;

-- Stock movements for the demo collections (positive = stock in at Shed 3)
INSERT INTO stock_movements (id, tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id) VALUES
    ('f1000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000001', '66666666-6666-6666-6666-000000000001',
     3200, 'egg_collection', 'ee000000-0000-0000-0000-000000000001', 'seed_col1_a', '33333333-3333-3333-3333-000000000004'),
    ('f1000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000002', '66666666-6666-6666-6666-000000000001',
     800, 'egg_collection', 'ee000000-0000-0000-0000-000000000001', 'seed_col1_b', '33333333-3333-3333-3333-000000000004'),
    ('f1000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000003', '66666666-6666-6666-6666-000000000001',
     200, 'egg_collection', 'ee000000-0000-0000-0000-000000000001', 'seed_col1_c', '33333333-3333-3333-3333-000000000004'),
    ('f1000000-0000-0000-0000-000000000004', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000001', '66666666-6666-6666-6666-000000000001',
     2900, 'egg_collection', 'ee000000-0000-0000-0000-000000000002', 'seed_col2_a', '33333333-3333-3333-3333-000000000004'),
    ('f1000000-0000-0000-0000-000000000005', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000002', '66666666-6666-6666-6666-000000000001',
     600, 'egg_collection', 'ee000000-0000-0000-0000-000000000002', 'seed_col2_b', '33333333-3333-3333-3333-000000000004'),
    ('f1000000-0000-0000-0000-000000000006', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000001', '66666666-6666-6666-6666-000000000001',
     3400, 'egg_collection', 'ee000000-0000-0000-0000-000000000003', 'seed_col3_a', '33333333-3333-3333-3333-000000000004'),
    ('f1000000-0000-0000-0000-000000000007', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000002', '66666666-6666-6666-6666-000000000001',
     750, 'egg_collection', 'ee000000-0000-0000-0000-000000000003', 'seed_col3_b', '33333333-3333-3333-3333-000000000004')
ON CONFLICT (id) DO NOTHING;

-- Demo egg transfer: 2000 Grade A eggs from Shed 3 -> Rampur Main Godown (received)
INSERT INTO egg_transfer_requests (id, tenant_id, from_facility_id, to_facility_id, grade_id, quantity, status, requested_by, requested_at, received_by, received_at) VALUES
    ('f2000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     '66666666-6666-6666-6666-000000000001', '66666666-6666-6666-6666-000000000003',
     'dd000000-0000-0000-0000-000000000001', 2000, 'received',
     '33333333-3333-3333-3333-000000000003', '2026-12-09 10:00:00+00',
     '33333333-3333-3333-3333-000000000001', '2026-12-09 11:00:00+00')
ON CONFLICT (id) DO NOTHING;

-- Stock movements for the transfer (out from shed, in at godown)
INSERT INTO stock_movements (id, tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id) VALUES
    ('f3000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000001', '66666666-6666-6666-6666-000000000001',
     -2000, 'egg_transfer_out', 'f2000000-0000-0000-0000-000000000001', 'seed_xfer_out_1', '33333333-3333-3333-3333-000000000003'),
    ('f3000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000001', '66666666-6666-6666-6666-000000000003',
     2000, 'egg_transfer_in', 'f2000000-0000-0000-0000-000000000001', 'seed_xfer_in_1', '33333333-3333-3333-3333-000000000001')
ON CONFLICT (id) DO NOTHING;

-- Demo egg sale: 500 Grade A from godown
INSERT INTO egg_sales (id, tenant_id, facility_id, sold_at, sold_by, customer_name, notes) VALUES
    ('f4000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     '66666666-6666-6666-6666-000000000003', '2026-12-10 09:00:00+00',
     '33333333-3333-3333-3333-000000000001', 'Sharma Traders', 'First sale from godown')
ON CONFLICT (id) DO NOTHING;

INSERT INTO egg_sale_lines (id, tenant_id, sale_id, grade_id, quantity, unit_price) VALUES
    ('f5000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'f4000000-0000-0000-0000-000000000001', 'dd000000-0000-0000-0000-000000000001', 500, 5.50)
ON CONFLICT (id) DO NOTHING;

-- Stock movement for the sale (negative = stock out from godown)
INSERT INTO stock_movements (id, tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id) VALUES
    ('f6000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000001', '66666666-6666-6666-6666-000000000003',
     -500, 'egg_sale', 'f4000000-0000-0000-0000-000000000001', 'seed_sale_1_a', '33333333-3333-3333-3333-000000000001')
ON CONFLICT (id) DO NOTHING;

-- Phase 4: Feed, health, mortality -------------------------------------------

-- Permission grants for feed/health operations.
INSERT INTO role_permissions (role_id, permission_id)
SELECT g.role_id::uuid, p.id
FROM (VALUES
    ('22222222-2222-2222-2222-000000000001', 'feed.view'),
    ('22222222-2222-2222-2222-000000000001', 'feed.receive'),
    ('22222222-2222-2222-2222-000000000001', 'feed.issue'),
    ('22222222-2222-2222-2222-000000000001', 'feed.consume'),
    ('22222222-2222-2222-2222-000000000001', 'feed.adjust'),
    ('22222222-2222-2222-2222-000000000001', 'health.view'),
    ('22222222-2222-2222-2222-000000000001', 'vaccination.schedule'),
    ('22222222-2222-2222-2222-000000000001', 'vaccination.record'),
    ('22222222-2222-2222-2222-000000000001', 'mortality.record'),
    ('22222222-2222-2222-2222-000000000001', 'mortality.approve'),
    ('22222222-2222-2222-2222-000000000002', 'feed.view'),
    ('22222222-2222-2222-2222-000000000002', 'feed.issue'),
    ('22222222-2222-2222-2222-000000000002', 'health.view'),
    ('22222222-2222-2222-2222-000000000002', 'mortality.approve'),
    ('22222222-2222-2222-2222-000000000003', 'feed.view'),
    ('22222222-2222-2222-2222-000000000003', 'feed.consume'),
    ('22222222-2222-2222-2222-000000000003', 'health.view'),
    ('22222222-2222-2222-2222-000000000003', 'mortality.record'),
    ('22222222-2222-2222-2222-000000000003', 'mortality.approve'),
    ('22222222-2222-2222-2222-000000000004', 'mortality.record')
) AS g(role_id, code)
JOIN permissions p ON p.code = g.code
ON CONFLICT DO NOTHING;

-- Supplier
INSERT INTO suppliers (id, tenant_id, code, name, contact) VALUES
    ('a1000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'SUP-001', 'Patel Feed Mills', '+91 98765 43210')
ON CONFLICT (id) DO NOTHING;

-- Feed inventory items (reuse Phase 3 categories/units)
INSERT INTO inventory_items (id, tenant_id, category_id, unit_id, code, name) VALUES
    ('cc000000-0000-0000-0000-000000000010', '11111111-1111-1111-1111-111111111111',
     'bb000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000002', 'layer_feed', 'Layer Feed (Standard)'),
    ('cc000000-0000-0000-0000-000000000011', '11111111-1111-1111-1111-111111111111',
     'bb000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000002', 'grower_feed', 'Grower Feed'),
    ('cc000000-0000-0000-0000-000000000020', '11111111-1111-1111-1111-111111111111',
     'bb000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000003', 'med_antibiotic', 'Antibiotic (Enrofloxacin)')
ON CONFLICT (id) DO NOTHING;

-- Medicine catalogue entry
INSERT INTO medicines (id, tenant_id, code, name, inventory_item_id) VALUES
    ('a2000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'MED-001', 'Enrofloxacin', 'cc000000-0000-0000-0000-000000000020')
ON CONFLICT (id) DO NOTHING;

-- Vaccine
INSERT INTO vaccines (id, tenant_id, code, name) VALUES
    ('a3000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'VAC-001', 'Newcastle Disease (ND)')
ON CONFLICT (id) DO NOTHING;

-- Goods receipt: 500kg layer feed at godown
INSERT INTO inventory_lots (id, tenant_id, item_id, facility_id, unit_cost, expiry_date) VALUES
    ('a4000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000010', '66666666-6666-6666-6666-000000000003', 32.50, '2027-06-30')
ON CONFLICT (id) DO NOTHING;

INSERT INTO goods_receipts (id, tenant_id, supplier_id, facility_id, received_by) VALUES
    ('a5000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'a1000000-0000-0000-0000-000000000001', '66666666-6666-6666-6666-000000000003', '33333333-3333-3333-3333-000000000001')
ON CONFLICT (id) DO NOTHING;

INSERT INTO goods_receipt_lines (id, tenant_id, receipt_id, item_id, lot_id, quantity, unit_cost, expiry_date) VALUES
    ('a5100000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'a5000000-0000-0000-0000-000000000001', 'cc000000-0000-0000-0000-000000000010',
     'a4000000-0000-0000-0000-000000000001', 500, 32.50, '2027-06-30')
ON CONFLICT (id) DO NOTHING;

INSERT INTO stock_movements (id, tenant_id, item_id, lot_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id) VALUES
    ('a6000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'cc000000-0000-0000-0000-000000000010', 'a4000000-0000-0000-0000-000000000001',
     '66666666-6666-6666-6666-000000000003', 500, 'goods_receipt',
     'a5000000-0000-0000-0000-000000000001', 'seed_gr_feed_1', '33333333-3333-3333-3333-000000000001')
ON CONFLICT (id) DO NOTHING;

-- Mortality records (one approved, one pending)
INSERT INTO mortality_records (id, tenant_id, batch_id, facility_id, quantity, cause, submitted_by, status) VALUES
    ('a7000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     '88888888-8888-8888-8888-000000000001', '66666666-6666-6666-6666-000000000001',
     15, 'heat stress', '33333333-3333-3333-3333-000000000004', 'submitted')
ON CONFLICT (id) DO NOTHING;

INSERT INTO mortality_records (id, tenant_id, batch_id, facility_id, quantity, cause, submitted_by, status, reviewed_by, reviewed_at) VALUES
    ('a7000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     '88888888-8888-8888-8888-000000000001', '66666666-6666-6666-6666-000000000001',
     8, 'unknown', '33333333-3333-3333-3333-000000000004', 'approved',
     '33333333-3333-3333-3333-000000000003', '2026-12-09 14:00:00+00')
ON CONFLICT (id) DO NOTHING;

-- Phase 5: Accounting permissions
INSERT INTO role_permissions (role_id, permission_id)
SELECT g.role_id::uuid, p.id
FROM (VALUES
    ('22222222-2222-2222-2222-000000000001', 'accounting.view'),
    ('22222222-2222-2222-2222-000000000001', 'accounting.post'),
    ('22222222-2222-2222-2222-000000000001', 'accounting.reverse'),
    ('22222222-2222-2222-2222-000000000001', 'accounting.close_period'),
    ('22222222-2222-2222-2222-000000000001', 'reports.view'),
    ('22222222-2222-2222-2222-000000000001', 'users.manage'),
    ('22222222-2222-2222-2222-000000000001', 'roles.manage'),
    ('22222222-2222-2222-2222-000000000002', 'accounting.view'),
    ('22222222-2222-2222-2222-000000000002', 'reports.view')
) AS g(role_id, code)
JOIN permissions p ON p.code = g.code
ON CONFLICT DO NOTHING;

-- Demo legal entity
INSERT INTO legal_entities (id, tenant_id, name) VALUES
    ('b0000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'Sundar Poultry Pvt Ltd')
ON CONFLICT (id) DO NOTHING;

-- Fiscal year
INSERT INTO fiscal_years (id, tenant_id, legal_entity_id, name, start_date, end_date) VALUES
    ('b1000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'b0000000-0000-0000-0000-000000000001', 'FY 2026-27', '2026-04-01', '2027-03-31')
ON CONFLICT (id) DO NOTHING;

-- Accounting period
INSERT INTO accounting_periods (id, tenant_id, fiscal_year_id, name, start_date, end_date) VALUES
    ('b2000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'b1000000-0000-0000-0000-000000000001', 'Dec 2026', '2026-12-01', '2026-12-31')
ON CONFLICT (id) DO NOTHING;

-- Chart of accounts (minimal demo)
INSERT INTO chart_of_accounts (id, tenant_id, legal_entity_id, code, name, account_type) VALUES
    ('b3000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '1000', 'Cash', 'asset'),
    ('b3000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '1100', 'Bank Account', 'asset'),
    ('b3000000-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '1200', 'Accounts Receivable', 'asset'),
    ('b3000000-0000-0000-0000-000000000004', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '1300', 'Egg Inventory', 'asset'),
    ('b3000000-0000-0000-0000-000000000005', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '1400', 'Feed Inventory', 'asset'),
    ('b3000000-0000-0000-0000-000000000006', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '2000', 'Accounts Payable', 'liability'),
    ('b3000000-0000-0000-0000-000000000007', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '3000', 'Owner Equity', 'equity'),
    ('b3000000-0000-0000-0000-000000000008', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '4000', 'Egg Sales Revenue', 'income'),
    ('b3000000-0000-0000-0000-000000000009', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '5000', 'Feed Cost', 'cogs'),
    ('b3000000-0000-0000-0000-000000000010', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '5100', 'Medicine Cost', 'expense'),
    ('b3000000-0000-0000-0000-000000000011', '11111111-1111-1111-1111-111111111111', 'b0000000-0000-0000-0000-000000000001', '5200', 'Labour & Operations', 'expense')
ON CONFLICT (id) DO NOTHING;

-- Demo posted journal entry (balanced: debit=credit)
INSERT INTO journal_entries (id, tenant_id, legal_entity_id, period_id, entry_date, description, status, posted_by, posted_at, created_by) VALUES
    ('b4000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'b0000000-0000-0000-0000-000000000001', 'b2000000-0000-0000-0000-000000000001',
     '2026-12-10', 'Egg sale to Sharma Traders', 'posted',
     '33333333-3333-3333-3333-000000000001', '2026-12-10 12:00:00+00',
     '33333333-3333-3333-3333-000000000001')
ON CONFLICT (id) DO NOTHING;

INSERT INTO journal_lines (id, tenant_id, entry_id, account_id, description, debit, credit) VALUES
    ('b5000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
     'b4000000-0000-0000-0000-000000000001', 'b3000000-0000-0000-0000-000000000003', 'AR - Sharma Traders', 2750, 0),
    ('b5000000-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111',
     'b4000000-0000-0000-0000-000000000001', 'b3000000-0000-0000-0000-000000000008', 'Egg sales', 0, 2750)
ON CONFLICT (id) DO NOTHING;
