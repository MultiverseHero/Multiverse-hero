# Player Atlas — Implementation Handoff (Architecture 49–63)

**Status: DESIGN / TEST PLAN — NOT IMPLEMENTED OR TESTED.**  
**Date:** 2026-12-24 · **Engine target:** Godot 4.8.

This consolidates the recent Atlas architecture discussion into an actionable review contract, without representing proposals as approved gameplay.

## Scope and invariants

- Global Player Atlas; weapon personalities, autonomous FSM, tags, target selection and per-weapon Mastery stay separate.
- No new damage bucket, resource/currency, or unconditional DoT-to-hit trigger.
- Preview/Confirm/Refund UI must support portrait mobile; UI does not pause the persistent world by default.
- All values, region counts and Keystone mechanics below are **provisional until validated**.

## Planning inventory

- Architecture 49–50: connected spatial graph, six-region proposal, approx. 350 Nodes (240 small, 55 connector, 40 notable, 15 Keystone); approx. 100 Atlas points **not ratified**.
- Architecture 51–54: Offense/Critical/Speed/Defense/Sustain/Ailment examples, cap overrides, trigger policies and anti-recursion constraints. Keystone formulas and balance **not final**.
- Architecture 55–56: Resources for node/effect/graph, Controller, PathFinder, EffectResolver, Save, UI renderer. Proposed **25-node slice** (Soul Vessel + 15 Offense + 9 Critical), with disabled/unfinalized Keystone effects.
- Architecture 57–60: revisioned previews, deterministic lowest incremental-cost path, atomic prepare/validate/build/commit, connected allocation and refund, separate save status, graph validator.
- Architecture 61–63: idempotent Modifier snapshots, additive buckets, attack-cycle / hit / tick event distinctions, deduplication, independent durations, deterministic fixtures, regression and mobile performance checks.

## Required runtime modules (after source audit)

1. `AtlasNodeData`, `AtlasEdgeData`, `AtlasGraphData` — stable IDs, explicit edges, effect declarations.
2. `AtlasGraphValidator` — duplicate IDs, dangling/self/duplicate edges, connectivity, valid costs, Keystone route warnings.
3. `AtlasPathFinder` — allocated nodes cost zero, new nodes cost points; deterministic ties, validate manual paths; calculate union cost for multiple targets.
4. `AtlasController` — preview, confirm, refund, revision checks, available points, atomic state replacement.
5. `AtlasEffectResolver` — immutable prepared snapshot, unique modifier source IDs, effect indexing by event type, idempotent rebuild.
6. `CombatEventBridge` — explicit event ID, attack-cycle ID, weapon instance ID, target, tags, secondary-event flags; scoped deduplication and bounded retention.
7. `AtlasSaveAdapter` — versioned stable IDs, migrations, validation and preview/confirm import; no silent merge.
8. `AtlasRenderer` — batched graph rendering and mobile pan/pinch/zoom; no 350 individual UI controls unless profiled.

## Combat invariants to assert

- Melee/Ranged modifiers are selected by **attack tags**, never by automatically switching weapon mode.
- Damage test example: `Base * (1 + ApplicableMeleeOrRangedBonus) * (1 + AllDamageBonus)` is an **illustrative integration fixture**, not an authorization to replace the current combat formula.
- Crit chance respects effective cap; cap override changes allowance, not raw stat value.
- Fan's 12 eligible hits may generate distinct hit events, but one ONCE_PER_CYCLE proc per attack cycle; no return/anchor/storm tick inflation.
- DoT ticks do not crit, leech or trigger direct-hit effects by default. Independent effects remain active until their own expiry.
- Refund/reload cannot duplicate modifiers, effects, XP, materials or save data.
- Time-based effects use a controlled simulation clock for deterministic tests.

## Minimum regression suite

`T01` 12 Fan hits / one cycle proc; `T02` per-target cycle trigger; `T03` duplicate event IDs; `T04-T05` Melee/Ranged tag isolation; `T06` Crit cap; `T07` AS override expiry; `T08` persistent DoT; `T09` no DoT Leech; `T10` Refund removes modifiers; `T11` Save/Load idempotence; `T12` two independent Storm instances.

Also validate graph reachability, duplicate IDs, preview cost and stale revision rejection, disconnected refund rejection, atomic failure rollback, invalid save migration, no warnings in typed GDScript, and performance on target phone.

## Known discrepancies / implementation blockers

- The 25-node fixture and graph diagrams require a machine-readable canonical edge list and a path validator; do not transcribe diagram edges as authoritative without testing.
- Previous examples had illustrative paths and inconsistent descriptions of Critical routes; exact shortest-path costs must be recomputed from the canonical edge list.
- Keystone effects, their numerical values and any incompatibilities require explicit approval.
- Dec 23 handoff has some different region taxonomy and mutually exclusive Keystone direction from later architecture. **Keep both proposals visible; do not overwrite one with the other.**
- The GitHub repository does not contain editable source for the later exported versions identified in the audit.

## Implementation gate

**Do not code Atlas into V112 or exported V168/V169+ packs.** First recover the authoritative editable current source and inspect its Stats, Combat, AI, Mastery, save and current Atlas interfaces. Then create a protected feature branch, implement the 25-node fixture and headless tests, and integrate only after green tests and user-approved unresolved mechanics.

**Astra handoff:** Astra may execute implementation in an accessible development environment, but must report actual files changed, build ID, tests run/results and rollback path. Neither Astra nor ChatGPT should claim a feature is implemented based only on this handoff.
