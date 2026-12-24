# Current Decisions & Open Questions — 2026-12-24

Only decisions from the **last 30 days** are considered active. This register deliberately distinguishes **CONFIRMED**, **PROPOSED**, and **OPEN**. Assistant-written architecture does not itself constitute user approval of each mechanic.

## Confirmed project constraints

- Persistent mobile-first portrait ARPG; autonomous weapons with independent AI and tags; player movement-centric UX.
- Deterministic progression, no Gold economy, separate Player XP and Weapon XP.
- Global Player Atlas distinct from weapon-specific Mastery.
- Godot **4.8** is the stated engine target; verify current editable project before claiming runtime compatibility.
- Preserve existing combat/weapon/save behavior until source audit. Ailment/skill duration continues to expiry even if the player moves away.
- No Mana, Spirit, reservation, Herald skill, or generic global Cooldown Reduction / Duration stat added without an explicit new decision.
- Atlas planning is separate from permission to modify the game.

## Proposed — not yet locked

- One connected Atlas graph with a central Soul Vessel/Core, cross-region routes, Small Passives, Notables and Keystones.
- Approx. 350 nodes, 100-point Atlas budget, six regions and a 25-node test slice are **planning figures**, not confirmed production limits.
- Atlas graph validation, Dijkstra path preview, atomic allocation, connectivity-preserving refunds, revisioned previews, snapshot effect resolution, event deduplication and deterministic combat fixtures.
- Architecture 49–63 contains illustrative node values and Keystone names. These are not a final balancing table.
- Proposed ailments/reactions in Dec 23 handoff (e.g., Burn spread, Frost Shatter) require numeric and compatibility decisions.

## Open / must verify against source

- Current editable source location for V168 and later exported builds.
- Actual damage pipeline, Final Damage, Armor Penetration semantics, ailment scaling and mitigation.
- Attack Speed cap final value and exact cap-override behavior; older test value 350 is not automatically a new final decision.
- Atlas point earning/budget, exact node map, Keystone incompatibility, numerical effect values and refund cost.
- DoT/Bleed/Poison/Burn/Freeze/Shock stacking, boss rules and reaction eligibility.
- Which weapon-specific effects are already implemented and how attack-cycle IDs are generated.
- Save migration, device consistency and exact current UI architecture.
- Whether a source project is stored in another branch, another repository, or outside GitHub.

## Reconciliation rule

When two recent design documents disagree, record both proposals and request a concrete decision; **do not pick one silently**. Confirmed user decisions take precedence over assistant proposals. Never use older-than-30-day conversation history to settle a present ambiguity.
