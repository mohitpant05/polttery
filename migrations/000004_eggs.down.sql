-- Rollback Phase 3: Egg production and generic inventory/stock ledger.
BEGIN;

-- Drop egg-specific tables first (they reference inventory tables)
DROP TABLE IF EXISTS egg_sale_lines;
DROP TABLE IF EXISTS egg_sales;
DROP TABLE IF EXISTS egg_transfer_requests;
DROP TABLE IF EXISTS egg_rejections;
DROP TABLE IF EXISTS egg_collection_lines;
DROP TABLE IF EXISTS egg_collection_sessions;
DROP TABLE IF EXISTS egg_grades;

-- Drop generic inventory tables (order: children first)
DROP TABLE IF EXISTS stock_movements;
DROP TABLE IF EXISTS inventory_lots;
DROP TABLE IF EXISTS inventory_items;
DROP TABLE IF EXISTS inventory_categories;
DROP TABLE IF EXISTS unit_conversions;
DROP TABLE IF EXISTS units_of_measure;

-- Remove permission codes added in this migration
DELETE FROM role_permissions WHERE permission_id IN (
    SELECT id FROM permissions WHERE code IN (
        'eggs.view', 'eggs.collect', 'eggs.grade', 'eggs.transfer',
        'eggs.approve', 'eggs.sell', 'inventory.view', 'inventory.transfer',
        'inventory.adjust'
    )
);
DELETE FROM permissions WHERE code IN (
    'eggs.view', 'eggs.collect', 'eggs.grade', 'eggs.transfer',
    'eggs.approve', 'eggs.sell', 'inventory.view', 'inventory.transfer',
    'inventory.adjust'
);

COMMIT;
