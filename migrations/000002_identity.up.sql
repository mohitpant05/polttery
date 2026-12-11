-- Phase 1: identity and tenant foundation (AGENTS.md sections 3 and 4.1).
-- Runs as a single transaction so a failure part-way leaves the schema untouched.
BEGIN;

CREATE EXTENSION IF NOT EXISTS citext;

-- ---------------------------------------------------------------------------
-- Runtime role. The connection pool logs in as a privileged role (needed for
-- pre-tenant lookups: login, session validation). Tenant-scoped work runs in
-- a transaction that does SET LOCAL ROLE farmops_app, a role that is neither
-- superuser nor BYPASSRLS, so the RLS policies below actually apply to it.
-- Roles are cluster-wide, hence the duplicate_object guard.
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    CREATE ROLE farmops_app NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
EXCEPTION WHEN duplicate_object THEN
    NULL;
END
$$;
GRANT farmops_app TO CURRENT_USER;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
CREATE TABLE tenants (
    id         uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    name       text        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE legal_entities (
    id         uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id  uuid        NOT NULL REFERENCES tenants (id),
    name       text        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX legal_entities_tenant_id_idx ON legal_entities (tenant_id);

CREATE TABLE users (
    id            uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    email         citext      NOT NULL UNIQUE,
    password_hash text        NOT NULL,
    display_name  text        NOT NULL,
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE tenant_memberships (
    id         uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id  uuid        NOT NULL REFERENCES tenants (id),
    user_id    uuid        NOT NULL REFERENCES users (id),
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, user_id)
);
CREATE INDEX tenant_memberships_user_id_idx ON tenant_memberships (user_id);

CREATE TABLE roles (
    id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id uuid NOT NULL REFERENCES tenants (id),
    name      text NOT NULL,
    UNIQUE (tenant_id, name)
);

-- Global catalogue (no tenant_id).
CREATE TABLE permissions (
    id   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    code text NOT NULL UNIQUE
);

CREATE TABLE role_permissions (
    role_id       uuid NOT NULL REFERENCES roles (id),
    permission_id uuid NOT NULL REFERENCES permissions (id),
    PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE user_roles (
    tenant_membership_id uuid NOT NULL REFERENCES tenant_memberships (id),
    role_id              uuid NOT NULL REFERENCES roles (id),
    PRIMARY KEY (tenant_membership_id, role_id)
);
CREATE INDEX user_roles_role_id_idx ON user_roles (role_id);

-- No farms table exists yet, so scope_id is an opaque identifier for now.
-- tenant_id is not in the original column list but the requested RLS policy
-- needs a tenant_id column on this table (and AGENTS.md 3.2 requires it).
CREATE TABLE user_assignments (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id            uuid NOT NULL REFERENCES tenants (id),
    tenant_membership_id uuid NOT NULL REFERENCES tenant_memberships (id),
    scope_type           text NOT NULL,
    scope_id             text NOT NULL
);
CREATE INDEX user_assignments_membership_idx ON user_assignments (tenant_membership_id);

CREATE TABLE sessions (
    id         uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid        NOT NULL REFERENCES users (id),
    tenant_id  uuid        NOT NULL REFERENCES tenants (id),
    token_hash text        NOT NULL UNIQUE,
    csrf_token text        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz
);
CREATE INDEX sessions_user_id_idx ON sessions (user_id);

-- tenant_id/user_id are intentionally NOT foreign keys: failed logins for
-- unknown users must be recorded, and audit rows must outlive their subjects.
CREATE TABLE audit_logs (
    id         uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id  uuid,
    user_id    uuid,
    event      text        NOT NULL,
    metadata   jsonb       NOT NULL DEFAULT '{}',
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX audit_logs_tenant_created_idx ON audit_logs (tenant_id, created_at);

-- Permissions this pass actually uses.
INSERT INTO permissions (code) VALUES ('dashboard.view_owner_summary')
ON CONFLICT (code) DO NOTHING;

-- ---------------------------------------------------------------------------
-- owner_dashboard_snapshot.tenant_id: text -> uuid, now referencing tenants.
-- Migration 000001's seed wrote the literal 'demo-tenant'. That value cannot
-- be cast, so it is remapped to the fixed demo tenant UUID (and the demo
-- tenant row is created so the foreign key holds) ONLY if such rows exist.
-- Any other non-UUID value aborts the whole migration rather than being
-- dropped or guessed at.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
    bad_count bigint;
    legacy_count bigint;
BEGIN
    SELECT count(*) INTO bad_count
    FROM owner_dashboard_snapshot
    WHERE tenant_id <> 'demo-tenant'
      AND tenant_id !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
    IF bad_count > 0 THEN
        RAISE EXCEPTION 'owner_dashboard_snapshot has % row(s) with a tenant_id that is neither a UUID nor the legacy demo-tenant value; resolve manually before migrating', bad_count;
    END IF;

    SELECT count(*) INTO legacy_count FROM owner_dashboard_snapshot WHERE tenant_id = 'demo-tenant';
    IF legacy_count > 0 THEN
        INSERT INTO tenants (id, name)
        VALUES ('11111111-1111-1111-1111-111111111111', 'Sundar Poultry Group')
        ON CONFLICT (id) DO NOTHING;
    END IF;
END
$$;

ALTER TABLE owner_dashboard_snapshot DROP CONSTRAINT owner_dashboard_snapshot_pkey;
ALTER TABLE owner_dashboard_snapshot
    ALTER COLUMN tenant_id TYPE uuid
    USING (CASE WHEN tenant_id = 'demo-tenant'
                THEN '11111111-1111-1111-1111-111111111111'::uuid
                ELSE tenant_id::uuid END);
ALTER TABLE owner_dashboard_snapshot ADD PRIMARY KEY (tenant_id, snapshot_date);
ALTER TABLE owner_dashboard_snapshot
    ADD CONSTRAINT owner_dashboard_snapshot_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES tenants (id);

-- ---------------------------------------------------------------------------
-- Row-Level Security (defense in depth; queries still scope tenant_id).
-- NULLIF guards the pooled-connection case: after a SET LOCAL transaction the
-- GUC is left as '' (not unset), and ''::uuid would raise instead of denying.
-- Unset/empty => NULL => comparison is not true => no rows visible.
-- ---------------------------------------------------------------------------
ALTER TABLE tenants                  ENABLE ROW LEVEL SECURITY;
ALTER TABLE legal_entities           ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_memberships       ENABLE ROW LEVEL SECURITY;
ALTER TABLE roles                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_assignments         ENABLE ROW LEVEL SECURITY;
ALTER TABLE sessions                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs               ENABLE ROW LEVEL SECURITY;
ALTER TABLE owner_dashboard_snapshot ENABLE ROW LEVEL SECURITY;

-- tenants is keyed by id rather than tenant_id.
CREATE POLICY tenant_isolation ON tenants
    USING (id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON legal_entities
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON tenant_memberships
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON roles
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON user_assignments
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON sessions
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON audit_logs
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON owner_dashboard_snapshot
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- ---------------------------------------------------------------------------
-- Least-privilege grants for the RLS-scoped role. Only what this pass needs;
-- later migrations widen as features land. sessions is deliberately absent:
-- it is only touched through the privileged connection, by token_hash.
-- ---------------------------------------------------------------------------
GRANT USAGE ON SCHEMA public TO farmops_app;
GRANT SELECT ON tenants, legal_entities, users, tenant_memberships, roles,
                permissions, role_permissions, user_roles, user_assignments,
                owner_dashboard_snapshot TO farmops_app;
GRANT SELECT, INSERT ON audit_logs TO farmops_app;

COMMIT;
