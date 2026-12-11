-- Rollback Phase 4: Feed, procurement, health, and mortality.
BEGIN;

DROP TABLE IF EXISTS veterinarian_visits;
DROP TABLE IF EXISTS mortality_records;
DROP TABLE IF EXISTS health_events;
DROP TABLE IF EXISTS medicine_usage;
DROP TABLE IF EXISTS medicines;
DROP TABLE IF EXISTS vaccination_records;
DROP TABLE IF EXISTS vaccination_schedules;
DROP TABLE IF EXISTS vaccines;
DROP TABLE IF EXISTS feed_consumption;
DROP TABLE IF EXISTS feed_issues;
DROP TABLE IF EXISTS goods_receipt_lines;
DROP TABLE IF EXISTS goods_receipts;
DROP TABLE IF EXISTS purchase_order_lines;
DROP TABLE IF EXISTS purchase_orders;
DROP TABLE IF EXISTS suppliers;

DELETE FROM role_permissions WHERE permission_id IN (
    SELECT id FROM permissions WHERE code IN (
        'feed.view', 'feed.receive', 'feed.issue', 'feed.consume', 'feed.adjust',
        'health.view', 'vaccination.schedule', 'vaccination.record',
        'mortality.record', 'mortality.approve'
    )
);
DELETE FROM permissions WHERE code IN (
    'feed.view', 'feed.receive', 'feed.issue', 'feed.consume', 'feed.adjust',
    'health.view', 'vaccination.schedule', 'vaccination.record',
    'mortality.record', 'mortality.approve'
);

COMMIT;
