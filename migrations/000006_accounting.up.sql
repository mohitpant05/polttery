-- Phase 5: Accounting and finance (AGENTS.md §4.7, §5.5).
-- Double-entry accounting foundation. Posted journal entries are immutable.
BEGIN;

CREATE TABLE fiscal_years (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    legal_entity_id uuid   NOT NULL,
    name        text        NOT NULL,
    start_date  date        NOT NULL,
    end_date    date        NOT NULL,
    is_closed   boolean     NOT NULL DEFAULT false,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id),
    CHECK (end_date > start_date)
);

CREATE TABLE accounting_periods (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    fiscal_year_id  uuid        NOT NULL,
    name            text        NOT NULL,
    start_date      date        NOT NULL,
    end_date        date        NOT NULL,
    is_closed       boolean     NOT NULL DEFAULT false,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, fiscal_year_id) REFERENCES fiscal_years (tenant_id, id),
    CHECK (end_date > start_date)
);

CREATE TABLE chart_of_accounts (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    legal_entity_id uuid        NOT NULL,
    code            text        NOT NULL,
    name            text        NOT NULL,
    account_type    text        NOT NULL CHECK (account_type IN
        ('asset','liability','equity','income','expense','cogs')),
    parent_id       uuid,
    is_active       boolean     NOT NULL DEFAULT true,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, legal_entity_id, code),
    FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id)
);

CREATE TABLE journal_entries (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    legal_entity_id uuid        NOT NULL,
    period_id       uuid        NOT NULL,
    entry_date      date        NOT NULL,
    description     text        NOT NULL,
    status          text        NOT NULL DEFAULT 'draft'
                    CHECK (status IN ('draft','posted','reversed')),
    source_type     text,
    source_id       uuid,
    idempotency_key text,
    posted_by       uuid        REFERENCES users (id),
    posted_at       timestamptz,
    created_by      uuid        NOT NULL REFERENCES users (id),
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, idempotency_key),
    FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id),
    FOREIGN KEY (tenant_id, period_id)       REFERENCES accounting_periods (tenant_id, id)
);
CREATE INDEX journal_entries_period_idx ON journal_entries (tenant_id, period_id);
CREATE INDEX journal_entries_source_idx ON journal_entries (tenant_id, source_type, source_id) WHERE source_type IS NOT NULL;

-- Append-only once posted. Draft lines can be edited.
CREATE TABLE journal_lines (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    entry_id        uuid        NOT NULL,
    account_id      uuid        NOT NULL,
    description     text,
    debit           numeric     NOT NULL DEFAULT 0 CHECK (debit >= 0),
    credit          numeric     NOT NULL DEFAULT 0 CHECK (credit >= 0),
    created_at      timestamptz NOT NULL DEFAULT now(),
    CHECK (debit > 0 OR credit > 0),
    CHECK (NOT (debit > 0 AND credit > 0)),
    FOREIGN KEY (tenant_id, entry_id)   REFERENCES journal_entries (tenant_id, id),
    FOREIGN KEY (tenant_id, account_id) REFERENCES chart_of_accounts (tenant_id, id)
);
CREATE INDEX journal_lines_entry_idx   ON journal_lines (tenant_id, entry_id);
CREATE INDEX journal_lines_account_idx ON journal_lines (tenant_id, account_id);

CREATE TABLE customers (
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

CREATE TABLE tax_codes (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    code        text        NOT NULL,
    name        text        NOT NULL,
    rate        numeric     NOT NULL CHECK (rate >= 0),
    is_active   boolean     NOT NULL DEFAULT true,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    UNIQUE (tenant_id, code)
);

CREATE TABLE document_sequences (
    id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid        NOT NULL REFERENCES tenants (id),
    legal_entity_id uuid   NOT NULL,
    doc_type    text        NOT NULL,
    prefix      text        NOT NULL DEFAULT '',
    next_number bigint      NOT NULL DEFAULT 1,
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, legal_entity_id, doc_type),
    FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id)
);

CREATE TABLE bank_accounts (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    legal_entity_id uuid        NOT NULL,
    name            text        NOT NULL,
    account_number  text,
    bank_name       text,
    account_id      uuid,
    is_active       boolean     NOT NULL DEFAULT true,
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id),
    FOREIGN KEY (tenant_id, account_id)      REFERENCES chart_of_accounts (tenant_id, id)
);

CREATE TABLE payments (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id       uuid        NOT NULL REFERENCES tenants (id),
    legal_entity_id uuid        NOT NULL,
    payment_type    text        NOT NULL CHECK (payment_type IN ('received','made')),
    amount          numeric     NOT NULL CHECK (amount > 0),
    payment_date    date        NOT NULL DEFAULT current_date,
    bank_account_id uuid,
    reference       text,
    notes           text,
    created_by      uuid        NOT NULL REFERENCES users (id),
    created_at      timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, id),
    FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id),
    FOREIGN KEY (tenant_id, bank_account_id) REFERENCES bank_accounts (tenant_id, id)
);

-- RLS
ALTER TABLE fiscal_years       ENABLE ROW LEVEL SECURITY;
ALTER TABLE accounting_periods ENABLE ROW LEVEL SECURITY;
ALTER TABLE chart_of_accounts  ENABLE ROW LEVEL SECURITY;
ALTER TABLE journal_entries    ENABLE ROW LEVEL SECURITY;
ALTER TABLE journal_lines      ENABLE ROW LEVEL SECURITY;
ALTER TABLE customers          ENABLE ROW LEVEL SECURITY;
ALTER TABLE tax_codes          ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_sequences ENABLE ROW LEVEL SECURITY;
ALTER TABLE bank_accounts      ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments           ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON fiscal_years       USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON accounting_periods USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON chart_of_accounts  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON journal_entries    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON journal_lines      USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON customers          USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON tax_codes          USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON document_sequences USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON bank_accounts      USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
CREATE POLICY tenant_isolation ON payments           USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- Grants
GRANT SELECT, INSERT, UPDATE ON fiscal_years, accounting_periods, chart_of_accounts,
    customers, tax_codes, document_sequences, bank_accounts TO farmops_app;
GRANT SELECT, INSERT ON journal_entries TO farmops_app;
GRANT UPDATE (status, posted_by, posted_at) ON journal_entries TO farmops_app;
GRANT SELECT, INSERT ON journal_lines TO farmops_app;
GRANT SELECT, INSERT ON payments TO farmops_app;

-- Permission catalogue
INSERT INTO permissions (code) VALUES
    ('accounting.view'), ('accounting.post'), ('accounting.reverse'), ('accounting.close_period'),
    ('reports.view'), ('users.manage'), ('roles.manage')
ON CONFLICT (code) DO NOTHING;

COMMIT;
