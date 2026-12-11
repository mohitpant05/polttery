-- Rollback for 000003_farms.up.sql.
-- DESTROYS all farms, facilities, batches, placements and transfers (and the
-- role grants of the new permission codes). Back up first.
-- user_assignments rows with scope_type = 'facility' are left in place; their
-- scope_id values simply no longer refer to anything.
BEGIN;

DROP TABLE batch_transfers;
DROP TABLE batch_placements;
DROP TABLE batches;
DROP TABLE facilities;
DROP TABLE farms;

ALTER TABLE legal_entities DROP CONSTRAINT legal_entities_tenant_id_id_key;

DELETE FROM role_permissions
WHERE permission_id IN (SELECT id FROM permissions WHERE code IN (
    'farms.view', 'farms.create', 'farms.update',
    'facilities.view', 'facilities.create', 'facilities.assign',
    'batches.view', 'batches.create', 'batches.transfer', 'batches.close'));
DELETE FROM permissions WHERE code IN (
    'farms.view', 'farms.create', 'farms.update',
    'facilities.view', 'facilities.create', 'facilities.assign',
    'batches.view', 'batches.create', 'batches.transfer', 'batches.close');

COMMIT;
