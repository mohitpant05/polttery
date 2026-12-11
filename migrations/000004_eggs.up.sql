-- Phase 3: Egg production and generic inventory/stock ledger
-- (AGENTS.md §4.4, §4.5 — ledger portion, §5.1, §5.4).
-- The stock ledger tables (godowns, units_of_measure, inventory_categories,
-- inventory_items, inventory_lots, stock_movements) are GENERIC: Phase 4 (feed)
-- reuses them without duplication. Egg-specific tables build on top.
BEGIN;

-- ============================================================================
-- Generic inventory / stock ledger
-- ============================================================================

CREATE TABLE units_of_measure (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    code        text        NOT NULL,
    name        text        NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code)
);

CREATE TABLE unit_conversions (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    from_unit_id    uuid        NOT NULL,
    to_unit_id      uuid        NOT NULL,
    factor          numeric     NOT NULL CHECK (factor > 0),
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, from_unit_id, to_unit_id),
    FOREIGN KEY (tenant_id, from_unit_id) REFERENCES units_of_measure (tenant_id, id),
    FOREIGN KEY (tenant_id, to_unit_id)   REFERENCES units_of_measure (tenant_id, id),
    CHECK (from_unit_id <> to_unit_id)
);

CREATE TABLE inventory_categories (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    code        text        NOT NULL,
    name        text        NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code)
);

CREATE TABLE inventory_items (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    category_id     uuid        NOT NULL,
    unit_id         uuid        NOT NULL,
    code            text        NOT NULL,
    name            text        NOT NULL,
    is_active       boolean     NOT NULL DEFAULT true,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code),
    FOREIGN KEY (tenant_id, category_id) REFERENCES inventory_categories (tenant_id, id),
    FOREIGN KEY (tenant_id, unit_id)     REFERENCES units_of_measure (tenant_id, id)
);
CREATE INDEX inventory_items_category_idx ON inventory_items (tenant_id, category_id);

-- inventory_lots: each lot tracks a specific purchase/receipt batch of an item
-- at a specific location (facility/godown). Eggs by grade are lots too.
CREATE TABLE inventory_lots (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    item_id         uuid        NOT NULL,
    facility_id     uuid        NOT NULL,
    lot_code        text,
    -- cost per base unit at time of receipt, NUMERIC for exact arithmetic
    unit_cost       numeric     NOT NULL DEFAULT 0 CHECK (unit_cost >= 0),
    expiry_date     date,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, item_id)     REFERENCES inventory_items (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);
CREATE INDEX inventory_lots_item_facility_idx ON inventory_lots (tenant_id, item_id, facility_id);

-- stock_movements: append-only immutable ledger. Every stock change is a row.
-- Corrections are compensating movements (AGENTS.md §5.1). No UPDATE/DELETE
-- granted to the app role.
CREATE TABLE stock_movements (
    id                  uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid        NOT NULL REFERENCES tenants (id),
    item_id             uuid        NOT NULL,
    lot_id              uuid,
    facility_id         uuid        NOT NULL,
    -- signed quantity: positive = stock in, negative = stock out
    quantity            bigint      NOT NULL CHECK (quantity <> 0),
    -- reference to the source transaction
    reference_type      text        NOT NULL,
    reference_id        uuid        NOT NULL,
    -- idempotency key to prevent double-application on retry
    idempotency_key     text        NOT NULL,
    actor_id            uuid        NOT NULL REFERENCES users (id),
    movement_at         timestamptz NOT NULL DEFAULT now(),
    created_at          timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, item_id)     REFERENCES inventory_items (tenant_id, id),
    FOREIGN KEY (tenant_id, lot_id)      REFERENCES inventory_lots (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);
CREATE INDEX stock_movements_item_facility_idx ON stock_movements (tenant_id, item_id, facility_id);
CREATE INDEX stock_movements_lot_idx           ON stock_movements (tenant_id, lot_id) WHERE lot_id IS NOT NULL;
CREATE INDEX stock_movements_reference_idx     ON stock_movements (tenant_id, reference_type, reference_id);

-- ============================================================================
-- Egg-specific tables
-- ============================================================================

-- egg_grades: tenant-configurable quality/weight grades (e.g. A, B, C, Jumbo).
-- Each grade maps to an inventory_item so stock is tracked per grade.
CREATE TABLE egg_grades (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    code            text        NOT NULL,
    name            text        NOT NULL,
    -- The inventory_item that represents sellable eggs of this grade.
    inventory_item_id uuid      NOT NULL,
    sort_order      int         NOT NULL DEFAULT 0,
    is_active       boolean     NOT NULL DEFAULT true,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code),
    FOREIGN KEY (tenant_id, inventory_item_id) REFERENCES inventory_items (tenant_id, id)
);

-- egg_collection_sessions: one "session" per collection event at a facility.
-- Multiple collection lines (one per grade) per session.
CREATE TABLE egg_collection_sessions (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    facility_id     uuid        NOT NULL,
    batch_id        uuid        NOT NULL,
    collected_at    timestamptz NOT NULL DEFAULT now(),
    collected_by    uuid        NOT NULL REFERENCES users (id),
    notes           text,
    idempotency_key text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)    REFERENCES batches (tenant_id, id)
);
CREATE INDEX egg_sessions_facility_idx ON egg_collection_sessions (tenant_id, facility_id);
CREATE INDEX egg_sessions_batch_idx    ON egg_collection_sessions (tenant_id, batch_id);

-- egg_collection_lines: quantity per grade within a session.
CREATE TABLE egg_collection_lines (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    session_id      uuid        NOT NULL,
    grade_id        uuid        NOT NULL,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    -- weight in grams (optional)
    weight_grams    numeric,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, session_id) REFERENCES egg_collection_sessions (tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id)   REFERENCES egg_grades (tenant_id, id)
);
CREATE INDEX egg_lines_session_idx ON egg_collection_lines (tenant_id, session_id);

-- egg_rejections: damaged/rejected eggs per session.
CREATE TABLE egg_rejections (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    session_id      uuid        NOT NULL,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    reason          text        NOT NULL DEFAULT 'damaged',
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, session_id) REFERENCES egg_collection_sessions (tenant_id, id)
);
CREATE INDEX egg_rejections_session_idx ON egg_rejections (tenant_id, session_id);

-- egg_transfer_requests: shed -> godown transfer of egg stock.
-- Same request/receive pattern as batch_transfers.
CREATE TABLE egg_transfer_requests (
    id                  uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id           uuid        NOT NULL REFERENCES tenants (id),
    from_facility_id    uuid        NOT NULL,
    to_facility_id      uuid        NOT NULL,
    grade_id            uuid        NOT NULL,
    quantity            bigint      NOT NULL CHECK (quantity > 0),
    status              text        NOT NULL DEFAULT 'requested'
                        CHECK (status IN ('requested', 'received', 'cancelled')),
    requested_by        uuid        NOT NULL REFERENCES users (id),
    requested_at        timestamptz NOT NULL DEFAULT now(),
    received_by         uuid        REFERENCES users (id),
    received_at         timestamptz,
    idempotency_key     text,
    created_at          timestamptz NOT NULL DEFAULT now(),
    CHECK (from_facility_id <> to_facility_id),
    CHECK ((status = 'received') = (received_by IS NOT NULL AND received_at IS NOT NULL)),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, from_facility_id) REFERENCES facilities (tenant_id, id),
    FOREIGN KEY (tenant_id, to_facility_id)   REFERENCES facilities (tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id)         REFERENCES egg_grades (tenant_id, id)
);
CREATE INDEX egg_transfer_from_idx ON egg_transfer_requests (tenant_id, from_facility_id);
CREATE INDEX egg_transfer_to_idx   ON egg_transfer_requests (tenant_id, to_facility_id);

-- egg_sales: sales event (one header with lines per grade).
CREATE TABLE egg_sales (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    facility_id     uuid        NOT NULL,
    sold_at         timestamptz NOT NULL DEFAULT now(),
    sold_by         uuid        NOT NULL REFERENCES users (id),
    customer_name   text,
    notes           text,
    idempotency_key text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);
CREATE INDEX egg_sales_facility_idx ON egg_sales (tenant_id, facility_id);

-- egg_sale_lines: quantity and price per grade within a sale.
CREATE TABLE egg_sale_lines (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    sale_id         uuid        NOT NULL,
    grade_id        uuid        NOT NULL,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    -- price per unit (eggs), NUMERIC for exact arithmetic
    unit_price      numeric     NOT NULL CHECK (unit_price >= 0),
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, sale_id)  REFERENCES egg_sales (tenant_id, id),
    FOREIGN KEY (tenant_id, grade_id) REFERENCES egg_grades (tenant_id, id)
);
CREATE INDEX egg_sale_lines_sale_idx ON egg_sale_lines (tenant_id, sale_id);

-- ============================================================================
-- RLS
-- ============================================================================

ALTER TABLE units_of_measure          ENABLE ROW LEVEL SECURITY;
ALTER TABLE unit_conversions          ENABLE ROW LEVEL SECURITY;
ALTER TABLE inventory_categories      ENABLE ROW LEVEL SECURITY;
ALTER TABLE inventory_items           ENABLE ROW LEVEL SECURITY;
ALTER TABLE inventory_lots            ENABLE ROW LEVEL SECURITY;
ALTER TABLE stock_movements           ENABLE ROW LEVEL SECURITY;
ALTER TABLE egg_grades                ENABLE ROW LEVEL SECURITY;
ALTER TABLE egg_collection_sessions   ENABLE ROW LEVEL SECURITY;
ALTER TABLE egg_collection_lines      ENABLE ROW LEVEL SECURITY;
ALTER TABLE egg_rejections            ENABLE ROW LEVEL SECURITY;
ALTER TABLE egg_transfer_requests     ENABLE ROW LEVEL SECURITY;
ALTER TABLE egg_sales                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE egg_sale_lines            ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON units_of_measure
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON unit_conversions
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON inventory_categories
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON inventory_items
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON inventory_lots
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON stock_movements
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON egg_grades
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON egg_collection_sessions
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON egg_collection_lines
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON egg_rejections
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON egg_transfer_requests
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON egg_sales
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON egg_sale_lines
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- ============================================================================
-- Grants to farmops_app (least privilege)
-- ============================================================================

-- Reference / config tables: full CRUD minus DELETE
GRANT SELECT, INSERT, UPDATE ON units_of_measure, unit_conversions,
    inventory_categories, inventory_items, egg_grades TO farmops_app;

-- Lots: insert new lots, update for cost adjustments
GRANT SELECT, INSERT, UPDATE ON inventory_lots TO farmops_app;

-- Append-only ledger: NO UPDATE, NO DELETE
GRANT SELECT, INSERT ON stock_movements TO farmops_app;

-- Egg collection: append-only (workers submit, cannot edit after)
GRANT SELECT, INSERT ON egg_collection_sessions, egg_collection_lines,
    egg_rejections TO farmops_app;

-- Egg transfers: same pattern as batch_transfers
GRANT SELECT, INSERT ON egg_transfer_requests TO farmops_app;
GRANT UPDATE (status, received_by, received_at) ON egg_transfer_requests TO farmops_app;

-- Egg sales: append-only
GRANT SELECT, INSERT ON egg_sales, egg_sale_lines TO farmops_app;

-- ============================================================================
-- Permission catalogue
-- ============================================================================

INSERT INTO permissions (code) VALUES
    ('eggs.view'),
    ('eggs.collect'),
    ('eggs.grade'),
    ('eggs.transfer'),
    ('eggs.approve'),
    ('eggs.sell'),
    ('inventory.view'),
    ('inventory.transfer'),
    ('inventory.adjust')
ON CONFLICT (code) DO NOTHING;

COMMIT;
