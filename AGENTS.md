# AGENTS.md --- Farm Operations Platform (Layer Poultry MVP)

> **Purpose:** This file is the source of truth for AI coding agents and
> human contributors building the first end-to-end version of the Farm
> Operations Platform. Read it before inspecting, planning, editing,
> generating, migrating, deploying, or testing code.
>
> **Product direction:** Deliver a working, demo-ready Layer Poultry
> Farm Management SaaS first. Keep the architecture extensible for other
> shed/facility-based businesses later, but do not build a generic
> multi-industry ERP framework prematurely.
>
> **Delivery principle:** Prefer a small, complete, tested vertical
> slice over many unfinished modules. Every implemented workflow must
> work from UI through API, authorization, persistence, audit trail, and
> analytics where applicable.

------------------------------------------------------------------------

## 0. Agent operating contract

### 0.1 Start every task by understanding the repository

Before changing code:

1.  Inspect the repository structure, existing README files, `AGENTS.md`
    files, package manifests, Go modules, migrations, protobuf
    definitions, CI workflows, Docker files, and tests.
2.  Identify the current implementation state. Do not assume the
    repository is empty or that this document's proposed structure
    already exists.
3.  Read all relevant local instructions and obey the most specific
    instruction file in the directory hierarchy.
4.  Run or inspect the existing test/lint/build commands before editing
    when practical. Record baseline failures separately from
    regressions.
5.  Find the existing design system and reuse it. Do not introduce a
    second component library or styling approach without a clear reason.
6.  Produce a short implementation plan for non-trivial tasks. Include
    impacted modules, data changes, authorization, tests,
    migration/rollback considerations, and risks.
7.  Implement the smallest coherent change that satisfies the task.
    Avoid unrelated refactors.

### 0.2 Never invent product decisions

Use this document as the baseline. If an essential decision is not
specified:

-   Prefer the safest, simplest, reversible option.
-   State the assumption in the implementation notes.
-   Do not silently introduce a major dependency, architecture, external
    service, or irreversible schema choice.
-   Ask one focused question when the ambiguity blocks a safe
    implementation.

Do not claim a feature is complete merely because a screen exists. A
feature is complete only when its happy path, validation, permissions,
persistence, failure states, audit behavior, and automated tests work.

### 0.3 Engineering safety

-   Before proposing or running shell commands, migrations, scripts,
    infrastructure changes, or data operations, identify destructive
    behavior, security implications, downtime risk, and rollback
    options.
-   Prefer read-only inspection first.
-   Never run destructive commands against production or real customer
    data without explicit authorization and a verified backup/rollback
    plan.
-   Never print, commit, log, or expose secrets, tokens, credentials,
    private keys, customer personal data, or production connection
    strings.
-   Do not weaken TLS, authentication, authorization, validation, CSRF
    protection, tenant isolation, database constraints, or security
    headers to make a test pass.
-   Do not silently change security-sensitive behavior. Explain the risk
    and obtain approval for behavior-changing mitigations.
-   Use least privilege for application, database, cloud, CI, and
    deployment identities.
-   Treat all external data, uploaded files, user-entered content,
    generated content, and demo data as untrusted.
-   Do not add telemetry or external network calls that disclose tenant
    data without explicit product approval.

### 0.4 Quality gates

For each meaningful change:

-   Add or update automated tests.
-   Run formatting, linting, type checks, unit tests, and relevant
    integration/e2e tests.
-   Run migrations against a disposable/test database.
-   Verify authorization with both allowed and denied cases.
-   Verify tenant isolation with at least two tenants.
-   Check keyboard access, responsive layout, and low-end device
    performance for UI changes.
-   Report exact commands run and results. Distinguish passed, failed,
    skipped, and not run.
-   Do not hide failures or delete tests to obtain a green build.

### 0.5 Definition of done

A task is done only when:

-   The code is implemented and reviewed for correctness.
-   Inputs are validated on the server.
-   Authorization and tenant scoping are enforced server-side.
-   Errors are actionable and do not leak internals.
-   Loading, empty, success, offline/failed, and permission-denied
    states are handled.
-   Relevant audit events are recorded.
-   Tests cover normal, boundary, invalid, unauthorized, and failure
    cases.
-   Documentation, migrations, seeds, and API contracts are updated.
-   No secrets, demo credentials, or generated build artifacts are
    committed accidentally.

------------------------------------------------------------------------

## 1. Product vision and scope

### 1.1 Product

A multi-tenant Farm Operations Platform. The first industry
implementation is **layer poultry farming**. The shared platform should
eventually be configurable for livestock, hatchery, aquaculture, and
other facility-based businesses.

Do not generalize every poultry-specific concept into a dynamic schema.
Keep a stable shared core and implement industry workflows as explicit
modules.

### 1.2 MVP users

1.  **Owner / Tenant Admin**
    -   Sees permitted business-wide analytics, finances, farms, users,
        configuration, and reports.
    -   Manages legal entities, roles, permissions, and tenant settings.
2.  **SuperManager / Manager**
    -   Manages assigned farms and facilities.
    -   Reviews operational reports, approvals, stock, purchases, sales,
        and financial activity according to permissions.
3.  **Shed Supervisor**
    -   Manages assigned sheds and batches.
    -   Reviews worker entries, records daily operations, approves
        mortality where assigned, and requests/receives stock.
4.  **Worker / Shed Operator**
    -   Enters assigned operational data with a very simple
        mobile-friendly workflow.
    -   Cannot see unrelated farms, financial information, or other
        workers' data unless explicitly granted.

Roles are starting templates, not hard-coded authorization rules.
Customers can create custom roles and assign granular permissions.

### 1.3 Confirmed product decisions

-   First operational template: layer poultry.
-   Multi-farm, multi-shed, multi-godown.
-   A shed can contain multiple batches; a batch can move between
    facilities.
-   Birds can come from external suppliers or the customer's own
    rearing/hatchery operation.
-   Egg collection can happen multiple times per day.
-   Egg grading supports quality and weight dimensions.
-   Egg sales support wholesale and retail.
-   Shed-to-godown transfers require receiving-side confirmation.
-   Feed can be externally purchased and, later, manufactured in-house.
-   Multiple feed types/stages are supported.
-   Daily feed issue and consumption are tracked by shed/batch.
-   Feed costing supports purchase-lot costing and average-cost
    reporting; FIFO is the initial inventory valuation approach where
    appropriate.
-   Vaccination can be age-based or manually scheduled by a
    veterinarian.
-   Mortality is recorded by workers/supervisors and requires supervisor
    approval in the initial workflow.
-   Medicine stock, purchases, lots, expiry, and usage are tracked.
-   Health history is batch-aware.
-   Custom checkbox-based permissions are required, including role and
    user permissions and farm/shed assignments.
-   Responsive web is the first client. React Native Android/iOS apps
    are future clients.
-   Cloud SaaS and customer-controlled on-premise deployment are
    required product directions. Implement cloud first and provide a
    single-customer on-premise deployment using the same application
    image/configuration.
-   The prototype includes realistic demo data and a clean customer
    environment.
-   Finance scope is advanced: support one or multiple legal entities
    per tenant. A one-company tenant must remain simple to configure.
-   Performance on low-end devices and unreliable networks is a
    first-class requirement.
-   UI must be reusable from basic primitives to pages and dashboards.

### 1.4 MVP priorities

**P0 --- must work end-to-end** - Tenant/user authentication and
membership. - Authorization, roles, permissions, farm/facility
assignments. - Farms, facilities/sheds, batches, bird placement and
transfers. - Egg collection, grading, rejection, transfer
request/receipt, stock, sales. - Feed items, purchases/receipts,
inventory lots, issues and consumption. - Mortality, vaccination,
medicine and health history. - Audit trail and approval workflows. -
Owner, manager and supervisor dashboards. - Demo tenant and seed data. -
Cloud deployment and repeatable on-premise Docker deployment. -
Double-entry accounting core and core financial statements, as defined
below.

**P1 --- implement if time permits without destabilizing P0** -
Customer/supplier statements and aging. - Advanced purchase/sales
invoice layouts. - Configurable tax codes and tax calculations. -
Bank/cash reconciliation workflows. - Equipment maintenance and
shed-cleaning checklists. - CSV import/export. - More advanced report
builder.

**Explicitly defer** - Multi-industry templates beyond layer poultry. -
AI forecasting and generative recommendations. - IoT/sensor
integrations. - WebRTC calling. - Advanced feed
formulation/manufacturing. - Country-specific tax filing, e-invoicing
and regulatory submissions. - Multi-currency consolidation and complex
group accounting. - Full offline-first mobile application and background
sync engine. - Microservices decomposition.

Do not implement deferred scope merely because the architecture could
support it.

------------------------------------------------------------------------

## 2. Architecture principles

### 2.1 Start with a modular monolith

Use one Go backend deployment with clear domain modules and internal
interfaces. Do not create a network microservice for every domain.

Benefits: - Faster prototype delivery. - Easier local development and
deployment. - Database transactions across operational and accounting
records. - Clear domain boundaries without distributed-system overhead.

Split a module into a separate service only when measurable scaling,
deployment, ownership, or reliability needs justify it.

### 2.2 Proposed stack

Use existing repository choices if they are already sound. Otherwise:

-   Frontend: React + TypeScript.
-   Build tooling: Vite.
-   Routing: React Router or the existing router.
-   Server state: TanStack Query or existing equivalent.
-   Forms: React Hook Form with Zod or equivalent.
-   Styling: Tailwind CSS with design tokens and reusable components.
-   UI primitives: choose one accessible component foundation; do not
    mix several competing libraries.
-   Backend: Go.
-   API: Protocol Buffers with Connect RPC for browser-compatible
    transport. Native gRPC may be used for non-browser clients/internal
    use.
-   Database: PostgreSQL.
-   Migrations: a single established migration tool; do not mix tools.
-   Cache/jobs: Redis only where needed; PostgreSQL-backed jobs are
    acceptable for the earliest prototype if simpler and reliable.
-   Object storage: S3-compatible interface. MinIO is the concrete
    provider for now --- development, on-premise, and production ---
    accessed only through the storage adapter (§2.5), so switching to
    AWS S3 or another S3-compatible provider later requires no call-site
    changes.
-   Containers: Docker and Docker Compose for local and on-premise
    deployment.
-   Observability: structured logs, metrics, tracing hooks and health
    endpoints. OpenTelemetry-compatible instrumentation is preferred.

Do not add a dependency without explaining why it is needed, its
maintenance status, and its impact on bundle size, runtime, security,
and operations.

### 2.3 Domain boundaries

Suggested Go layout:

``` text
backend/
  cmd/api/
  internal/
    platform/
      auth/
      tenancy/
      authorization/
      database/
      audit/
      events/
      storage/
      config/
      observability/
    modules/
      identity/
      tenants/
      legalentities/
      farms/
      facilities/
      batches/
      production/
      inventory/
      health/
      procurement/
      sales/
      accounting/
      analytics/
      notifications/
  proto/
  migrations/
  seeds/
  deployments/
  tests/
```

Each module owns its domain rules and application services. Repositories
expose domain-oriented methods; modules must not casually write to each
other's tables.

### 2.4 Data flow

-   UI calls typed API clients generated from protobuf contracts.
-   API authentication resolves user identity and active tenant
    membership.
-   Server derives tenant context from authenticated membership. Never
    trust a client-supplied `tenant_id`.
-   Authorization checks action, tenant, resource, scope, and
    assignment.
-   Domain service validates business rules.
-   Repository persists changes in a database transaction.
-   Audit record and outbox event are written in the same transaction
    when required.
-   Background workers process outbox events idempotently.
-   Analytics read models update from committed transactions or
    scheduled aggregation.
-   UI refreshes/invalidate queries based on returned results or events.

### 2.5 Third-party integration boundary

Never call a third-party SDK, client library, or network service
(object storage, email/SMS, payment gateway, push notifications, maps,
future AI APIs, etc.) directly from domain or application code.

-   Each external capability gets exactly one internal adapter package
    under `internal/platform/<capability>` (e.g. `internal/platform/storage`
    wraps the MinIO/S3 SDK). The vendor SDK's types and client are
    imported only inside that adapter package --- nowhere else in the
    codebase.
-   Domain and application code depends only on the interface the
    adapter exposes, shaped around this product's needs (e.g.
    `Put(ctx, key, reader) error`), not a passthrough of whatever the
    vendor SDK happens to expose.
-   Swapping providers (MinIO → AWS S3, one email provider → another)
    means rewriting the one adapter behind the interface, not updating
    every call site.
-   New adapters still follow the dependency-justification rule in
    §2.2.

### 2.6 Logging and global error handling

Logging goes through the same adapter discipline as §2.5: wrap the
chosen logging library (e.g. zap/zerolog) behind one internal
`internal/platform/observability/logging` package exposing a `Logger`
interface. No other package imports the vendor logging library
directly, and no package calls `fmt.Println`/`log.Println` for
application logging.

-   **Level is environment-driven.** A single `LOG_LEVEL` value
    (`debug`/`info`/`warn`/`error`) read once from `.env`/process
    config at startup sets the floor for the whole process. Changing
    verbosity is a deployment/config change, never a code change.
-   **Per-scope switching.** Logging can be selectively turned up for
    one Connect-RPC service/method or domain module (e.g. the
    `egg_production` or `accounting` module) without raising verbosity
    tenant-wide or process-wide. Drive this from an env-configured
    scope list (e.g. `LOG_DEBUG_SCOPES=egg_production,accounting`); the
    logger checks the per-call scope against this list before emitting
    below the global `LOG_LEVEL` floor for that scope. A scope override
    can only raise verbosity above the global default for the named
    scope --- it can never suppress `warn`/`error`, which always emit
    regardless of scope configuration.
-   Every log call still carries the request correlation ID (§13.4)
    regardless of scope filtering, and still follows §8's rule against
    logging secrets, tokens, or payment/health data.
-   **Global error handler.** Every Connect-RPC/gRPC handler is wrapped
    by a recovery interceptor: a panic is caught, logged through the
    central logger with its stack trace and correlation ID, and
    returned to the caller as a structured internal error --- the
    process itself must never crash from a handler panic. Background
    workers and outbox processors get the same per-job recovery so one
    bad job cannot take the whole worker pool down.
-   This is a safety net, not a substitute for explicit error handling;
    code must still return and handle errors normally. Every recovered
    panic is a bug to fix, and per §13.4 repeated/critical recoveries
    must be alertable, not treated as routine behavior.

------------------------------------------------------------------------

## 3. Multi-tenancy, legal entities, and authorization

### 3.1 Tenant and legal entity model

A **tenant** is the customer workspace and security boundary. A tenant
can own one or more **legal entities**. Farms and facilities are
operational locations and may be associated with a legal entity for
accounting.

Examples: - Small farm: one tenant, one legal entity, several farms. -
Larger group: one tenant, multiple legal entities, shared users,
separate books. - On-premise customer: one tenant installation, still
using the same logical model.

Never assume tenant, legal entity, farm, and facility are
interchangeable.

### 3.2 Tenant isolation

-   Every tenant-owned table includes `tenant_id` unless it is a truly
    global reference catalogue.
-   Use composite unique constraints and foreign keys that include
    `tenant_id` where practical, preventing cross-tenant references.
-   Set tenant context transaction-locally for PostgreSQL RLS.
-   Enable RLS on tenant-owned tables as defense in depth.
-   Application queries must still include tenant scope explicitly.
-   Never use a global unscoped repository method for customer data.
-   Background jobs must carry an explicit tenant identifier and
    re-establish tenant context.
-   Tests must prove Tenant A cannot read, update, delete, reference, or
    infer Tenant B records.
-   Avoid logging sensitive row contents or identifiers unnecessarily.

### 3.3 Permission model

Implement action-based permissions, not role-name checks.

Examples: - `farms.view`, `farms.create`, `farms.update` -
`facilities.view`, `facilities.assign` - `batches.view`,
`batches.create`, `batches.transfer`, `batches.close` - `eggs.view`,
`eggs.collect`, `eggs.grade`, `eggs.transfer`, `eggs.approve`,
`eggs.sell` - `feed.view`, `feed.receive`, `feed.issue`, `feed.consume`,
`feed.adjust` - `health.view`, `vaccination.schedule`,
`vaccination.record` - `mortality.record`, `mortality.approve` -
`inventory.view`, `inventory.transfer`, `inventory.adjust` -
`accounting.view`, `accounting.post`, `accounting.reverse`,
`accounting.close_period` - `reports.view`, `users.manage`,
`roles.manage`

Permission evaluation must consider: 1. Active tenant membership. 2.
Permission/action. 3. Resource ownership and tenant. 4. Scope: own,
assigned facility, assigned farm, or all tenant. 5. Resource-specific
conditions (e.g. batch is in assigned shed). 6. Explicit deny/allow
precedence if implemented. Deny must win. 7. Separation-of-duties rules
for sensitive approvals and financial posting.

Users cannot grant permissions they do not possess. Tenant Admin
bootstrap is a controlled setup path, not a bypass in ordinary APIs.
Frontend visibility is not authorization.

Support multiple roles per user and direct user permissions, but keep
the effective-permission algorithm documented, deterministic, tested,
and visible to authorized administrators. Avoid complex inheritance in
v1; default role templates are convenience presets, not automatic
hierarchical inheritance.

### 3.4 Tenant data lifecycle and purge

Provide a way to permanently delete a tenant's data --- in full, or
scoped to a date range as fine as a single day --- across every store
it lives in (Postgres today; object storage/MinIO; any future
secondary store). This is for tenant offboarding and data-retention
requests, not routine correction, and is on-demand only for the MVP
(no scheduled/automatic retention policy yet).

-   **Object storage key convention:** lay out tenant objects as
    `tenants/{tenant_id}/{yyyy}/{mm}/{dd}/{category}/{object_id}` (exact
    category segments depend on what is stored --- uploads, exports,
    generated reports, etc.). This makes deletion a prefix operation:
    delete everything under `tenants/{tenant_id}/` for full-tenant
    purge, under `.../{yyyy}/{mm}/` for a month, or `.../{yyyy}/{mm}/{dd}/`
    for a single day, with no listing/filtering pass required.
-   **Database side:** every tenant-owned table already carries
    `tenant_id` and `created_at` (§4), so date-range deletion is a scoped
    `DELETE ... WHERE tenant_id = $1 AND created_at >= $2 AND created_at
    < $3`. Do not add special partitioning for this alone.
-   **Module boundary stays intact:** the purge job does not reach into
    other modules' tables directly. Each module registers a `Purger`
    (e.g. `Purge(ctx, tenantID, dateRange) (PurgeSummary, error)`) with a
    central registry in `internal/platform/retention`. The job
    orchestrates; modules own the actual deletion of their own data.
    Keep the `Purger` interface storage-agnostic so a future secondary
    store plugs into the same registry without redesigning the job.
-   **This is a privileged, destructive path, not an API shortcut:**
    gate it behind its own permission (e.g. `tenant.purge`), separate
    from ordinary `accounting.*`/`inventory.*` permissions. Require a
    dry-run/preview step (record and byte counts per store) before any
    irreversible execution, and require a verified backup/export has
    been taken first, consistent with §0.3.
-   **It intentionally overrides immutability** --- posted accounting
    entries and stock ledger movements are otherwise immutable (§4.7,
    §5.1) --- but only through this one audited path, never through
    ordinary update/delete APIs.
-   **Durable record of the purge itself:** write a purge audit entry
    (who, tenant, scope, counts, timestamp) to a system-level log that
    is not itself subject to the tenant's own deletion, so there is
    still proof a purge happened after the tenant's data is gone.

------------------------------------------------------------------------

## 4. Core data model

Use UUID primary keys unless the existing project has a consistent
alternative. Use `created_at`, `updated_at`, and where useful
`created_by`, `updated_by`. Use `NUMERIC`/decimal for money and measured
quantities; never use floating-point types for financial values.

All tables below are conceptual starting points. Inspect existing schema
before creating or renaming anything. Add constraints, indexes, foreign
keys, and migration tests---not just columns.

### 4.1 Identity and tenant

-   `tenants`
-   `legal_entities`
-   `users`
-   `tenant_memberships`
-   `roles`
-   `permissions`
-   `role_permissions`
-   `user_roles`
-   `user_permissions`
-   `user_assignments`
-   `sessions` or secure refresh-token/session records
-   `audit_logs`
-   `outbox_events`

`tenant_memberships` connects users to tenants. A user may belong to
multiple tenants. A tenant may contain multiple legal entities.

### 4.2 Farms and facilities

-   `farms`
-   `facility_types`
-   `facilities`
-   `facility_relationships`
-   `facility_assignments`
-   `facility_equipment`
-   `equipment_maintenance`

Use generic facility terminology in the shared core. The poultry
template can label facility types as layer shed, brooder shed, rearing
shed, hatchery, godown, or other poultry-specific types. Avoid a generic
entity-attribute-value model for core relationships.

### 4.3 Batches and birds

-   `batches`
-   `batch_sources`
-   `batch_placements`
-   `batch_transfers`
-   `batch_movements`
-   `batch_status_history`
-   `batch_closures`

A batch can have multiple placements over time. A facility can contain
multiple batches. Bird counts must reconcile from placement, mortality,
transfers, sale/depletion, and approved adjustments. Preserve history;
do not overwrite the historical opening quantity.

### 4.4 Egg production and sales

-   `egg_collection_sessions`
-   `egg_grades`
-   `egg_collection_lines`
-   `egg_rejections`
-   `egg_transfer_requests`
-   `egg_transfer_receipts`
-   `egg_sales`
-   `egg_sale_lines`

Collection is an event and may occur multiple times per day. Store
collection date/time, farm, facility, batch, operator, grade, quantity,
unit, weight where applicable, rejected/damaged quantities, and status.

Receiving-side confirmation is mandatory for shed-to-godown transfer. A
transfer request is not a completed stock receipt. Sales must reduce
available egg stock through ledger movements.

### 4.5 Inventory, feed, and procurement

-   `godowns`
-   `inventory_categories`
-   `inventory_items`
-   `units_of_measure`
-   `unit_conversions`
-   `suppliers`
-   `purchase_orders`
-   `purchase_order_lines`
-   `goods_receipts`
-   `goods_receipt_lines`
-   `purchase_bills`
-   `purchase_bill_lines`
-   `inventory_lots`
-   `stock_movements`
-   `stock_transfer_requests`
-   `stock_transfer_receipts`
-   `stock_adjustments`
-   `feed_issues`
-   `feed_consumption`

Use an immutable stock ledger. Each movement records item, lot where
relevant, source and destination location, signed base quantity,
transaction unit and conversion snapshot, cost information, reference
transaction, actor, timestamp, and status.

Do not directly edit an on-hand quantity. If a balance cache exists, it
must be rebuildable from posted movements and reconciled regularly.

### 4.6 Health and mortality

-   `vaccines`
-   `vaccination_schedules`
-   `vaccination_records`
-   `medicines`
-   `medicine_usage`
-   `health_events`
-   `mortality_records`
-   `mortality_approvals`
-   `veterinarian_visits`

Health events should be batch-aware and facility-aware. Medicine usage
should create inventory movements. Mortality entries require the
configured supervisor approval before being treated as verified in
official reports. Preserve original entry and approval history.

### 4.7 Accounting and finance

Implement a genuine double-entry accounting foundation. Do not create a
fake ledger by summing operational tables.

Core tables: - `fiscal_years` - `accounting_periods` -
`chart_of_accounts` - `accounting_dimensions` - `journal_entries` -
`journal_lines` - `customers` - `customer_addresses` - `suppliers` -
`sales_invoices` - `sales_invoice_lines` - `purchase_bills` -
`purchase_bill_lines` - `payments` - `payment_allocations` -
`expenses` - `bank_accounts` - `bank_transactions` - `tax_codes` -
`document_sequences`

Each accounting book belongs to a legal entity. The tenant may have one
or multiple legal entities. Each legal entity has its own chart of
accounts, fiscal periods, base/functional currency, and ledger. Shared
tenant-level contacts may be supported, but transactions must be
attributed to the correct legal entity.

Accounting requirements: - Each posted journal entry balances: total
debits equal total credits. - Use exact decimal arithmetic and fixed
currency precision. - Posted journal entries are immutable. Correct them
with reversal and replacement entries. - Draft entries may be edited
according to permission. - Period close prevents posting to a closed
period except through a controlled reopen process. - Invoice and bill
numbers are unique within the relevant legal entity and document
series. - Payments may be allocated partially or fully to
invoices/bills. - Support accounts receivable, accounts payable,
cash/bank, income, expense, inventory, and cost-of-goods-sold
accounts. - Support dimensions for legal entity, farm, facility, batch,
and cost centre where applicable. - Operational transactions must create
accounting postings through explicit, idempotent posting services. -
Never create journal entries twice when a request is retried. - Keep
source transaction references on journal entries for traceability. -
Support trial balance, general ledger, profit and loss, balance sheet,
cash flow, receivable/payable aging, and farm/batch profitability
summaries. - Treat tax rules as configurable data, not hard-coded
country assumptions. - Do not claim compliance with any country's
accounting or tax legislation without a separately reviewed
localization.

For the demo, seed realistic but explicitly fictional legal entities,
invoices, bills, receipts, payments, taxes, and balanced journals. Mark
the demo environment and sample records clearly. Do not use real
customer or supplier data.

### 4.8 Configuration and localization

-   `tenant_settings`
-   `tenant_branding`
-   `enabled_modules`
-   `custom_field_definitions`
-   `custom_field_values`
-   `workflow_definitions`
-   `workflow_steps`
-   `approval_requests`
-   `unit_of_measure`
-   `currencies`
-   `locales` or locale resource files

Support tenant default language and user-selected language. Keep
translations in version-controlled locale files such as `en`, `hi`, and
`gu`, with English fallback. Do not store UI strings inline across
components. Use translation keys and interpolation/pluralization. Tenant
custom terminology should be a configuration overlay, not arbitrary
replacement of database identifiers.

### 4.9 Analytics read models

Create derived summary tables or materialized views only when needed: -
`daily_farm_metrics` - `daily_facility_metrics` -
`daily_batch_metrics` - `daily_inventory_metrics` -
`daily_financial_metrics`

Document each KPI formula and its source tables. Use approved/posted
data for official metrics; show pending/unverified data separately. Make
aggregation jobs idempotent and re-runnable.

------------------------------------------------------------------------

## 5. Transaction and workflow rules

### 5.1 Inventory ledger

Every stock movement has a lifecycle and a source reference. Examples: -
Purchase receipt: stock increases at receiving godown. - Shed feed
issue: stock decreases from godown and increases at shed/store location,
depending on inventory model. - Consumption: stock decreases from the
relevant location. - Transfer: source decrease and destination increase
must be atomic at receipt/acceptance according to the transfer model. -
Sale: egg stock decreases when sale is confirmed/fulfilled according to
the chosen sales workflow. - Adjustment: requires reason, actor,
permission, and approval when configured.

Never mutate posted movements. Corrections are compensating movements.

### 5.2 Approval workflow

For MVP, implement explicit, understandable states rather than a fully
generic workflow builder: - `draft` - `submitted` - `approved` -
`rejected` - `cancelled` - `received` where appropriate - `posted` for
accounting

Examples: - Worker records mortality → supervisor approves. - Supervisor
requests egg transfer → receiving godown operator confirms. - Manager
approves permitted stock adjustment. - Authorized accountant posts a
journal/invoice.

Store who submitted, approved/rejected, timestamps, comments/reasons,
and the state transition. Prevent self-approval for designated
separation-of-duties workflows where configured.

### 5.3 Batch bird reconciliation

Define a canonical bird balance calculation. It must account for: -
Initial placement. - Incoming transfers. - Outgoing transfers. -
Approved mortality. - Bird sales/depletion. - Approved corrections.

The balance shown on dashboards must be derived from these records or
from a validated projection. Do not let users arbitrarily overwrite a
batch's current bird count.

### 5.4 Egg reconciliation

Keep separate measures for: - Eggs collected. - Eggs graded/accepted. -
Eggs rejected/broken. - Eggs transferred. - Eggs received. - Eggs
sold. - Eggs returned. - Eggs adjusted/lost.

Reconcile stock by grade and location. Do not assume every collected egg
is saleable or accepted into a godown.

### 5.5 Accounting posting

Operational modules call accounting application services with a source
reference and idempotency key. The accounting module validates the legal
entity, period, account mapping, dimensions, currency, and balance
before posting.

Use an outbox for asynchronous downstream work. Do not use an eventually
consistent event as the only mechanism to guarantee an essential
financial posting. For critical posting within one PostgreSQL database,
use one transaction or a durable posting state with
retry/reconciliation.

------------------------------------------------------------------------

## 6. UI and design system --- mandatory

The product must feel fast, calm, predictable, and usable on low-end
Android devices, older laptops, and unstable networks.

### 6.1 Build the design system before feature screens

Build and document reusable primitives in this order:

1.  Design tokens: colors, typography, spacing, radii, borders, shadows,
    z-index, breakpoints.
2.  Typography: page title, section title, body, label, helper, caption,
    numeric KPI.
3.  Basic controls: Button, IconButton, Input, Textarea, Select,
    Checkbox, Radio, Switch, DatePicker.
4.  Feedback: Badge, Alert, Toast, InlineError, Skeleton, Spinner,
    EmptyState.
5.  Containers: Card, Panel, Divider, Stack, Grid, PageContainer.
6.  Data components: Table, DataTable, Pagination, FilterBar, Search,
    SortHeader.
7.  Forms: FormField, FieldGroup, FormSection, ValidationSummary.
8.  Navigation: Sidebar, MobileNavigation, Breadcrumbs, Tabs,
    PageHeader.
9.  Domain components: MetricCard, TrendIndicator, ApprovalStatus,
    StockQuantity, BatchStatus, FarmSelector.
10. Compositions: dashboard sections, report pages, approval inbox,
    operational entry forms.

All screens must compose these shared components. Do not create one-off
button, input, card, table, modal, badge, or status styles inside
feature pages.

### 6.2 Component API and consistency

-   Components must have clear typed props and predictable variants.
-   Prefer composition over a large number of boolean props.
-   Avoid duplicating visual logic across modules.
-   Keep domain-specific components separate from generic primitives.
-   Use semantic HTML elements and accessible labels.
-   Do not style broad HTML tags globally in ways that create
    unpredictable coupling. Use design tokens, utility classes, and
    component-scoped styles.
-   Do not use arbitrary per-page colors, spacing, shadows, or animation
    values.
-   Centralize icons and icon sizing.
-   Every interactive component must have hover, focus-visible, active,
    disabled, loading, and error states as relevant.
-   Use accessible keyboard interaction and visible focus indicators.
-   Avoid clickable `div` elements when a button or link is correct.

### 6.3 Low-end device performance

Performance is a product requirement, not a later optimization.

-   Keep transitions and animations off by default. No decorative page
    transitions, parallax, animated backgrounds, continuous motion, or
    large motion libraries.
-   Use only short, subtle feedback animations when they improve
    comprehension; respect `prefers-reduced-motion`.
-   Prefer CSS and native browser capabilities over JavaScript
    animation.
-   Avoid expensive blur/backdrop-filter effects, large shadows, complex
    gradients, and excessive nested layout wrappers.
-   Avoid rendering huge tables or lists all at once. Use pagination or
    virtualization only when justified by measured data volume.
-   Keep the initial JavaScript bundle small; lazy-load infrequent
    routes and heavy charts.
-   Do not load a charting library on pages that do not use charts.
-   Avoid unnecessary state libraries and duplicate data caches.
-   Prevent avoidable re-renders; memoize only when profiling
    demonstrates a benefit.
-   Optimize images, specify dimensions, use modern formats, lazy-load
    below-the-fold content, and provide sensible fallbacks.
-   Use compact chart defaults; do not animate charts on every render.
-   Provide a useful loading state without blocking the entire
    application.
-   Support low bandwidth through pagination, server-side filtering,
    small responses, and request deduplication.
-   Never fetch all tenant records to filter them in the browser.
-   Prefer server-side search, filtering, sorting, and pagination.
-   Debounce search input and cancel stale requests where appropriate.
-   Use responsive layouts that work at narrow widths without requiring
    desktop hover.
-   Test on throttled CPU/network profiles and a low-end viewport.

### 6.4 Accessibility

Target WCAG 2.2 AA where practical: - Semantic landmarks and heading
hierarchy. - Keyboard-only navigation. - Focus visibility and logical
focus order. - Form labels and accessible validation. - Sufficient
contrast. - Status conveyed by text/icon, not color alone. - Accessible
tables and dialogs. - Touch targets suitable for mobile use. -
Reduced-motion support. - Screen-reader announcements for important
async results.

### 6.5 UX patterns

-   Field workers should be able to record a common event in a few clear
    steps.
-   Keep forms short and grouped by task.
-   Default farm/facility/batch only when the user has one valid
    assignment; otherwise require selection.
-   Preserve form input after recoverable network errors.
-   Clearly label draft, pending, approved, rejected, and posted
    records.
-   Show confirmation before irreversible actions.
-   Prefer inline validation and actionable error messages.
-   Avoid showing owner-level financial data to operational roles.
-   Use date/time and units explicitly.
-   Do not rely on color alone for warning/approval states.
-   Every page needs loading, empty, error, and permission-denied
    states.

### 6.6 Dashboards

Provide role-aware dashboards from shared KPI and chart components: -
Owner: business-wide production, farm comparison, revenue, expenses,
profitability, cash/receivable/payable position, alerts. - Manager:
assigned farm/facility performance, batch health, pending approvals,
inventory and staff activity. - Supervisor: assigned sheds/batches,
today's collection/feed/mortality entries, pending tasks, submission
status.

Dashboard numbers must come from real persisted records or explicitly
labeled demo data. Never hardcode illustrative KPI values into
production components.

------------------------------------------------------------------------

## 7. API and protobuf rules

-   Protobuf definitions are the API contract; do not hand-maintain
    divergent frontend interfaces.
-   Generate Go and TypeScript clients using reproducible tooling.
-   Use versioned packages such as `farm.v1`.
-   Use stable field numbering. Never reuse deleted field numbers;
    reserve removed fields.
-   Use explicit request/response messages and pagination.
-   Use decimal strings or a documented decimal message for
    money/precise quantities; do not use `float` for financial values.
-   Include `tenant_id` in responses only where appropriate; never
    accept it as the authority for tenant context.
-   Include resource IDs, status, timestamps, and structured validation
    errors.
-   Use idempotency keys for operations that can be retried, especially
    stock, sales, payments, and journal posting.
-   Support request correlation IDs.
-   Do not expose database models directly as API messages.
-   Validate all inputs server-side, including enum values, ranges,
    ownership, state transitions, and cross-field constraints.
-   Use explicit API error codes. Do not return SQL errors, stack
    traces, internal paths, or secrets.
-   Document pagination semantics and filter limits.
-   Browser clients must use Connect-compatible transport or gRPC-Web
    with a correctly configured proxy. Do not assume browsers support
    native gRPC HTTP/2 directly.

------------------------------------------------------------------------

## 8. Authentication and security

-   Use a maintained authentication approach. Prefer secure, HTTP-only,
    Secure, SameSite cookies for browser sessions where compatible with
    deployment; implement CSRF protection for cookie-authenticated
    state-changing requests.
-   If using bearer tokens, keep access tokens short-lived and protect
    refresh tokens. Never store long-lived sensitive tokens in
    localStorage.
-   Hash passwords with a modern password hashing algorithm and suitable
    parameters.
-   Rate-limit login, password reset, and sensitive endpoints.
-   Protect against CSRF, XSS, SQL injection, IDOR/BOLA, SSRF, insecure
    file upload, and privilege escalation.
-   Use parameterized SQL and strict query scoping.
-   Validate file type, size, content, and storage path. Never trust
    filenames or MIME headers alone.
-   Store uploads outside the web root and use signed URLs with short
    expiry where appropriate.
-   Enforce TLS in deployed environments.
-   Set secure headers and a restrictive Content Security Policy
    appropriate to the app.
-   Keep secrets in environment/secret management, never source code.
-   Use separate least-privilege DB roles for migrations and runtime
    where practical.
-   Do not expose demo admin credentials in production. Demo login must
    be isolated and clearly labeled.
-   Audit role/permission changes, financial posting/reversal, inventory
    adjustments, batch closure, approvals, and sensitive configuration.
-   Avoid logging passwords, tokens, payment credentials, personal
    health data, or complete request bodies by default.
-   Provide account/session revocation and tenant membership
    deactivation.
-   Run dependency and container vulnerability checks in CI.

------------------------------------------------------------------------

## 9. Offline and unreliable-network readiness

The first release is responsive web-first; do not claim full offline
support unless implemented and tested.

Still design APIs and forms to be retry-safe: - Use idempotency keys for
create/post operations. - Preserve user-entered form values on
recoverable failures. - Show clear online/saving/saved/failed status. -
Avoid duplicate submissions on double-click or retry. - Use bounded
retries with exponential backoff and jitter for safe retryable
operations. - Do not retry non-idempotent operations without an
idempotency key. - Keep API payloads compact. - Use cursor pagination
and incremental fetches. - Avoid polling aggressively. - Cache only safe
reference data and static assets. - Define conflict semantics before
implementing offline writes. - Do not let a stale cached permission
decision authorize a sensitive action.

Future React Native clients may use SQLite and a synchronization queue.
That requires explicit conflict resolution, local encryption
considerations, device/session revocation, and server-side
reauthorization. Do not build an unsafe generic sync engine prematurely.

------------------------------------------------------------------------

## 10. Analytics and business definitions

Create a KPI dictionary. Every metric must specify: - Name and
description. - Formula. - Source records. - Included statuses. -
Date/time basis and timezone. - Farm/facility/batch dimensions. -
Whether it is provisional or verified. - Rounding and units.

Initial KPIs: - Live bird count. - Daily mortality and mortality rate. -
Hen-day egg production percentage. - Eggs collected, accepted, rejected,
transferred, and sold. - Feed issued and feed consumed. - Feed
consumption per live bird. - Egg revenue. - Feed cost and medicine
cost. - Operating expenses. - Gross margin and net profit according to
documented accounting definitions. - Receivables/payables and cash/bank
balances. - Batch-level production and profitability.

Example hen-day production:
`eggs collected on date / average live laying birds on date * 100`

Define average live laying birds consistently, accounting for placement,
mortality, transfer, and depletion during the date. Do not use opening
bird count as a shortcut when it materially distorts the metric.

Analytics must distinguish operational date from database timestamp. Use
farm timezone for farm-day reporting.

------------------------------------------------------------------------

## 11. Demo and seed data

Provide two distinct modes: 1. **Demo tenant:** preloaded fictional data
and safe interactive workflows. 2. **Clean tenant:** no operational demo
records; customer starts with setup wizard.

Demo data should include: - One fictional tenant with two legal entities
to demonstrate both single- and multi-company finance patterns. -
Multiple farms and facilities. - Several active and completed batches. -
Bird placements and transfers. - Several weeks/months of egg collections
and grading. - Egg transfers, receipts, sales, and returns/rejections. -
Feed purchases, receipts, lots, issues, consumption, and adjustments. -
Vaccination schedules and records. - Mortality entries with both pending
and approved states. - Customers, suppliers, invoices, bills, payments,
expenses, and balanced journal entries. - Users for owner, manager,
supervisor, worker, and godown operator. - Pending approvals, low-stock
warnings, and historical reports.

Requirements: - All demo data is clearly marked as fictional. - Seed
scripts are deterministic and safe to rerun. - Demo records cannot be
mistaken for real customer data. - Demo tenant cannot access other
tenants. - Reset/demo refresh tooling must never target production
data. - Include realistic relationships and reconciled quantities; do
not generate random inconsistent totals. - Add a seed validation test
for balanced journals, stock reconciliation, and bird-count
reconciliation.

------------------------------------------------------------------------

## 12. Testing strategy --- mandatory

Build tests alongside each module. Do not defer testing until the end.
Test-driven development is preferred: for domain logic, bug fixes, and
reconciliation/calculation code, write a failing test that states the
requirement (or reproduces the bug) before writing the code that makes
it pass.

### 12.1 Backend unit tests

Cover: - Domain calculations and validations. - Permission evaluation
and scope. - Batch bird reconciliation. - Egg grading and quantity
validation. - Stock movement and valuation calculations. - Approval
state transitions. - Accounting debit/credit balancing. -
Invoice/payment allocation. - Tax calculation boundaries. - KPI formulas
and timezone boundaries. - Idempotency behavior.

Use table-driven Go tests where appropriate. Test decimal calculations
without float rounding errors.

### 12.2 Database integration tests

Run against a real disposable PostgreSQL instance, not SQLite as a
substitute for PostgreSQL behavior.

Test: - Migrations from an empty database. - Migrations from the
previous supported schema. - Rollback or forward-recovery plan where
supported. - Unique constraints and foreign keys. - Cross-tenant foreign
key prevention. - RLS with tenant A and tenant B. - Transaction rollback
on partial failure. - Concurrent stock updates and lost-update
prevention. - Concurrent invoice numbering. - Journal posting
atomicity. - Outbox event persistence and idempotent processing.

### 12.3 API integration tests

For each endpoint/service test: - Valid request. - Missing required
fields. - Invalid values and boundary values. - Unauthenticated
request. - Authenticated user without permission. - User with permission
but wrong farm/facility assignment. - Cross-tenant resource ID. -
Invalid state transition. - Duplicate idempotency key. - Retry after
timeout. - Database failure. - Correct audit event. - Correct
response/error code.

### 12.4 Frontend tests

Use the existing test framework or Vitest + React Testing Library if no
framework exists.

Test: - Reusable component variants and states. - Form validation and
accessible labels. - Loading, empty, error, disabled, and
permission-denied states. - Role-aware navigation and action
visibility. - Server-side filter/pagination behavior. - Network error
recovery and retained input. - Date/time and locale formatting. -
Dashboard KPI rendering from API data. - No sensitive data visible to
unauthorized roles.

Do not rely on frontend tests to prove authorization; backend tests must
prove it.

### 12.5 End-to-end tests

Use Playwright or the repository's existing browser automation.

Required MVP journeys:

**Journey A --- tenant setup** 1. Create or initialize a tenant. 2.
Create a legal entity. 3. Create a farm and facilities. 4. Create users
and assign roles. 5. Assign users to farms/facilities. 6. Verify users
see only permitted resources.

**Journey B --- batch placement** 1. Create a batch. 2. Record source
and purchase/arrival details. 3. Place birds in a facility. 4. Verify
live bird count. 5. Transfer part of a batch to another facility. 6.
Confirm receiving side. 7. Verify both facility and batch balances.

**Journey C --- egg collection and stock** 1. Supervisor records
multiple collection sessions. 2. Add grades, quantities, weights, and
damaged eggs. 3. Submit for required approval. 4. Request transfer to
godown. 5. Godown operator confirms receipt. 6. Verify grade-wise stock
ledger and dashboard totals.

**Journey D --- feed** 1. Record feed purchase and goods receipt. 2.
Verify lot, expiry, cost, and godown balance. 3. Issue feed to a
shed/batch. 4. Record consumption. 5. Verify stock and feed analytics.
6. Attempt unauthorized adjustment and verify rejection.

**Journey E --- health and mortality** 1. Create vaccination schedule.
2. Record vaccination. 3. Record medicine purchase and usage. 4. Worker
submits mortality. 5. Supervisor approves it. 6. Verify batch live count
and health history. 7. Verify medicine stock decreases correctly.

**Journey F --- sales and accounting** 1. Create customer and sales
invoice. 2. Sell accepted egg stock. 3. Verify stock decrease. 4. Verify
accounts receivable and journal entries. 5. Receive partial payment. 6.
Verify outstanding balance and cash/bank posting. 7. Verify trial
balance balances. 8. Reverse a posted transaction through a reversal
entry. 9. Verify original journal remains immutable.

**Journey G --- procurement and expenses** 1. Create supplier and
purchase bill. 2. Receive inventory. 3. Verify accounts payable and
inventory accounting. 4. Record expense. 5. Pay supplier. 6. Verify
payment allocation and ledger.

**Journey H --- role-based access** 1. Login as owner, manager,
supervisor, worker, and godown operator. 2. Verify each role's allowed
pages and actions. 3. Attempt direct API calls for forbidden actions. 4.
Attempt cross-farm and cross-tenant access. 5. Verify server-side denial
and audit behavior.

**Journey I --- demo data** 1. Login to demo environment. 2. Inspect
dashboards and historical data. 3. Add a new operational entry. 4.
Verify analytics update. 5. Verify demo data remains isolated.

### 12.6 Performance and low-end tests

Establish measurable budgets and report actual results. Suggested
initial targets, to be validated against representative devices: -
Initial route usable without loading every module. - Keep initial
compressed JavaScript bundle lean; target under approximately 250 KB
gzip for the core shell where practical, excluding separately
lazy-loaded charts and rare modules. - Avoid long main-thread tasks;
investigate any task over 50 ms in critical interactions. - Common form
interaction should feel responsive on a throttled mid/low-tier device. -
Dashboard API requests should be paginated/aggregated and avoid N+1
calls. - Avoid large unbounded DOM lists. - Test at 360 px width and on
a low-end Android emulation profile. - Test CPU throttling and slow
network profiles. - Measure Lighthouse performance/accessibility on
representative routes. - Test reduced-motion preference. - Verify that
disabling animation does not remove essential state feedback.

Do not claim these targets are met without measurements. If a target is
unrealistic, document measured baseline and a remediation plan.

### 12.7 Security tests

Include: - Tenant isolation and IDOR/BOLA tests. - Permission escalation
tests. - SQL injection tests through parameterized query paths. -
XSS-safe rendering tests. - CSRF tests if cookie auth is used. - Upload
validation tests. - Rate-limit tests. - Session expiration/revocation
tests. - Secret scanning and dependency/container scanning in CI. -
Financial immutability and period-lock tests.

------------------------------------------------------------------------

## 13. CI, migrations, deployment, and operations

### 13.1 CI pipeline

At minimum: 1. Format check. 2. Static analysis and lint. 3. Frontend
type check. 4. Frontend unit tests. 5. Backend unit tests. 6. Protobuf
generation consistency check. 7. Database migration/integration tests.
8. API integration tests. 9. Build frontend and backend. 10. Container
build and vulnerability scan. 11. Selected Playwright smoke/e2e tests.

Fail CI on formatting, type, test, generation drift, or migration
failures.

### 13.2 Database migrations

-   Migrations are version-controlled and immutable after being applied
    in shared environments.
-   Never edit an already-applied migration to change its meaning.
-   Prefer additive, backward-compatible changes.
-   For risky changes use expand/migrate/contract.
-   Include indexes and constraints intentionally.
-   Consider lock duration and table size.
-   Test migration on realistic data volume where relevant.
-   Back up before production schema changes.
-   Document rollback or forward-fix strategy.
-   Never run migrations automatically from every application replica at
    startup without a safe migration lock/process.

### 13.3 Deployment

Provide: - Local development Docker Compose. - Cloud deployment
configuration. - Single-customer on-premise Docker Compose. -
Environment variable reference with safe example values only. - Health
and readiness endpoints. - Database backup and restore documentation. -
Object storage backup considerations. - Upgrade and rollback guide. -
Demo seed procedure. - Secure initial admin bootstrap procedure.

Do not hardcode production domains, credentials, cloud account IDs, or
customer-specific settings.

### 13.4 Observability

-   Structured logs with correlation/request IDs, through the central
    logging adapter and env-driven level/scope switching defined in
    §2.6.
-   Metrics for request latency, errors, DB pool saturation, job
    failures, queue depth, and critical business workflow failures.
-   Traces across API, database, and background processing where
    practical.
-   Health checks distinguish liveness from readiness.
-   Avoid sensitive values in logs and metric labels.
-   Alert on failed accounting postings, inventory reconciliation
    mismatches, outbox backlog, and repeated authorization failures.

### 13.5 Backup and recovery

Document and test: - PostgreSQL backup schedule and retention. -
Point-in-time recovery if supported by the deployment. - Object storage
backup/versioning strategy. - Restore procedure into a clean
environment. - Recovery time and recovery point objectives as explicit
deployment settings. - On-premise customer responsibility and support
boundaries.

------------------------------------------------------------------------

## 14. Repository documentation required

Maintain these documents as the project grows:

``` text
/
  AGENTS.md
  README.md
  CONTRIBUTING.md
  SECURITY.md
  CHANGELOG.md
  docs/
    implementation/
      IMPLEMENTATION_PLAN.md
      PHASE_LOG.md
    product/
      MVP_SCOPE.md
      USER_ROLES.md
      WORKFLOWS.md
      KPI_DICTIONARY.md
    architecture/
      SYSTEM_OVERVIEW.md
      DOMAIN_BOUNDARIES.md
      DATA_MODEL.md
      ADR/
    api/
      PROTOBUF_GUIDE.md
      API_ERROR_MODEL.md
    database/
      MIGRATIONS.md
      TENANT_ISOLATION.md
      ACCOUNTING_MODEL.md
      INVENTORY_LEDGER.md
    ui/
      DESIGN_SYSTEM.md
      ACCESSIBILITY.md
      PERFORMANCE_BUDGET.md
    operations/
      LOCAL_DEVELOPMENT.md
      CLOUD_DEPLOYMENT.md
      ON_PREMISE_DEPLOYMENT.md
      BACKUP_RESTORE.md
    testing/
      TEST_STRATEGY.md
      E2E_SCENARIOS.md
```

Add nested `AGENTS.md` files for frontend, backend, migrations,
infrastructure, or other areas only when they need more specific
instructions. Keep this root file authoritative and avoid contradictory
duplicated guidance.

### Architecture Decision Records

Create ADRs for decisions that are expensive to reverse, including: -
Modular monolith and module boundaries. - Connect RPC/protobuf
transport. - Tenant isolation/RLS strategy. - Legal entity and
accounting ownership. - Inventory valuation and stock ledger. -
Accounting posting and reversal. - Authentication/session approach. -
Demo tenant isolation. - On-premise deployment and upgrade model. -
Future offline sync/conflict resolution.

Each ADR should contain context, decision, alternatives, consequences,
security impact, and date/status.

------------------------------------------------------------------------

## 15. Implementation sequence

Build in vertical slices. Each milestone must include UI, API,
persistence, permissions, audit, tests, and documentation.

### Phase 0 --- repository foundation

-   Inspect and document existing code.
-   Establish formatting, linting, tests, CI, Docker development
    environment.
-   Create design tokens and basic reusable components.
-   Set up PostgreSQL migrations and protobuf generation.
-   Establish secure configuration and logging.

### Phase 1 --- identity and tenant foundation

-   Tenant, legal entity, user, membership, session.
-   Login/logout and session handling.
-   Roles, permissions, assignments.
-   Tenant-scoped repositories and RLS.
-   Admin bootstrap and audit logs.
-   Cross-tenant tests.

### Phase 2 --- farm, facility, and batch

-   Farm/facility management.
-   Facility types.
-   Batch creation, sourcing, placement, transfer, closure.
-   Bird reconciliation.
-   Owner/manager/supervisor navigation and views.

### Phase 3 --- egg production and inventory

-   Collection sessions and grades.
-   Rejection/damage records.
-   Godowns and stock ledger.
-   Transfer request/receipt.
-   Egg sales and stock reduction.
-   Inventory reconciliation tests.

### Phase 4 --- feed and health

-   Feed catalogue and purchases.
-   Goods receipts, lots, expiry.
-   Feed issue and consumption.
-   Vaccination and medicine records.
-   Mortality submission and approval.
-   Batch health history.

### Phase 5 --- finance

-   Chart of accounts per legal entity.
-   Fiscal periods.
-   Journal entries and journal lines.
-   Customer/supplier invoices and bills.
-   Payments and allocations.
-   Inventory and sales accounting mappings.
-   Trial balance, general ledger, P&L, balance sheet, cash flow.
-   Double-entry, reversal, idempotency and period-lock tests.

### Phase 6 --- dashboards and reports

-   KPI dictionary.
-   Aggregation jobs/read models.
-   Role-aware dashboards.
-   Farm/facility/batch/date filters.
-   Operational and financial reports.
-   Demo seed and validation.

### Phase 7 --- hardening and delivery

-   E2E test suite.
-   Performance and accessibility checks.
-   Security checks.
-   Cloud and on-premise packaging.
-   Backup/restore verification.
-   Setup guide and demo walkthrough.
-   Release notes and known limitations.

Do not start all phases simultaneously. Finish and test a vertical slice
before expanding the surface area.

------------------------------------------------------------------------

## 16. Required output from an agent before implementation

For a substantial feature, first provide:

1.  **Repository assessment:** existing relevant files and
    implementation state.
2.  **Scope:** what will and will not be changed.
3.  **Design:** data model/API/UI flow and module boundaries.
4.  **Security:** tenant, permission, validation, audit, and data
    exposure considerations.
5.  **Failure behavior:** retries, duplicate requests, partial failure,
    and rollback.
6.  **Tests:** unit, integration, authorization, e2e, and performance
    cases.
7.  **Migration plan:** schema changes, compatibility, rollout, and
    rollback.
8.  **Acceptance criteria:** observable conditions proving completion.

After implementation, report: - Files changed. - Schema/API changes. -
Tests run and exact results. - Security and performance
considerations. - Known limitations. - Manual verification steps, if
any.

For small, low-risk changes, keep the plan concise and proceed without
unnecessary ceremony.

------------------------------------------------------------------------

## 17. Final product acceptance checklist

The MVP is not ready for demonstration until all applicable items pass.

### Product

-   [ ] Owner, manager, supervisor, and worker workflows are usable.
-   [ ] Farms, facilities, batches, and bird movements reconcile.
-   [ ] Multiple daily egg collections work.
-   [ ] Grading, rejection, transfer, receipt, and sales reconcile.
-   [ ] Feed purchases, lots, issues, and consumption reconcile.
-   [ ] Health, vaccination, medicine, and mortality history work.
-   [ ] Approvals and audit trails are visible to authorized users.
-   [ ] Financial transactions create balanced journals.
-   [ ] Trial balance balances and financial statements reconcile.
-   [ ] Dashboard values come from persisted data and documented
    formulas.
-   [ ] Demo and clean environments are separate.

### Security

-   [ ] Tenant isolation tests pass.
-   [ ] Role and facility-scope tests pass.
-   [ ] Sensitive financial actions are permission-protected.
-   [ ] Secrets are not present in repository or logs.
-   [ ] Session and upload security checks pass.
-   [ ] Posted stock/accounting history cannot be silently edited or
    deleted.

### UI and performance

-   [ ] Shared design system is used throughout.
-   [ ] No unnecessary transitions or decorative motion.
-   [ ] Reduced-motion preference is respected.
-   [ ] Core screens work at 360 px width.
-   [ ] Forms preserve input on recoverable failures.
-   [ ] Loading, empty, error, and forbidden states exist.
-   [ ] Dashboard and tables use bounded data fetching.
-   [ ] Low-end CPU/network checks are recorded.
-   [ ] Keyboard and accessibility checks pass.

### Delivery

-   [ ] Local development setup works from documented instructions.
-   [ ] Cloud deployment configuration is documented.
-   [ ] On-premise deployment works using the same application build.
-   [ ] Migrations run from a clean database.
-   [ ] Backup and restore have been tested.
-   [ ] Demo seed is deterministic and internally consistent.
-   [ ] CI passes and known failures are documented.

------------------------------------------------------------------------

## 18. Non-negotiable reminders

1.  Build the layer poultry MVP first; keep broader industry support as
    an architectural direction, not an MVP feature.
2.  Prefer a complete working workflow over a visually impressive but
    non-functional screen.
3.  Build reusable UI primitives before building many pages.
4.  Optimize for low-end devices and low bandwidth from the beginning.
5.  Avoid unnecessary transitions, animation, heavyweight dependencies,
    and huge client-side data loads.
6.  Keep tenant isolation and server-side authorization in every data
    path.
7.  Use immutable ledgers for inventory and posted accounting.
8.  Support one or multiple legal entities per tenant; make the
    single-company path easy.
9.  Keep demo data fictional, deterministic, clearly labeled, and
    isolated.
10. Do not over-engineer microservices, generic workflow engines,
    multi-industry templates, or offline sync before the MVP needs them.
11. Do not claim tests, security, accessibility, performance, or
    deployment work passed unless they were actually run and verified.
12. Keep documentation and tests synchronized with every meaningful
    implementation change.

**North star:** A farm owner can understand business performance; a
manager can control operations; a supervisor can complete daily work
quickly; and every important number can be traced back to a verified
operational or accounting transaction.
