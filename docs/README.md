# Multiverse Hero — Documentation Index

**Audit date:** 2026-12-24  
**Scope:** project decisions and conversations from 2026-11-24 onward only. Older material may be inspected as *repository history*, not treated as current design authority.

## Read in this order

1. [Repository audit](REPOSITORY_AUDIT_2026-12-24.md) — verified file inventory, gaps, and evidence limits.
2. [Current decision register](CURRENT_DECISIONS.md) — CONFIRMED / PROPOSED / OPEN; no proposal is silently promoted.
3. [Atlas implementation handoff](ATLAS_IMPLEMENTATION_HANDOFF.md) — Architecture 49–63 planning summary, contracts, testing and integration gates.
4. [Original Dec 23 design handoff](reference/2026-12-23-atlas-ailments-handoff.md) — preserved source document; proposals are **not** implementation authorization.

## Source-of-truth policy

- Recent explicitly confirmed user decisions outrank assistant suggestions, prototypes, and old READMEs.
- GitHub source files and release metadata describe *observed repository state*, not necessarily approved product behavior.
- Distinguish **DESIGNED**, **IMPLEMENTED**, **TESTED**, and **RELEASED**. Never infer one from another.
- Do not modify gameplay, save data, weapon AI, or engine configuration on the basis of these documents alone.
- Preserve stable IDs, deterministic progression, portrait UX, no Gold, dual XP, autonomous Weapon AI.
- Keep the engine target **Godot 4.8** until a newer explicit decision.
- Each future code change should link the applicable decision, tests, build identifier, and rollback strategy.
