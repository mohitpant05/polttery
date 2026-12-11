# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository state

This repository currently contains no source code — only `AGENTS.md`, which is
the full specification and operating contract for the project. There are no
commands to build, lint, or test yet because nothing has been scaffolded. Once
code exists, update this file with the actual commands (e.g. `go test ./...`,
`npm run lint`, `npm run test`, migration commands, etc.) instead of guessing
at them.

**`AGENTS.md` is the authoritative source of truth.** Read it in full before
planning or implementing anything — this file only summarizes it so you can
orient quickly; it does not replace it.

## What this project is

A multi-tenant **Farm Operations Platform**. The first vertical is a
demo-ready **Layer Poultry Farm Management SaaS** (`AGENTS.md` §1). The
architecture should stay extensible to other shed/facility-based businesses
later, but do not build a generic multi-industry framework prematurely — ship
a small, complete, tested vertical slice (UI → API → authorization →
persistence → audit → analytics) rather than many unfinished modules.

Four MVP roles: Owner/Tenant Admin, SuperManager/Manager, Shed Supervisor,
Worker/Shed Operator — each scoped to their farm/facility assignment
(`AGENTS.md` §1.2). Permissions are action-based and granular, not
hard-coded to role names (§3.3).

## Intended architecture (not yet built)

- **Modular monolith**, one Go backend, clear domain modules under
  `internal/modules/*` (identity, tenants, legalentities, farms, facilities,
  batches, production, inventory, health, procurement, sales, accounting,
  analytics, notifications) sharing `internal/platform/*` (auth, tenancy,
  authorization, database, audit, events, storage, config, observability).
  Full proposed layout in `AGENTS.md` §2.3. Do not split into network
  microservices without a measured reason.
- **Stack** (use existing repo choices once code exists; these are the
  defaults otherwise): React + TypeScript + Vite frontend, Tailwind, one
  accessible component library; Go backend; Protobuf + **Connect RPC**
  (not plain gRPC + a grpc-web proxy — Connect RPC serves native gRPC,
  gRPC-Web, and its own protocol from the same Go handlers with no Envoy
  needed) (`farm.v1` style versioned packages); PostgreSQL with Row-Level
  Security; **MinIO is the concrete S3-compatible object store for dev,
  on-premise, and production** (swapping to AWS S3 later should only mean
  rewriting the storage adapter, §2.5 below); Redis only where needed;
  Docker/Compose for local and on-premise deployment. Full list in
  `AGENTS.md` §2.2 — do not add a dependency without justifying it.
- **Third-party integration boundary (`AGENTS.md` §2.5):** never call a
  vendor SDK (object storage, email/SMS, payment, future AI APIs, etc.)
  directly from domain/application code. Each capability gets exactly one
  adapter under `internal/platform/<capability>` exposing an interface
  shaped around this product's needs; the vendor SDK import lives only in
  that adapter. Swapping a provider means rewriting one adapter, not every
  call site.
- **Tenant data purge (`AGENTS.md` §3.4):** on-demand (no scheduler for
  MVP) deletion of a tenant's data, in full or scoped down to a single day,
  across Postgres and MinIO/S3. Object keys are laid out as
  `tenants/{tenant_id}/{yyyy}/{mm}/{dd}/{category}/{object_id}` specifically
  so deletion is a prefix operation at the tenant, year/month, or day
  level. Each domain module registers a `Purger` with a central
  `internal/platform/retention` registry rather than a cross-cutting job
  reaching into other modules' tables. This is a privileged path (its own
  `tenant.purge`-style permission, dry-run/preview before executing,
  verified backup first, durable audit record outside the deleted scope)
  that intentionally overrides the immutable-ledger rule — only through
  this one audited path, never through ordinary APIs.
- **Data flow**: client → typed protobuf-generated API client → auth resolves
  identity/tenant membership → server derives tenant context (never trust a
  client-supplied `tenant_id`) → authorization check (action + tenant +
  resource + scope + assignment) → domain service validates business rules →
  repository persists in a transaction → audit record + outbox event in the
  same transaction → background workers process outbox idempotently (§2.4).

## Non-negotiables to carry into every change

These are the rules most likely to be silently violated; see `AGENTS.md` §18
for the full list and the relevant section for detail.

- **Tenant isolation is mandatory everywhere.** Every tenant-owned table gets
  `tenant_id`; RLS is defense-in-depth, application queries must still scope
  explicitly; never use an unscoped repository method for customer data
  (§3.2).
- **Immutable ledgers.** Stock movements and posted accounting entries are
  never mutated — corrections are compensating movements or reversal entries
  (§5.1, §4.7).
- **Money/quantities use `NUMERIC`/decimal, never float** (§4, §7).
- **Double-entry accounting is real**, scoped per legal entity, with balanced
  journals, period locks, and idempotent posting from operational modules —
  not a summed fake ledger (§4.7, §5.5).
- **Bird and egg counts are derived, not editable.** Canonical reconciliation
  formulas account for placement, transfers, mortality, sales/depletion, and
  approved corrections (§5.3, §5.4).
- **No generic multi-industry/EAV schema, workflow-builder, or microservice
  split "just in case."** Defer anything in the "Explicitly defer" list in
  §1.4 even if the architecture could support it.
- **UI must compose a shared design-system of primitives** (tokens → basic
  controls → feedback → containers → data components → forms → navigation →
  domain components) — no one-off buttons/cards/tables/modals inside feature
  pages (§6.1–§6.2). Low-end device/network performance is a product
  requirement: no decorative animation, bounded data fetching, small bundles,
  server-side pagination/filtering (§6.3).
- **Demo data is fictional, deterministic, isolated, and clearly labeled**,
  separate from the clean-tenant onboarding path (§11).
- Before implementing anything substantial, state: repo assessment, scope,
  design, security considerations, failure behavior, tests, migration plan,
  and acceptance criteria (§16). For small low-risk changes, skip the
  ceremony.
- Never claim tests, security, accessibility, performance, or deployment
  checks passed without actually having run them (§18.11).
- **Test-driven development is preferred** (`AGENTS.md` §12): for domain
  logic, bug fixes, and reconciliation/calculation code, write the failing
  test first, then the code that makes it pass.
- **Logging and global error handling (`AGENTS.md` §2.6):** logging follows
  the same wrapper discipline as §2.5 — one internal
  `internal/platform/observability/logging` package wraps the chosen Go
  logging library; nothing else imports it directly or calls
  `fmt.Println`/`log.Println` for application logging. Level
  (`debug`/`info`/`warn`/`error`) comes from `LOG_LEVEL` in `.env`; a
  separate `LOG_DEBUG_SCOPES` env var lets verbosity be raised for one
  Connect-RPC service/module without turning on debug logs everywhere —
  `warn`/`error` always emit regardless of scope. Every Connect-RPC/gRPC
  handler and background job runs under a recovery interceptor that logs a
  panic (with stack trace + correlation ID) and returns a structured error
  instead of crashing the process; this is a safety net, not a replacement
  for normal error handling, and every recovered panic is a bug to track
  down, not routine behavior. (Note: this repo's stack is Go, not Node —
  the user's global "use `logging.log`, never `console.error`" rule maps
  here to "always call the wrapper's `Logger` interface, never the vendor
  logging library directly," same spirit, different API shape.)

## Working with kiro-cli

For this project, prefer delegating to `kiro-cli` over doing the work
directly — code generation, code review, and plan clarification should go
through Kiro; Claude Code's job is to orchestrate, sequence, verify, and
integrate, not to hand-author everything itself.

- **Code generation:** for scaffolding and multi-file feature
  implementation, draft the plan, then have Kiro generate the
  implementation (`kiro:chat` or equivalent) against that plan.
- **Code review:** before treating a change as done, run it through
  `kiro:review` in addition to (not instead of) the project's own test
  suite — do not skip actually running tests/build/lint just because Kiro
  reviewed the diff.
- **Plan clarification:** for ambiguous requirements, use Kiro to help
  work through the ambiguity before committing to an implementation plan.
- Claude Code still owns: deciding what to delegate vs. do directly for
  trivial one-line changes, verifying Kiro's output actually satisfies the
  requirement and this file's/`AGENTS.md`'s rules, running the actual
  test/build/lint commands, and reporting real results back to the user.
- If `kiro:review` or `kiro:chat` fails with "kiro-cli is not installed",
  prepend `export PATH="$HOME/.local/bin:$PATH"` to the command and retry
  once before falling back to doing the work manually.
