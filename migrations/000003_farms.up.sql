-- Phase 2: farms, facilities, batches (AGENTS.md sections 4.2, 4.3, 5.2, 5.3).
-- Runs as a single transaction so a failure part-way leaves the schema untouched.
BEGIN;

-- Composite (tenant_id, id) keys let child tables reference their parent WITH
-- tenant_id, so the database itself rejects a row that points at another
-- tenant's farm/facility/batch/legal entity (AGENTS.md 3.2), independent of
-- RLS and application checks.
ALTER TABLE legal_entities ADD CONSTRAINT legal_entities_tenant_id_id_key UNIQUE (tenant_id, id);

CREATE TABLE farms (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    legal_entity_id uuid,
    name            text        NOT NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    -- MATCH SIMPLE: not enforced while legal_entity_id is NULL.
    FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id)
);
CREATE INDEX farms_tenant_id_idx ON farms (tenant_id);

CREATE TABLE facilities (
    id            uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id     uuid        NOT NULL REFERENCES tenants (id),
    farm_id       uuid        NOT NULL,
    facility_type text        NOT NULL CHECK (facility_type IN
        ('layer_shed', 'brooder_shed', 'rearing_shed', 'hatchery', 'godown', 'other')),
    name          text        NOT NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, farm_id) REFERENCES farms (tenant_id, id)
);
CREATE INDEX facilities_tenant_farm_idx ON facilities (tenant_id, farm_id);

CREATE TABLE batches (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    code        text        NOT NULL,
    source_type text        NOT NULL CHECK (source_type IN ('external_supplier', 'own_rearing')),
    status      text        NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'closed')),
    closed_at   timestamptz,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, code),
    UNIQUE (tenant_id, id),
    CHECK ((status = 'closed') = (closed_at IS NOT NULL))
);

-- Append-only: the ONLY way a batch gets birds. The app role has no UPDATE or
-- DELETE on this table.
CREATE TABLE batch_placements (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    batch_id    uuid        NOT NULL,
    facility_id uuid        NOT NULL,
    quantity    bigint      NOT NULL CHECK (quantity > 0),
    placed_at   timestamptz NOT NULL DEFAULT now(),
    placed_by   uuid        NOT NULL REFERENCES users (id),
    created_at  timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, batch_id)    REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);
CREATE INDEX batch_placements_batch_idx    ON batch_placements (tenant_id, batch_id);
CREATE INDEX batch_placements_facility_idx ON batch_placements (tenant_id, facility_id);

CREATE TABLE batch_transfers (
    id               uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid        NOT NULL REFERENCES tenants (id),
    batch_id         uuid        NOT NULL,
    from_facility_id uuid        NOT NULL,
    to_facility_id   uuid        NOT NULL,
    quantity         bigint      NOT NULL CHECK (quantity > 0),
    status           text        NOT NULL DEFAULT 'requested' CHECK (status IN ('requested', 'received', 'cancelled')),
    requested_by     uuid        NOT NULL REFERENCES users (id),
    requested_at     timestamptz NOT NULL DEFAULT now(),
    received_by      uuid        REFERENCES users (id),
    received_at      timestamptz,
    CHECK (from_facility_id <> to_facility_id),
    CHECK ((status = 'received') = (received_by IS NOT NULL AND received_at IS NOT NULL)),
    FOREIGN KEY (tenant_id, batch_id)         REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, from_facility_id) REFERENCES facilities (tenant_id, id),
    FOREIGN KEY (tenant_id, to_facility_id)   REFERENCES facilities (tenant_id, id)
);
CREATE INDEX batch_transfers_batch_idx ON batch_transfers (tenant_id, batch_id);
CREATE INDEX batch_transfers_from_idx  ON batch_transfers (tenant_id, from_facility_id);
CREATE INDEX batch_transfers_to_idx    ON batch_transfers (tenant_id, to_facility_id);

-- Row-Level Security (same policy shape as migration 000002).
ALTER TABLE farms            ENABLE ROW LEVEL SECURITY;
ALTER TABLE facilities       ENABLE ROW LEVEL SECURITY;
ALTER TABLE batches          ENABLE ROW LEVEL SECURITY;
ALTER TABLE batch_placements ENABLE ROW LEVEL SECURITY;
ALTER TABLE batch_transfers  ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON farms
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON facilities
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON batches
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON batch_placements
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON batch_transfers
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- Least-privilege grants. No DELETE anywhere. UPDATE is granted per COLUMN, and
-- only the columns a workflow transition legitimately changes, so the database
-- (not just code discipline) refuses to rewrite a transfer's quantity /
-- batch_id / facilities or a batch's code after the fact. A correction to a
-- received transfer is a new row, never an edit. UPDATE on a column is also
-- what lets the app role take SELECT ... FOR UPDATE row locks on these tables.
GRANT SELECT, INSERT ON farms, facilities, batch_placements TO farmops_app;
GRANT SELECT, INSERT ON batches, batch_transfers TO farmops_app;
GRANT UPDATE (status, closed_at) ON batches TO farmops_app;
GRANT UPDATE (status, received_by, received_at) ON batch_transfers TO farmops_app;

-- Global permission catalogue additions (existing rows untouched).
INSERT INTO permissions (code) VALUES
    ('farms.view'), ('farms.create'), ('farms.update'),
    ('facilities.view'), ('facilities.create'), ('facilities.assign'),
    ('batches.view'), ('batches.create'), ('batches.transfer'), ('batches.close')
ON CONFLICT (code) DO NOTHING;

COMMIT;
