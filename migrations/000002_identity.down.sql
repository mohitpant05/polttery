-- Rollback for 000002_identity.up.sql.
-- owner_dashboard_snapshot.tenant_id goes back to text: the fixed demo tenant
-- UUID is restored to the legacy 'demo-tenant' literal (so up->down->up is
-- exact); any other tenant's UUID becomes its string form, and re-applying the
-- up migration would then fail on the tenants FK until that tenant exists.
-- All identity data (users, sessions, audit_logs, ...) is destroyed. Back up first.
-- The citext extension and the cluster-wide farmops_app role are left in place
-- (roles span databases; the extension may be used elsewhere). Their grants
-- on the dropped tables disappear with the tables.
BEGIN;

DROP POLICY IF EXISTS tenant_isolation ON owner_dashboard_snapshot;
ALTER TABLE owner_dashboard_snapshot DISABLE ROW LEVEL SECURITY;
ALTER TABLE owner_dashboard_snapshot DROP CONSTRAINT owner_dashboard_snapshot_tenant_id_fkey;
ALTER TABLE owner_dashboard_snapshot DROP CONSTRAINT owner_dashboard_snapshot_pkey;
ALTER TABLE owner_dashboard_snapshot ALTER COLUMN tenant_id TYPE text
    USING (CASE WHEN tenant_id = '11111111-1111-1111-1111-111111111111'::uuid
                THEN 'demo-tenant' ELSE tenant_id::text END);
ALTER TABLE owner_dashboard_snapshot ADD PRIMARY KEY (tenant_id, snapshot_date);

DROP TABLE audit_logs;
DROP TABLE sessions;
DROP TABLE user_assignments;
DROP TABLE user_roles;
DROP TABLE role_permissions;
DROP TABLE permissions;
DROP TABLE roles;
DROP TABLE tenant_memberships;
DROP TABLE users;
DROP TABLE legal_entities;
DROP TABLE tenants;

REVOKE USAGE ON SCHEMA public FROM farmops_app;

COMMIT;
