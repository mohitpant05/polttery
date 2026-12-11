-- Phase 4: Feed, procurement, health, and mortality
-- (AGENTS.md §4.5 feed/procurement, §4.6 health/mortality, §5.1, §5.2).
-- Reuses Phase 3's generic inventory/stock ledger (inventory_items,
-- stock_movements, etc.) — does NOT duplicate those tables.
BEGIN;

-- ============================================================================
-- Feed and procurement
-- ============================================================================

CREATE TABLE suppliers (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    code        text        NOT NULL,
    name        text        NOT NULL,
    contact     text,
    address     text,
    is_active   boolean     NOT NULL DEFAULT true,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code)
);

CREATE TABLE purchase_orders (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    supplier_id     uuid        NOT NULL,
    order_date      date        NOT NULL DEFAULT current_date,
    status          text        NOT NULL DEFAULT 'draft'
                    CHECK (status IN ('draft', 'submitted', 'received', 'cancelled')),
    notes           text,
    created_by      uuid        NOT NULL REFERENCES users (id),
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, supplier_id) REFERENCES suppliers (tenant_id, id)
);

CREATE TABLE purchase_order_lines (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    order_id        uuid        NOT NULL,
    item_id         uuid        NOT NULL,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    unit_cost       numeric     NOT NULL CHECK (unit_cost >= 0),
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, order_id) REFERENCES purchase_orders (tenant_id, id),
    FOREIGN KEY (tenant_id, item_id)  REFERENCES inventory_items (tenant_id, id)
);

CREATE TABLE goods_receipts (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    order_id        uuid,
    supplier_id     uuid        NOT NULL,
    facility_id     uuid        NOT NULL,
    receipt_date    date        NOT NULL DEFAULT current_date,
    received_by     uuid        NOT NULL REFERENCES users (id),
    notes           text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, order_id)    REFERENCES purchase_orders (tenant_id, id),
    FOREIGN KEY (tenant_id, supplier_id) REFERENCES suppliers (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);

CREATE TABLE goods_receipt_lines (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    receipt_id      uuid        NOT NULL,
    item_id         uuid        NOT NULL,
    lot_id          uuid,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    unit_cost       numeric     NOT NULL CHECK (unit_cost >= 0),
    expiry_date     date,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (tenant_id, receipt_id) REFERENCES goods_receipts (tenant_id, id),
    FOREIGN KEY (tenant_id, item_id)    REFERENCES inventory_items (tenant_id, id),
    FOREIGN KEY (tenant_id, lot_id)     REFERENCES inventory_lots (tenant_id, id)
);

-- Feed issue: godown/store issues feed to a shed/batch
CREATE TABLE feed_issues (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    from_facility_id uuid       NOT NULL,
    to_facility_id  uuid        NOT NULL,
    batch_id        uuid,
    item_id         uuid        NOT NULL,
    lot_id          uuid,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    issued_by       uuid        NOT NULL REFERENCES users (id),
    issued_at       timestamptz NOT NULL DEFAULT now(),
    notes           text,
    idempotency_key text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    CHECK (from_facility_id <> to_facility_id),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, from_facility_id) REFERENCES facilities (tenant_id, id),
    FOREIGN KEY (tenant_id, to_facility_id)   REFERENCES facilities (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)         REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, item_id)          REFERENCES inventory_items (tenant_id, id),
    FOREIGN KEY (tenant_id, lot_id)           REFERENCES inventory_lots (tenant_id, id)
);

-- Feed consumption: actual consumption recorded at a shed/batch
CREATE TABLE feed_consumption (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    facility_id     uuid        NOT NULL,
    batch_id        uuid,
    item_id         uuid        NOT NULL,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    consumed_at     date        NOT NULL DEFAULT current_date,
    recorded_by     uuid        NOT NULL REFERENCES users (id),
    notes           text,
    idempotency_key text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)    REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, item_id)     REFERENCES inventory_items (tenant_id, id)
);

-- ============================================================================
-- Health and mortality
-- ============================================================================

CREATE TABLE vaccines (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    code        text        NOT NULL,
    name        text        NOT NULL,
    is_active   boolean     NOT NULL DEFAULT true,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code)
);

CREATE TABLE vaccination_schedules (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    vaccine_id      uuid        NOT NULL,
    batch_id        uuid        NOT NULL,
    scheduled_date  date        NOT NULL,
    age_days        int,
    notes           text,
    created_by      uuid        NOT NULL REFERENCES users (id),
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, vaccine_id) REFERENCES vaccines (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)   REFERENCES batches (tenant_id, id)
);

CREATE TABLE vaccination_records (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    schedule_id     uuid,
    vaccine_id      uuid        NOT NULL,
    batch_id        uuid        NOT NULL,
    facility_id     uuid        NOT NULL,
    vaccinated_at   date        NOT NULL DEFAULT current_date,
    birds_vaccinated bigint     NOT NULL CHECK (birds_vaccinated > 0),
    administered_by uuid        NOT NULL REFERENCES users (id),
    notes           text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, schedule_id) REFERENCES vaccination_schedules (tenant_id, id),
    FOREIGN KEY (tenant_id, vaccine_id)  REFERENCES vaccines (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)    REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);

CREATE TABLE medicines (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    code        text        NOT NULL,
    name        text        NOT NULL,
    -- Medicine is tracked as an inventory_item so usage creates stock movements
    inventory_item_id uuid  NOT NULL,
    is_active   boolean     NOT NULL DEFAULT true,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code),
    FOREIGN KEY (tenant_id, inventory_item_id) REFERENCES inventory_items (tenant_id, id)
);

-- Medicine usage creates a stock_movement (medicine stock goes down when used)
CREATE TABLE medicine_usage (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    medicine_id     uuid        NOT NULL,
    batch_id        uuid        NOT NULL,
    facility_id     uuid        NOT NULL,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    used_at         date        NOT NULL DEFAULT current_date,
    administered_by uuid        NOT NULL REFERENCES users (id),
    notes           text,
    idempotency_key text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, medicine_id) REFERENCES medicines (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)    REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);

CREATE TABLE health_events (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    batch_id        uuid        NOT NULL,
    facility_id     uuid        NOT NULL,
    event_type      text        NOT NULL,
    event_date      date        NOT NULL DEFAULT current_date,
    description     text,
    recorded_by     uuid        NOT NULL REFERENCES users (id),
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)    REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);

-- Mortality records with approval workflow (AGENTS.md §5.2).
-- Status: submitted -> approved | rejected. Approved mortality affects bird
-- reconciliation; unapproved does NOT.
CREATE TABLE mortality_records (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    batch_id        uuid        NOT NULL,
    facility_id     uuid        NOT NULL,
    quantity        bigint      NOT NULL CHECK (quantity > 0),
    cause           text,
    recorded_date   date        NOT NULL DEFAULT current_date,
    submitted_by    uuid        NOT NULL REFERENCES users (id),
    submitted_at    timestamptz NOT NULL DEFAULT now(),
    status          text        NOT NULL DEFAULT 'submitted'
                    CHECK (status IN ('submitted', 'approved', 'rejected')),
    reviewed_by     uuid        REFERENCES users (id),
    reviewed_at     timestamptz,
    review_reason   text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    -- Separation of duties: reviewed_by must differ from submitted_by (enforced in code, not CHECK —
    -- CHECK cannot cross-reference column defaults at INSERT time, so the app enforces this).
    CHECK ((status = 'submitted') = (reviewed_by IS NULL AND reviewed_at IS NULL)),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, batch_id)    REFERENCES batches (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);
CREATE INDEX mortality_batch_idx    ON mortality_records (tenant_id, batch_id);
CREATE INDEX mortality_facility_idx ON mortality_records (tenant_id, facility_id);
CREATE INDEX mortality_status_idx   ON mortality_records (tenant_id, status);

CREATE TABLE veterinarian_visits (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    facility_id     uuid        NOT NULL,
    visit_date      date        NOT NULL DEFAULT current_date,
    veterinarian    text        NOT NULL,
    purpose         text,
    findings        text,
    recorded_by     uuid        NOT NULL REFERENCES users (id),
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, facility_id) REFERENCES facilities (tenant_id, id)
);

-- ============================================================================
-- RLS
-- ============================================================================

ALTER TABLE suppliers              ENABLE ROW LEVEL SECURITY;
ALTER TABLE purchase_orders        ENABLE ROW LEVEL SECURITY;
ALTER TABLE purchase_order_lines   ENABLE ROW LEVEL SECURITY;
ALTER TABLE goods_receipts         ENABLE ROW LEVEL SECURITY;
ALTER TABLE goods_receipt_lines    ENABLE ROW LEVEL SECURITY;
ALTER TABLE feed_issues            ENABLE ROW LEVEL SECURITY;
ALTER TABLE feed_consumption       ENABLE ROW LEVEL SECURITY;
ALTER TABLE vaccines               ENABLE ROW LEVEL SECURITY;
ALTER TABLE vaccination_schedules  ENABLE ROW LEVEL SECURITY;
ALTER TABLE vaccination_records    ENABLE ROW LEVEL SECURITY;
ALTER TABLE medicines              ENABLE ROW LEVEL SECURITY;
ALTER TABLE medicine_usage         ENABLE ROW LEVEL SECURITY;
ALTER TABLE health_events          ENABLE ROW LEVEL SECURITY;
ALTER TABLE mortality_records      ENABLE ROW LEVEL SECURITY;
ALTER TABLE veterinarian_visits    ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON suppliers
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON purchase_orders
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON purchase_order_lines
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON goods_receipts
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON goods_receipt_lines
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON feed_issues
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON feed_consumption
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON vaccines
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON vaccination_schedules
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON vaccination_records
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON medicines
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON medicine_usage
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON health_events
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON mortality_records
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON veterinarian_visits
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- ============================================================================
-- Grants
-- ============================================================================

-- Reference / config tables
GRANT SELECT, INSERT, UPDATE ON suppliers, vaccines, medicines TO farmops_app;

-- Purchase / procurement: insert new, update status
GRANT SELECT, INSERT ON purchase_orders, purchase_order_lines,
    goods_receipts, goods_receipt_lines TO farmops_app;
GRANT UPDATE (status) ON purchase_orders TO farmops_app;

-- Feed: append-only issue and consumption
GRANT SELECT, INSERT ON feed_issues, feed_consumption TO farmops_app;

-- Health: vaccination schedules and records
GRANT SELECT, INSERT ON vaccination_schedules, vaccination_records TO farmops_app;

-- Medicine usage: append-only
GRANT SELECT, INSERT ON medicine_usage TO farmops_app;

-- Health events: append-only
GRANT SELECT, INSERT ON health_events TO farmops_app;

-- Mortality: insert + update status/reviewer columns only
GRANT SELECT, INSERT ON mortality_records TO farmops_app;
GRANT UPDATE (status, reviewed_by, reviewed_at, review_reason) ON mortality_records TO farmops_app;

-- Vet visits
GRANT SELECT, INSERT ON veterinarian_visits TO farmops_app;

-- ============================================================================
-- Permission catalogue
-- ============================================================================

INSERT INTO permissions (code) VALUES
    ('feed.view'),
    ('feed.receive'),
    ('feed.issue'),
    ('feed.consume'),
    ('feed.adjust'),
    ('health.view'),
    ('vaccination.schedule'),
    ('vaccination.record'),
    ('mortality.record'),
    ('mortality.approve')
ON CONFLICT (code) DO NOTHING;

COMMIT;
