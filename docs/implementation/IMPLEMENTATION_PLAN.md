# Implementation Plan — Phases 3 through 7

This file is for an implementing agent (Kiro) to follow phase by phase. It
does not replace `AGENTS.md` — read that in full first, every time, along
with `CLAUDE.md`. This file adds what `AGENTS.md` cannot know in advance:
the concrete patterns this specific codebase has already established, and
the exact sequencing/dependencies between phases.

**Rule for every phase below: implement one phase fully (backend, tests,
self-review, frontend, live verification), update
`docs/implementation/PHASE_LOG.md` with that phase's entry per its
template, and only then move to the next phase.** Do not start phase N+1
before phase N's log entry exists.

If anything in a phase is genuinely ambiguous and not resolvable from
`AGENTS.md`, state the assumption you're making and why in the phase's log
entry, under "Deviations" — do not silently invent a product decision
(`AGENTS.md` §0.2).

---

## Conventions already established — follow exactly, do not reinvent

These are drawn from the actual code in this repo (Phases 0–2), not just
the spec. Read the referenced files before writing anything.

**Tenant isolation / RLS**
- Every tenant-owned table: `tenant_id uuid not null references tenants(id)`,
  RLS enabled, policy `USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)`
  (see any `CREATE POLICY` in `migrations/000002_identity.up.sql` or
  `migrations/000003_farms.up.sql`).
- Child tables reference `(tenant_id, id)` composite keys on their parent
  (`UNIQUE (tenant_id, id)` + `FOREIGN KEY (tenant_id, parent_id) REFERENCES parent (tenant_id, id)`),
  so the database — not just RLS — refuses a cross-tenant reference. Do
  this for every new parent/child relationship.
- All tenant-scoped queries run through `database.WithTenant(ctx, pool, tenantID, func(tx pgx.Tx) error { ... })`
  (`backend/internal/platform/database/tenant.go`). This does `SET LOCAL ROLE farmops_app`
  + `set_config('app.tenant_id', ...)` inside a transaction. There is no
  other sanctioned way to touch tenant-owned tables from a handler.
- `GRANT` only what the new tables need to `farmops_app`. For
  append-only/immutable ledgers (anything AGENTS.md §5.1 calls a ledger),
  grant `SELECT, INSERT` only — no `UPDATE`/`DELETE`. For tables with a
  real workflow-status transition (like `batch_transfers.status`), grant
  `UPDATE` on only the specific columns that transition legitimately
  changes (see `GRANT UPDATE (status, received_by, received_at) ON batch_transfers`
  in `migrations/000003_farms.up.sql`) — every other column stays
  correction-by-new-row only, enforced by Postgres column privileges, not
  just code discipline.
- Facility/farm/other resource scoping (AGENTS.md §3.3's "assigned
  facility/farm" scope) reuses `user_assignments` (`scope_type`,
  `scope_id`) and `backend/internal/platform/auth/scope.go`'s
  `AssignedFacilityIDsFor`/`FacilityScope`. **Empty result = unrestricted
  tenant-wide scope** (the owner/admin convention — nobody seeds
  assignment rows for them), never "assigned to nothing". A malformed
  `scope_id` must fail closed (return an error), never be silently
  skipped. Extend this same table with new `scope_type` values if a new
  resource needs assignment-based scoping (e.g. `scope_type = 'godown'`)
  rather than inventing a parallel table.

**Auth / permissions**
- Tenant and user always come from the authenticated session
  (`auth.PrincipalFrom(ctx)`), never from a request field. Do not add a
  `tenant_id` field to any new request message.
- New permission codes go in the relevant migration's
  `INSERT INTO permissions (code) VALUES (...) ON CONFLICT (code) DO NOTHING;`
  and get granted to the demo roles in `seeds/dev_seed.sql` (append, never
  edit a previous phase's seed statements in place — append new
  `INSERT ... ON CONFLICT` blocks under a new `-- Phase N: ...` comment
  header, same pattern already in that file).
- Do not touch `backend/internal/modules/identity/`, the session/CSRF
  mechanics, or the recovery/correlation interceptors unless a phase
  explicitly calls for it.

**Migrations**
- Next migration is `migrations/000004_....up.sql` / `.down.sql`. Never
  edit an already-committed migration (000001–000003) — they're
  immutable once applied, per `AGENTS.md` §13.2.
- Add the new migration file to `docker-compose.yml`'s postgres service
  volume mounts, in order, following the existing `0N_name.sql` pattern.
  `docker compose down -v && up --build` re-initializes from a fresh
  volume to pick up new migrations/seed data — this is fine, it's
  reproducible fictional demo data (`AGENTS.md` §11), never run this
  against anything that isn't local dev.

**Testing**
- TDD for pure business-logic functions: write the failing test first
  (see `backend/internal/modules/batches/reconcile_test.go`), then the
  implementation. Any formula AGENTS.md calls "derived" (bird counts, egg
  reconciliation measures, stock balances) must be a pure, DB-free
  function, unit tested exhaustively, called by the handler — never
  computed in SQL.
- DB/API integration tests run against a real Postgres via
  `TEST_DATABASE_URL`, using `backend/internal/testapi` (extend it, don't
  duplicate it) — never SQLite.
- **After implementing and before declaring a phase done, re-read your own
  diff as a skeptical reviewer**, specifically checking: every handler
  goes through `WithTenant` with no path touching the privileged pool;
  every list/view endpoint applies the facility/assignment scope filter
  consistently (not just on the first one you wrote); multi-step
  operations that must be atomic (e.g. "a batch never exists without its
  first placement") actually share one transaction; any quantity/count
  that can be contested by concurrent requests is re-checked under a row
  lock (`SELECT ... FOR UPDATE`) at the point of commitment, not just at
  the point of request. This exact process caught a real concurrency bug
  (double-spent transfer quantity) and a real scope leak (restricted
  users seeing out-of-scope facility counts) in Phase 2 — do not skip it.
  Record what you found in the phase log, even if "nothing found".

**Frontend**
- i18n is mandatory from the first string you write: add keys to
  `frontend/src/locales/en.json`, `hi.json`, `gu.json` (real Hindi/Gujarati
  translations, not copies of English), use `useTranslation()`'s `t()` —
  never an inline literal. `npm run lint` runs
  `frontend/scripts/check-locales.mjs`, which fails the build if the three
  files' keys drift out of parity — keep it passing.
- Never translate real data (names, codes, dates, numbers) — only UI
  chrome/labels.
- Every name that could be long (farm/facility/batch/user/supplier/item
  name) goes through `<Truncate>` (`frontend/src/components/Truncate.tsx`,
  15-char default) for the trim+tooltip convention.
- Reuse existing primitives before creating new ones: `Card`, `KpiTile`,
  `PageHeader`, `Button`, `Field`, `InlineError`, `Skeleton`,
  `StatusMessage`, `EntryStatusBadge`, `Avatar`, the chart components
  under `components/charts/`. Only add a new shared primitive when an
  existing one genuinely doesn't fit — and put it in `components/`, not
  duplicated inline in a page.
- Permission-gated UI **omits** controls the signed-in user's permissions
  don't cover — never render them disabled/greyed. (`AppShell`'s
  `navForRoles` and every page built so far follow this.)
- Mobile-first: write the unprefixed (mobile) Tailwind classes first, add
  `md:`/`lg:` overrides for wider viewports, same as every existing page.
- `useAuth()` (`frontend/src/lib/auth.tsx`) gives `state.user.permissions`,
  `.roles`, `.assignedFacilities`. Gate pages/controls on `permissions`,
  never on `roles` (roles are display-only per `AGENTS.md` §3.3 — this is
  already how `OwnerDashboard`/`FarmsPage`/`BatchesPage` work, keep it
  that way).

---

## Phase 3 — Egg production and inventory

AGENTS.md: §4.4 (egg production), §4.5 (inventory — build the *generic*
ledger now since both this phase and Phase 4 need it), §5.1 (ledger
rules), §5.4 (egg reconciliation), §12.1–§12.3 (test requirements).

### Scope
- Generic stock ledger, reusable by eggs now and feed in Phase 4:
  `godowns`, `units_of_measure`, `unit_conversions`, `inventory_categories`,
  `inventory_items`, `inventory_lots`, `stock_movements`. Treat eggs
  (by grade) as inventory items flowing through this ledger.
- Egg-specific: `egg_collection_sessions`, `egg_grades`,
  `egg_collection_lines`, `egg_rejections`, `egg_transfer_requests`,
  `egg_transfer_receipts`, `egg_sales`, `egg_sale_lines`.
- Egg transfer (shed → godown) reuses the exact request/receive pattern
  already built for batch transfers (`batch_transfers` /
  `RequestBatchTransfer` / `ReceiveBatchTransfer` /
  `ListPendingTransfers`) — do not invent a different shape for this one;
  generalize or mirror it.
- Permissions: `eggs.view`, `eggs.collect`, `eggs.grade`, `eggs.transfer`,
  `eggs.approve`, `eggs.sell`, `inventory.view`, `inventory.transfer`,
  `inventory.adjust`.

### Explicitly out of scope this phase
- Feed-specific catalogue/issue/consumption (Phase 4 — it reuses this
  phase's ledger tables, doesn't duplicate them).
- Real accounting postings for egg sales (Phase 5). `egg_sales` is a real
  operational record and reduces stock for real, but it does **not** yet
  create a journal entry — there is no accounting module yet. Do not fake
  one. Note the integration point plainly in the log so Phase 5 knows to
  wire it in.

### Business rules (non-negotiable)
- Stock ledger is append-only: `stock_movements` rows are never
  updated/deleted (same column-grant pattern as `batch_placements`).
  Corrections are compensating movements, not edits.
- Keep egg measures separate per AGENTS.md §5.4: collected, graded/
  accepted, rejected, transferred, received, sold, returned, adjusted —
  do not conflate "collected" with "sellable stock"; rejected/damaged
  eggs must not be transferable or sellable.
- A transfer is not a completed receipt until the receiving side confirms
  (same as batches).
- Idempotency: egg sale and stock-adjustment operations must accept an
  idempotency key and never double-apply on retry (`AGENTS.md` §7/§9) —
  this project hasn't needed idempotency keys yet (nothing retries), so
  design the mechanism now: store it on the row, reject/short-circuit a
  repeat with the same key.

### Security
- Same tenant/RLS/`WithTenant`/facility-scope pattern as Phase 2 — no
  exceptions.
- Concurrent stock adjustment: mirror the `SELECT ... FOR UPDATE` +
  re-check-under-lock pattern from `ReceiveBatchTransfer` for any
  operation that decrements a lot/location's available quantity (e.g. two
  concurrent sales against the same lot).

### Tests
- Pure reconciliation functions (collected/accepted/rejected/transferred/
  sold/returned/adjusted balance), TDD, table-driven.
- Cross-tenant isolation on every new table.
- Permission-denied and facility-scope-denied cases on every new
  list/create/transfer/sell endpoint.
- A concurrency test for the stock race condition, same style as
  `batches`' four-concurrent-receipts test.

### Frontend
- Egg Production page: collection entry (can reuse `WorkerEntry`'s
  mobile-first entry pattern for the worker role), grading/rejection UI,
  transfer request/receive (reuse `BatchesPage`'s transfer UI pattern),
  sales form. Gate every control by permission, per the conventions above.
- Replace the `/eggs` `WorkerShortcutPage` placeholder path appropriately
  once there's a real egg-collection form to shortcut to (it currently
  shortcuts to the demo-store worker entry; decide whether that in-memory
  demo flow is replaced now or stays until Phase 4's mortality work — say
  explicitly which, in the log).

---

## Phase 4 — Feed and health

AGENTS.md: §4.5 (feed/procurement side), §4.6 (health/mortality), §5.1,
§5.2 (approval workflow — mortality specifically).

### Scope
- Feed catalogue as `inventory_items` (reuse Phase 3's ledger — don't
  recreate it), `suppliers`, `purchase_orders`/lines, `goods_receipts`/
  lines, `purchase_bills`/lines (operational records only — no GL posting
  yet, same deferral note as Phase 3's egg sales), `inventory_lots` with
  expiry, `feed_issues`, `feed_consumption`.
- Health: `vaccines`, `vaccination_schedules`, `vaccination_records`,
  `medicines`, `medicine_usage` (must create a `stock_movements` row
  against medicine stock — reuse Phase 3's ledger), `health_events`,
  `mortality_records`, `mortality_approvals`, `veterinarian_visits`.
- Permissions: `feed.view`, `feed.receive`, `feed.issue`, `feed.consume`,
  `feed.adjust`, `health.view`, `vaccination.schedule`,
  `vaccination.record`, `mortality.record`, `mortality.approve`.

### This phase retires real demo debt — do this explicitly
- **Mortality submission+approval is currently faked entirely in the
  frontend**: `frontend/src/lib/demoStore.tsx` holds an in-memory,
  browser-only worker-entry queue (egg collection + mortality) with its
  own approve/reject reducer, explicitly labeled in the UI as "not saved
  to the server". This phase is where mortality becomes real: build
  `mortality_records`/`mortality_approvals` backed by actual RPCs, wire
  `WorkerEntry`'s mortality submission and `ApprovalQueue`'s
  approve/reject to them, and **delete** the mortality half of
  `demoStore.tsx`'s fake queue (egg-collection submission can stay
  in-memory until Phase 3's egg RPCs are wired to it, or get wired too if
  Phase 3 already built the real egg-collection endpoint — whichever is
  true by the time you reach this phase, say which in the log).
- Batch bird reconciliation (`backend/internal/modules/batches/reconcile.go`)
  currently has **no mortality term** by design (it was built before
  mortality existed, and the file says so in a comment). Add it now:
  approved mortality must subtract from a facility's live count. Update
  `LiveCountByFacility`/`TotalLiveCount`'s signature and every call site,
  and update/extend `reconcile_test.go` accordingly — don't leave the old
  zero-mortality formula silently running once real mortality data
  exists.

### Business rules
- Mortality requires supervisor approval before being "verified" in any
  report or before it affects the reconciliation above — an unapproved
  mortality entry must not move the live count.
- **Separation of duties**: the submitter of a mortality record must not
  be able to approve their own submission. This is the first place this
  project enforces AGENTS.md §5.2's self-approval rule — implement it as
  a reusable check (e.g. `submitted_by != approving user`) since Phase 2
  left an analogous gap open (a batch-transfer requester can currently
  receive their own transfer — tracked, not fixed, in Phase 2's log).
  Fix that one too while you're building this mechanism, and note it in
  this phase's log as a carried-over fix, not new scope creep.
- Medicine usage must create a real stock movement (medicine stock goes
  down when used) — don't just log an event with no ledger effect.

### Security
- Same tenant/RLS/`WithTenant` pattern.
- Separation-of-duties check above must be server-side and tested (submit
  as user A, attempt to approve as user A, expect denial; approve as user
  B with the right permission, expect success).

### Tests
- Mortality approval state machine (draft/submitted/approved/rejected),
  self-approval denial, reconciliation with mortality included (TDD,
  update existing reconcile tests).
- Feed issue/consumption stock movements, lot expiry handling.
- Cross-tenant + permission-denied on every new endpoint.

### Frontend
- Feed & Inventory page (replace its placeholder): purchase/goods
  receipt entry, feed issue/consumption recording, lot/expiry display.
- Health & Mortality page (replace its placeholder): vaccination
  schedule/record, medicine usage, mortality submission (worker) and
  approval (supervisor/manager) wired to the real backend — this
  replaces the in-memory `ApprovalQueue` data source for mortality
  entries specifically; keep the component, change what feeds it.

---

## Phase 5 — Finance

AGENTS.md: §4.7 (accounting), §5.5 (posting), §7 (money-as-string /
decimal rule — already followed everywhere so far, keep it up).

### Scope
- `fiscal_years`, `accounting_periods`, `chart_of_accounts`,
  `accounting_dimensions`, `journal_entries`, `journal_lines`,
  `customers`, `customer_addresses`, `suppliers` (if not already added in
  Phase 4), `sales_invoices`/lines, `purchase_bills`/lines (if Phase 4
  only built the operational shell, give it a real accounting mapping
  now), `payments`, `payment_allocations`, `expenses`, `bank_accounts`,
  `bank_transactions`, `tax_codes`, `document_sequences`.
- A single idempotent posting service
  (`backend/internal/modules/accounting/post.go` or similar): operational
  modules call it with a source reference + idempotency key; it validates
  legal entity, period (not closed), account mapping, dimensions,
  currency, and that debits = credits, inside one transaction. Retrying
  the same idempotency key must never create a second journal entry.
- **Wire Phase 3's egg sales and Phase 4's purchase bills/medicine usage
  into real postings now** — this is the point where the "no GL posting
  yet" notes from those phases get resolved. Don't leave them
  permanently operational-only.

### Business rules
- Every posted journal entry balances (debits = credits), exact decimal
  arithmetic, `NUMERIC` only — never float, anywhere in this module.
- Posted journal entries are immutable; corrections are reversal +
  replacement entries, never an edit (same ledger-immutability pattern as
  every other ledger in this project, enforced the same way: column-level
  grants, not just application discipline).
- Period close prevents posting into a closed period except through an
  explicit, audited reopen path.
- Each legal entity has its own chart of accounts/fiscal periods/ledger;
  a tenant with one legal entity must still be simple to configure
  (`AGENTS.md` §1.3) — don't force multi-entity complexity onto the
  single-company case.

### Security
- Exact-decimal tests (no float rounding anywhere).
- Posting idempotency test: call the posting service twice with the same
  idempotency key, assert exactly one journal entry exists.
- Period-lock test: posting into a closed period is rejected.
- Same tenant/RLS pattern, plus legal-entity scoping within a tenant
  (a user assigned to one legal entity's books must not see another's,
  even within the same tenant — this is a new scope dimension, consider
  whether `user_assignments` needs a `scope_type = 'legal_entity'` case).

### Tests
- Double-entry balance validation, reversal correctness, period lock,
  posting idempotency (all TDD — these are exactly the kind of
  calculation code AGENTS.md §12.1 requires test-first).
- Trial balance / GL / P&L / balance sheet query correctness against
  known fixture data.

### Frontend
- Replace the `/accounting` placeholder: chart of accounts view,
  invoices/bills, payments, trial balance / P&L / balance sheet reports.
- AR/AP figures on `OwnerDashboard` (currently the static `AR_AP` demo
  object in `frontend/src/lib/demoData.ts`) become real.

---

## Phase 6 — Dashboards and reports

AGENTS.md: §10 (KPI definitions), §6.6 (dashboards), §4.9 (analytics read
models).

### Scope
- A KPI dictionary doc (`docs/product/KPI_DICTIONARY.md` per `AGENTS.md`
  §14 — create it if it doesn't exist): formula, source tables, included
  statuses, timezone basis, dimensions, provisional-vs-verified, rounding,
  for every KPI already shown anywhere in the UI plus any new ones.
- Derived/materialized read models only where needed
  (`daily_farm_metrics`, `daily_facility_metrics`, `daily_batch_metrics`,
  `daily_inventory_metrics`, `daily_financial_metrics`) — idempotent,
  re-runnable aggregation jobs.
- **This is where the dashboard's remaining hardcoded demo series finally
  become real.** `frontend/src/lib/demoData.ts` currently holds static
  arrays (`REVENUE_12_LAKH`, `EGG_RECON_6`, `FEED_COST_6_LAKH`,
  `EGG_REVENUE_6_LAKH`, `DEMO_FARMS`, `MANAGER_SCOPE`) that back
  `OwnerDashboard`/`ManagerDashboard`'s charts. Replace every one of them
  with a real backend-aggregated series once Phases 3–5 produce the
  underlying transactions; delete the demo constants you replace (don't
  leave two parallel sources of truth). `GetOwnerSummary` itself currently
  reads a single seeded `owner_dashboard_snapshot` row — point it at a
  real aggregation (or a nightly-computed row written by a job) instead.
- Supervisor's dashboard similarly moves off `demoStore`'s in-memory
  entries once Phase 3/4's real egg/mortality data exists (if not already
  done in those phases).

### Business rules
- Official/reported numbers come from approved/posted data only;
  pending/unverified data is shown separately, never blended in
  (`AGENTS.md` §10).
- Hen-day production and every other formula: implement exactly as
  specified in §10, don't approximate with opening-count shortcuts where
  the spec says not to.

### Tests
- KPI formula unit tests, including timezone boundary cases (farm
  timezone for farm-day reporting, per §10).
- Aggregation job idempotency (running it twice doesn't double-count).

### Frontend
- `/reports` placeholder becomes real operational + financial reports
  with farm/facility/batch/date filters, server-side pagination (never
  fetch-all-then-filter-in-browser, per `AGENTS.md` §6.3).

---

## Phase 7 — Hardening and delivery

AGENTS.md: §12.5 (E2E journeys A–I), §12.6 (performance budgets), §12.7
(security tests), §13 (CI/migrations/deployment/observability), §17
(final acceptance checklist).

### Scope
- Full Playwright E2E suite covering journeys A through I as listed in
  `AGENTS.md` §12.5, against the real docker-compose stack.
- Performance pass: bundle size, Lighthouse, 360px viewport, throttled
  CPU/network, reduced-motion — measure and report actual numbers, don't
  claim targets met without measurement (`AGENTS.md` §18.11).
- Security pass: dependency/container vulnerability scan, a focused
  re-read of every RLS policy and permission check added across Phases
  3–6 (the same skeptical self-review habit from every prior phase,
  applied once across the whole surface), rate-limit and session tests
  still passing, secrets-scan the repo.
- Cloud + on-premise packaging docs, backup/restore test (actually
  restore into a clean environment and verify), setup guide, release
  notes naming known limitations honestly.
- Final pass against `AGENTS.md` §17's acceptance checklist — go through
  it item by item in the phase log, checked or not, with evidence.

### Tests
- The E2E journeys themselves, run and passing, with real output
  reported (not assumed).

---

## What is NOT a phase here (explicitly deferred, per AGENTS.md §1.4)

Do not build these no matter how convenient it seems mid-phase: multi-
industry templates beyond layer poultry, AI forecasting, IoT/sensor
integration, WebRTC, advanced feed formulation/manufacturing,
country-specific tax filing/e-invoicing, multi-currency consolidation,
full offline-first mobile + background sync, microservices decomposition.
