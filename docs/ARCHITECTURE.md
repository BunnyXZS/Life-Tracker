# LifeOS — System Architecture Blueprint

> Personal operating system for one human life. Single user, offline-first, no code in this document — architecture and product design only.

## 1. Product Vision Document

LifeOS is a personal operating system for one human life — not a habit tracker, finance tracker, or productivity app. It exists to help a single user make better decisions, honor commitments, and understand their own behavior over a multi-year horizon (target: still in daily use in 10 years).

**Primary value proposition**: the system gets *harder to lie to* and *more useful* the longer it's used, because every module writes into one shared historical record (the Timeline) that the AI Coach reasons over.

**Non-goals**: multi-tenant SaaS, social/sharing features, public release, generic chatbot AI, vanity-metric dashboards.

**Success definition**: after 5 years, LifeOS understands the user's patterns (spending, discipline, energy, follow-through) better than any generic productivity app could, because it has structured, longitudinal, first-party behavioral data no third-party app has access to.

## 2. Core Principles Document

1. **Contracts over habits** — commitments are explicit, bilateral (self vs. self), with stakes — not a streak counter.
2. **Consequence over completion** — the system tracks *why* something happened, not just *whether* it happened.
3. **One source of truth** — every module emits **Events**; the Timeline is the spine, not a side feature.
4. **Offline-first, local-first** — the device is the primary store; cloud is an optional sync/backup layer, never a dependency for core function.
5. **Privacy & ownership** — user data never required to leave the device; exports must be complete and portable (no lock-in).
6. **Minimize manual input, maximize inference** — every screen should ask "can this be derived from existing data instead of asked?"
7. **Growing intelligence** — the AI Coach's value is a function of accumulated history; design schemas and events so 5-year-old data is still queryable and meaningful.
8. **Simplicity discipline** — the envisioned modules must share a small number of core primitives (Event, Contract, Ledger Entry, Entity) rather than each inventing its own model.

## 3. System Architecture

**Style**: modular monolith on-device, single Flutter application, layered architecture with a strict dependency direction. No microservices — there is one user and one device; distributed-systems complexity is pure cost here.

```
┌─────────────────────────────────────────────────────────────┐
│  Presentation Layer  (Flutter UI — out of scope this phase)  │
├─────────────────────────────────────────────────────────────┤
│  Application / Orchestration Layer                            │
│  - Module Services (Contracts, Finance, Habits, Journal...)   │
│  - Coach Orchestrator                                          │
│  - Notification Scheduler                                      │
├─────────────────────────────────────────────────────────────┤
│  Domain / Core Engine Layer                                    │
│  - Event Bus (append-only domain events)                       │
│  - Contract Engine (state machine + evaluator)                 │
│  - Reward/Penalty Engine (ledger + vault)                       │
│  - Timeline Aggregator                                          │
│  - Analytics Engine (rollups, pattern detection)                 │
├─────────────────────────────────────────────────────────────┤
│  AI Coach Layer                                                 │
│  - Context Builder (queries domain layer → structured context)  │
│  - Prompt/Reasoning Orchestrator (local rules + optional LLM)     │
│  - Insight Store (persisted AI observations, feed back as data)   │
├─────────────────────────────────────────────────────────────┤
│  Data / Persistence Layer                                       │
│  - Local embedded DB (SQLite/Drift) — single source of truth     │
│  - File store (attachments: photos, voice journal, exports)       │
│  - Optional Sync Adapter (cloud backup / multi-device, pluggable) │
├─────────────────────────────────────────────────────────────┤
│  Integration Layer (future, adapters only)                        │
│  - Health data, screen time, calendar — all normalize into Events │
└─────────────────────────────────────────────────────────────┘
```

**Key architectural decisions**:
- **Event-sourced core, CRUD-friendly edges**: domain state changes are recorded as immutable Events; current-state tables (e.g., `contract_status`) are materialized views rebuildable from events. This gives the Timeline and Analytics/AI layers a durable audit trail "for free" without forcing full event-sourcing purity on every module's CRUD screens.
- **Everything is an Event, but not everything is only an Event** — modules keep their own rich tables (a Contract has columns, not just an event stream) but *must* emit lifecycle events any other module or the AI Coach can subscribe to.
- **Local Event Bus** (in-process, e.g. stream-based) decouples modules: Finance emits `expense.created`; Contract Engine subscribes and re-evaluates any contract with a spending condition, without Finance knowing Contracts exist.
- **Cloud is an adapter, not a foundation**: sync uses a pluggable interface (`SyncAdapter`) implemented later (e.g., Supabase, self-hosted, or file-based E2E-encrypted backup). Core app never imports a network client directly.

## 4. Module Architecture

Each module is a bounded context with: its own tables, a Service API (used by other modules/UI), and Events it emits/consumes. Modules never reach into another module's tables directly — only through Service APIs or Events.

| Module | Owns | Emits (examples) | Consumes |
|---|---|---|---|
| Contracts | contract definitions, terms, status | `contract.created/activated/fulfilled/broken/recovered` | habit completions, finance events, goal progress |
| Habits | recurring commitment definitions & check-ins | `habit.completed/missed` | — |
| Rewards | reward definitions & unlock events | `reward.unlocked/claimed` | contract fulfillment events |
| Penalties | penalty definitions & trigger events | `penalty.triggered` | contract breach events |
| Discipline Vault | locked/unlocked virtual balances | `vault.locked/unlocked/released` | penalty/reward events |
| Finance | accounts, transactions, budgets | `expense.created`, `income.created` | — |
| Goals | long-term goal trees & milestones | `goal.progress_updated/achieved` | finance, habits, projects |
| Projects | multi-step initiatives, tasks | `project.task_completed` | — |
| Journal | free-text/voice reflective entries | `journal.entry_created` | prompts from Coach |
| Learning | courses/reading/skill tracking | `learning.session_logged` | — |
| AI Coach | insights, conversations, nudges | `coach.insight_generated/challenge_issued` | ALL events (read-only) |
| Timeline | aggregated read-model of all events | (read-only aggregator) | ALL events |
| Analytics | rollups, trend/pattern detection | `analytics.pattern_detected` | ALL events |
| Notifications | scheduled/triggered reminders & nudges | — | contract, habit, coach events |
| Health/Screen Time/Calendar (future) | external data ingestion | `health.metric_ingested` etc. | device APIs |

Cross-cutting module: **Ledger** (shared by Finance, Rewards, Penalties, Vault) — a single double-entry-ish transaction log so "money" always reconciles regardless of which module moved it (see §9).

## 5. Domain Model

Core entities (conceptual, not final DB schema — see §6):

- **Event** — `id, type, occurredAt, sourceModule, entityRef, payload(json), tags[]`. The atomic unit of the Timeline.
- **Contract** — `id, title, type(habit-bound|outcome-bound|abstinence), terms(frequency/target), rewardId?, penaltyId?, recoveryPolicy?, status(draft|active|fulfilled|broken|recovering|archived), startDate, endDate`.
- **ContractCheckpoint** — evaluation record: `contractId, periodStart, periodEnd, expected, actual, outcome(met|missed|partial)`.
- **Habit** — `id, title, cadence, linkedContractId?`.
- **HabitLog** — `habitId, timestamp, status(completed|skipped|missed), note?`.
- **Reward** — `id, description, value(monetary|experiential), unlockCondition(contractId)`.
- **Penalty** — `id, description, amount?, unit(currency|privilege), triggerCondition(contractId)`.
- **VaultAccount** — `id, name, balance, lockedBalance`.
- **LedgerEntry** — `id, vaultAccountId, amount, direction(lock|release|forfeit), reason, relatedContractId, timestamp`.
- **RecoveryAction** — `id, contractId, description, requiredCount, completedCount, deadline`.
- **Goal** — `id, title, horizon(short|mid|long), parentGoalId?, targetMetric, targetValue, currentValue`.
- **Project / Task** — standard tree; tasks can link to Goals/Contracts.
- **JournalEntry** — `id, timestamp, text/audioRef, mood?, linkedEventIds[]`.
- **Insight** (AI Coach output) — `id, generatedAt, kind(observation|warning|challenge|plan), text, evidenceEventIds[], acknowledged`.
- **TimelineEntry** — materialized read-model row: `id, timestamp, category, title, summary, sourceEventId, icon/severity`.

Relationships: Contract is the hub — it optionally links to a Habit (behavioral cadence), a Reward, a Penalty, and generates ContractCheckpoints and, on breach, RecoveryActions and LedgerEntries. Every entity mutation emits an Event; the Event is what Timeline/Analytics/Coach actually read.

## 6. Database Design Proposal

Embedded relational DB (SQLite via Drift recommended for Flutter — type-safe, migration-friendly, reactive streams for UI). Proposed core tables (illustrative DDL-level, not final migrations):

```
events(id PK, type, occurred_at, source_module, entity_type, entity_id, payload_json, created_at)
  index: (type, occurred_at), (entity_type, entity_id)

contracts(id PK, title, type, status, frequency_json, target_json,
          reward_id FK, penalty_id FK, recovery_policy_json,
          start_date, end_date, created_at, updated_at)

contract_checkpoints(id PK, contract_id FK, period_start, period_end,
                      expected, actual, outcome, evaluated_at)

habits(id PK, title, cadence_json, contract_id FK NULL)
habit_logs(id PK, habit_id FK, timestamp, status, note)

rewards(id PK, description, value_type, value_amount)
penalties(id PK, description, unit, amount)

vault_accounts(id PK, name, balance, locked_balance)
ledger_entries(id PK, vault_account_id FK, amount, direction, reason,
                related_contract_id FK NULL, timestamp)

recovery_actions(id PK, contract_id FK, description, required_count,
                  completed_count, deadline, status)

goals(id PK, title, horizon, parent_goal_id FK NULL, target_metric,
      target_value, current_value, status)

projects(id PK, title, status)
tasks(id PK, project_id FK, title, status, goal_id FK NULL, completed_at)

journal_entries(id PK, timestamp, text, audio_ref, mood, linked_event_ids_json)

insights(id PK, generated_at, kind, text, evidence_event_ids_json, acknowledged)

timeline_entries(id PK, timestamp, category, title, summary,
                  source_event_id FK, severity)
  index: (timestamp)
```

**Design notes**:
- `events` is append-only, never updated/deleted — it is the audit log and AI Coach's raw material.
- `timeline_entries` is a materialized/denormalized projection of `events`, rebuildable at any time (cache, not truth) — keeps Timeline UI queries cheap without joining across every module table.
- All monetary values stored as integer minor units (paisa) to avoid float drift.
- `payload_json` columns let modules evolve their event shapes without schema migrations for every new event type — validated at the application layer via typed event classes.
- Soft-delete only where the user needs to "undo" (drafts); Contracts/Ledger entries are never hard-deleted, only status-transitioned, to preserve historical integrity.

## 7. Event System Design

- **Event = fact, not command.** Past tense naming: `contract.broken`, not `break_contract`.
- **Append-only `events` table is the durable log**; an in-process **Event Bus** (pub/sub) dispatches newly written events to subscribers within the same app session. On cold start, a **replay/catch-up pass** reprocesses unconsumed events (tracked via a per-subscriber `last_processed_event_id` watermark) so no subscriber (e.g., Analytics) misses events created while the app was closed or a module was mid-migration.
- **Event envelope**: `{id, type, occurredAt, sourceModule, entityType, entityId, payload, schemaVersion}`. `schemaVersion` allows payload shape evolution; consumers handle multiple versions or a migration step upcasts old payloads at read time.
- **Idempotency**: consumers (e.g., Contract Engine re-evaluating on `expense.created`) must be safe to re-run against the same event (store `lastEvaluatedEventId` per contract).
- **Categories of events**: *Lifecycle* (created/updated/completed/archived), *Behavioral* (habit.completed, journal.entry_created), *Financial* (expense/income/vault movements), *System-derived* (analytics.pattern_detected, coach.insight_generated) — the last category is important: the AI Coach's own outputs become Events too, so "the AI told me X on date Y" is itself part of the permanent record and can be checked against later behavior.

## 8. Contract Engine Design

The Contract Engine is the state machine at the product's core.

**Contract lifecycle**:
```
draft → active → [evaluating each period] → fulfilled
                                          → missed_period → (retry next period | breach)
                                          → breach → recovering → recovered → active
                                                              → forfeited → archived
```

**Evaluation loop** (triggered by relevant incoming events + a scheduled daily/period-end tick):
1. For each `active` contract, determine if its evaluation period has closed (daily/weekly/monthly per `frequency_json`).
2. Pull relevant events for that period (e.g., `habit_logs` for a "run 3x/week" contract, or `expense` events for a "no junk food" contract).
3. Compare actual vs. expected → write a `ContractCheckpoint` with outcome.
4. On `met`: emit `contract.checkpoint_met`; if contract's full term is complete → `contract.fulfilled` → triggers Reward Engine.
5. On `missed`: emit `contract.checkpoint_missed`; apply contract's breach policy — immediate breach vs. "grace" (N missed periods allowed before breach), per contract config.
6. On breach: emit `contract.broken` → triggers Penalty Engine; contract enters `recovering` if a `recovery_policy` exists, else goes straight to `forfeited`.
7. RecoveryActions tracked independently; completing them emits `recovery.completed` → contract returns to `active` and any locked vault funds may be released per policy.

**Design principle**: the Contract Engine never itself locks money or unlocks rewards — it only emits lifecycle events. The Reward/Penalty Engine (§9) is the sole owner of the ledger and reacts to those events. This keeps the state machine testable in isolation.

**Extensibility**: contract `type` and `terms` are pluggable "evaluators" (strategy pattern) — e.g., `FrequencyEvaluator` (X times per period), `AbstinenceEvaluator` (zero occurrences of Y for N days), `ThresholdEvaluator` (metric stays under/over a value) — new contract shapes are new evaluator implementations, not new engine code.

## 9. Reward/Penalty Engine Design

Built on a single **Ledger** shared by Rewards, Penalties, and the Discipline Vault, so money/privilege state never diverges across modules.

- **VaultAccount** holds `balance` (available) and `lockedBalance` (committed to open contracts).
- On `contract.activated` with a penalty: engine may pre-authorize (soft-lock) the penalty amount, or lock only on breach — configurable per contract (some users want money "at risk" visibly from day one; others only on failure). Default: lock on breach.
- On `contract.broken`: engine writes a `ledger_entries` row (`direction=lock`, `reason=penalty`), moves funds `balance → lockedBalance` in `vault_accounts`, emits `penalty.triggered` and `vault.locked`.
- On `recovery.completed`: engine writes `direction=release`, moves funds back, emits `vault.unlocked`.
- On `recovery` deadline passed without completion: `direction=forfeit` — funds leave `lockedBalance` permanently (e.g., logically "donated"/removed from the user's spendable vault — the product-level meaning of "forfeited" is a decision for product design, not architecture, but the engine must support a terminal irreversible state).
- On `contract.fulfilled` with a reward: engine emits `reward.unlocked`; user-facing "claim" action emits `reward.claimed` (separating unlock from claim lets Analytics measure "unlocked but never claimed" patterns — itself a behavioral signal for the AI Coach).
- **Multiple accountability mechanisms to support** beyond money: privilege-locks (e.g., "no streaming until vault clears"), streak-multipliers (rewards scale with consecutive fulfillment), social-stakes (future: a witness/accountability contact notified on breach — still local-first, e.g., pre-drafted message the user must manually send, not an automatic network call), tiered penalties (escalating amount on repeated breach of the same contract).
- **Auditability requirement**: every balance in `vault_accounts` must be fully reconstructable by summing `ledger_entries` — balance columns are a cache, ledger is truth (same append-only philosophy as §7).

## 10. AI Coach Architecture

The Coach is a **read-mostly consumer** of the entire event/domain model plus a small **Insight Store** of its own outputs — it does not own primary user data.

**Pipeline**:
```
Context Builder → Reasoning Layer → Insight Store → Delivery
```
1. **Context Builder**: queries Timeline/Analytics for a structured, token-efficient summary relevant to a task (e.g., "weekly review": last 7 days of events + open contracts + recent ledger activity + prior unacknowledged insights). This is deterministic code, not AI — it decides *what facts* the reasoning layer sees.
2. **Reasoning Layer**: two tiers:
   - **Local rule/heuristic tier** (always available, fully offline): pattern rules like "N of last M scheduled habit occurrences missed", "spending category up X% after low-sleep-tagged days" (once health data exists), "goal behind linear pace by X%". Runs entirely on-device, no network, no LLM required — this tier must work even if the user never enables cloud AI.
   - **Optional LLM tier** (cloud, opt-in): sends the *already-summarized, structured context* (not raw personal data dump) to an LLM for narrative synthesis, open-ended reflection prompts, or conversational coaching. User must explicitly enable; must be able to see exactly what leaves the device.
3. **Insight Store**: every Coach output (observation, warning, challenge, plan) is persisted as an `Insight`, linked to its evidence `event_ids`, and itself becomes a Timeline/Event entry — so the Coach's own track record is auditable ("did following that advice actually help?" is answerable later).
4. **Delivery**: Notifications module or in-app "Coach" surface; not modeled further here (UI concern).

**Coach behavior contract** (product rule, enforced architecturally by only exposing evidence-linked query APIs to the reasoning layer): every insight must cite the underlying events/data it's based on — no ungrounded generic advice. The Context Builder API should make it structurally awkward to generate an insight *without* evidence (e.g., `Insight.create()` requires a non-empty `evidenceEventIds`).

**Data minimization for cloud tier**: Context Builder output should be the actual payload sent, and it should default to aggregates/summaries (e.g., "missed gym 4/6 Fridays") rather than raw journal text, unless the specific feature (e.g., "reflect on my journal") requires it and the user has opted in per-feature.

## 11. Timeline Architecture

The Timeline is a **read-model**, not a separate source of truth — it projects `events` into `timeline_entries` for fast, unified, filterable browsing across all modules.

- **Projection**: a `TimelineProjector` subscribes to the Event Bus (same mechanism as any module) and upserts a `timeline_entries` row per relevant event, with a human-readable `title`/`summary` generated from the event's `type` + `payload` via per-event-type formatters.
- **Rebuildable**: because it's derived, the entire `timeline_entries` table can be dropped and regenerated by replaying `events` — useful after formatter changes or schema migrations, and a strong integrity guarantee (if Timeline and truth ever disagree, Timeline is wrong and gets rebuilt, never the reverse).
- **Query patterns to optimize for**: date-range browse, filter-by-category (Finance/Habits/Journal/...), filter-by-severity (penalties/breaches surfaced prominently), full-text search over `title`/`summary`, and "on this day" historical recall (year-over-year).
- **Not a chat log, not a feed** — it's a chronological ledger of *what happened*, positioned as the human-readable counterpart to the machine-readable `events` table.

## 12. Analytics Architecture

Analytics sits alongside the Coach as another consumer of `events`, but focuses on **structured rollups and trend detection**, feeding both the UI (charts/stats) and the Coach's Context Builder.

- **Rollup tables** (materialized, recomputed on schedule or on-demand): `daily_summary`, `weekly_summary`, `monthly_summary` per relevant metric (contract adherence rate, spend by category, habit completion rate, journal frequency/mood trend).
- **Pattern detection jobs** (local, deterministic first): correlation-style checks over existing rollups (e.g., "spend spikes correlate with missed-workout days") — start with simple co-occurrence/threshold rules; leave room for a later statistical/ML layer without changing the event schema, since it's the raw material for any such layer.
- **Trigger model**: analytics jobs run on a schedule (e.g., nightly) plus on-demand when the user opens an Analytics/Coach screen and data is stale — never blocks the UI thread; runs as a background isolate.
- Emits `analytics.pattern_detected` events when a new pattern crosses a confidence/significance threshold, which the Coach can surface proactively rather than only on-demand.

## 13. Offline Strategy

- **Local DB is the only required store.** All reads/writes for every module go through the local Drift/SQLite database; the app must be fully functional (create contracts, log habits, journal, review timeline, get local-tier Coach insights) in airplane mode, forever, even if cloud sync is never configured.
- **Sync is an optional adapter**, not a dependency:
  - `SyncAdapter` interface: `push(unsyncedRecords)`, `pull(since)`, `resolveConflict(local, remote)`.
  - Sync operates on the same append-only `events` table primarily (events are naturally sync-friendly — immutable, timestamped, mergeable by union) plus a conflict policy for mutable current-state tables (e.g., `contracts.status`) — last-write-wins by default, since single-user multi-device (phone + tablet) is the target scenario, not concurrent multi-writer collaboration.
  - No feature may require the sync adapter to be configured in order to function locally.
- **LLM/cloud AI tier is likewise optional** and fully separable from sync — a user could enable cloud backup without cloud AI, or vice versa.
- **Backup/export**: full local export (DB dump + attachments) must always be available regardless of sync configuration, satisfying the "data ownership" principle independent of any cloud feature.
- **Background jobs** (contract evaluation tick, analytics rollups) run locally on-device on a schedule (e.g., Flutter's background execution / WorkManager equivalent) — no server-side cron dependency.

## 14. Development Roadmap

Phased to prove the core loop early and defer riskiest/most complex pieces (AI, integrations) until the foundation is stable.

- **Phase 0 — Foundation**: local DB schema (Events, Contracts, Ledger core tables), Event Bus, basic Timeline projection. No UI polish — prove the plumbing.
- **Phase 1 — Core Loop MVP**: Contracts + Habits + Reward/Penalty/Vault engine + Timeline view. This alone should be usable daily (the "run 5km 3x/week, NPR 500 reward / NPR 1000 penalty" example end-to-end).
- **Phase 2 — Finance + Goals + Journal**: broaden event sources so Contracts can reference spending/abstinence conditions; Goals give longer-horizon structure; Journal adds qualitative data.
- **Phase 3 — Analytics**: rollups, trend/pattern detection, dashboards — now there's enough historical data (from Phases 1–2 usage) to make this meaningful rather than empty charts.
- **Phase 4 — AI Coach (local tier)**: rule-based insights only, fully offline, grounded in evidence events — validate the "coach, not chatbot" behavior contract before any cloud dependency.
- **Phase 5 — AI Coach (cloud tier, opt-in)** + **Sync adapter**: add optional LLM narrative layer and optional multi-device/cloud backup, both strictly additive per §13.
- **Phase 6 — Integrations**: Health data, screen time, calendar — each as a normalize-to-Events adapter; no core engine changes required if §7's event model was followed.
- **Phase 7+ — Depth & refinement**: Projects module, richer recovery/accountability mechanisms, "on this day" recall, year-in-review generation, advanced pattern detection.

Each phase should ship something the user actually uses daily — this is a personal tool for continuous use, not a big-bang release.

## 15. Risks and Challenges

- **Scope creep from many modules**: mitigated by shared primitives (Event, Contract, Ledger) so new modules are mostly "new event types + a thin service," not new architecture each time. Risk resurfaces if a future module doesn't fit the primitives cleanly (watch for this at each new-module decision point).
- **Motivation/abandonment risk (product, not technical)**: a single-user tool with no external accountability can be uninstalled with zero friction; architecture can't fully solve this, but making Phase 1's core loop genuinely rewarding early is the best mitigation.
- **Contract Engine complexity creep**: frequency/threshold/abstinence evaluators can multiply into a combinatorial mess if not kept behind a strict evaluator-strategy interface (§8) — enforce that boundary early.
- **Event schema evolution over 10 years**: `schemaVersion` + upcasting strategy (§7) must be designed and tested before Phase 2, not retrofitted after years of data accumulate.
- **Data integrity of money-like state**: bugs in the Ledger are high-trust-cost (user stops believing the vault balance) — mandate the "balance is a cache, ledger is truth, always reconstructable" invariant (§9) and add a reconciliation check job from day one.
- **AI Coach credibility**: a single ungrounded/generic insight breaks the "not a motivational quote generator" promise permanently in the user's mind — the evidence-required architecture (§10) is a hard requirement, not a nice-to-have.
- **Local-only performance at scale**: 10 years of daily events is large but not big-data (low tens of thousands to a few hundred thousand rows) — SQLite handles this fine with proper indices; the real risk is unbounded `payload_json` growth (e.g., embedding full journal audio) — keep large blobs in the file store, not inline in `events`.
- **Sync/offline conflict edge cases**: even "single user, multiple devices" has real conflict scenarios (logging the same habit on phone and tablet while offline) — needs explicit dedup/merge rules per table before Phase 5, not left implicit.
- **Privacy of cloud AI tier**: any payload sent off-device is a permanent policy commitment — data-minimization in the Context Builder (§10) must be reviewed specifically before Phase 5 ships, since it's the one place the offline-first/privacy-first principle is structurally at risk.
