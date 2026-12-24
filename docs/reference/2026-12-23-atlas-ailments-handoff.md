> Archived source from 2026-12-23 conversation attachment. Planning document only; not implementation authorization. See ../CURRENT_DECISIONS.md for reconciliation.

# Multiverse Hero — Atlas, Ailments & Reactions
## Design handoff for Astra | 2026-12-23 | Planning document, NOT an implementation order

### Status legend
- **CONFIRMED**: Explicitly accepted direction/constraint in design discussion.
- **PROPOSED**: Recommended architecture; requires review before coding.
- **OPEN**: Needs a design decision or validation against current game code.

## 1. Core game identity — CONFIRMED
Persistent portrait-mobile looter ARPG; one-handed movement, autonomous weapon AI (FSM, tags, independent targeting and skills), deterministic/additive progression, no Gold, dual Player XP and Weapon XP. Global Player Atlas distinct from per-weapon Mastery. No Mana, no Spirit, no reservation mechanics, and no Herald skills. Path of Exile 1/2 Heralds are visual/interaction inspiration ONLY. Preserve existing weapon personalities and the baseline until compatibility audit.

## 2. Development order — CONFIRMED
1. Define Ailment foundation: application, stacking, duration, defenses, reactions.
2. Define global Atlas topology: regions, links, Small Passives, Notables, few Key Nodes, incompatibilities.
3. Determine Atlas points cap, point earning, refund, numerical balance.
4. Audit each weapon against the final system, then selectively adapt/rework as needed.
Do NOT modify weapons or gameplay code yet. Check current repository and engine version first.

## 3. Atlas principles — CONFIRMED
- One spatially connected passive tree; PoE-like meaningful pathing, no copied three-branch farming/offense/defense layout.
- Shared central Soul Core is recommended (not explicitly ratified as a final selection).
- Atlas global for all equipped weapons; weapon-specific behavior and skills belong in Weapon Mastery.
- Finite allocatable points; progress continues via existing equipment/other systems.
- Key Nodes allocated in tree, not toggled separately; incompatible Key Nodes cannot coexist; refund/reallocation supported, details open.
- XP Gain nodes excluded from Atlas as current design direction; progression rewards tackling harder content rather than XP-farming passives.
- Avoid inventing new stats merely to populate nodes; do not reintroduce global Cooldown Reduction or Duration.

### Preliminary regions — PROPOSED
Offense, Precision, Execution, Tempo, Affliction, Survival, Sustain, Mobility. Exploration utility region uncertain and may be omitted. Overlapping clusters and useful links, not necessarily separate branches. All Damage, Melee/Ranged Damage, Crit Chance/Damage, Attack Speed, Slayer, Overkill, Armor Penetration, HP, Armor, HP Regen, Dodge, Leech, Movement Speed are pre-existing concepts. DoT Damage and Elemental Damage are candidate global stat families pending final schema.

## 4. Ailment taxonomy — DESIGN DIRECTION
- DoT: Bleed (physical), Poison (independent poison identity), Burn (elemental fire DoT).
- Control/debuff: Chill (slow), Freeze (stop actions), Shock (increased damage taken).
- Electrocute, Scorch, Brittle, Sap, Impale are research references only, NOT approved for implementation.
- Burn should have a distinct identity, not just another color of DoT. Spread via unlockable reaction is a promising direction.
- Distinguish Ignite (the fire ailment) from generic Burning Damage in PoE terminology; our user-facing name may remain Burn.

## 5. Ailment application — PROPOSED, awaiting numeric approval
- Deterministic application from eligible tagged hits/abilities; avoid baseline RNG chance for ailment type.
- Bleed: strongest active instance, increased damage when target moves; boss counterplay may use Aggravated Bleed through specialization.
- Poison: independent timed stacks, finite cap; preliminary 5 stacks is NOT final. At cap, replace weakest only if incoming stack is stronger (proposed).
- Burn: strongest active Ignite, no unlimited stacking; spread only from unlocked reaction/skill.
- Freeze: buildup threshold; higher boss threshold and post-freeze recovery to prevent permanent lock.
- Chill/Shock: strongest magnitude applies, capped, no unbounded stacking. Chill slows actions; Shock raises incoming damage.
- Bosses should retain meaningful susceptibility, with tuned control resistance rather than blanket immunity.
- Ailments persist for their own remaining duration even if player/weapon moves away. Skill duration and ailment duration are separate clocks. No global Duration stat.
- DoT ticks do not automatically crit, count as weapon hits, or trigger on-hit procs/reactions.
- Same-strength refresh, application cadence, buildup decay, durations, caps, boss thresholds all OPEN.

## 6. Damage pipelines — CONFIRMED architectural direction; exact math OPEN
1. **Direct Hit**: preserve established existing additive/flat damage formula; validate against source before any changes.
2. **Independent DoT**: base ailment power derived from weapon/skill identity, not from final direct-hit damage. It still scales with weapon growth and applicable global bonuses. No accidental double-dipping.
3. **Reaction Damage**: independent event base and eligible scaling; not recursively inherited from the triggering hit's final result.

Proposed common pre-mitigation skeleton:
`RawDamage = (BasePower + ApplicableFlat) * (1 + SumApplicableAdditiveBonuses)`
This is conceptual; final damage may include additional existing categories. Keep direct-hit formula intact until validated.

Proposed eligibility:
- All Damage: direct hit and DoT, and reaction if category says so; exact mapping OPEN.
- DoT Damage: Bleed, Poison, Burn only; not direct hits or instant reaction explosions.
- Elemental Damage: elemental hits, Burn, elemental reaction damage.
- Physical Damage: physical direct hits and potentially Bleed; verify precise scaling.
- Crit Chance/Damage: direct hits by default, NOT DoT ticks.
- Final Damage: PROPOSED to affect each event once only, never double-inherit from a trigger; validate formula and caps.
- Avoid creating Fire Damage, Poison Damage, Burning Damage as separate global stats unless necessary.

### Defensive interactions — PROPOSED, not approved
- Existing positive armor reduction `DamageTaken = K / (Armor + K)`, equivalent to DR `Armor / (Armor + K)`; historical K=90. Negative armor handling separately. Verify actual code.
- Physical direct hit: armor and Armor Penetration (historical cap 60, validate units).
- Physical Bleed: whether armor applies is OPEN; do not lock it in without reviewing boss balance.
- Elemental hits/Burn/elemental reactions: elemental resistance is a proposed simplified defense layer, not yet an approved existing stat.
- Poison defense type (poison/chaos resistance, general mitigation, etc.) is OPEN. Do not invent Chaos resistance without approval.
- Damage type, ailment tags, reaction tags, target mitigation, and ownership should be explicit.

## 7. Ailment reactions — CONFIRMED concept; specific effects PROPOSED
Herald-like visual payoffs WITHOUT Heralds, Mana, Spirit, or reservation. Three families:
- **Payoff**: e.g. kill a Frozen enemy -> Frost Shatter AoE; kill Shocked enemy -> Storm Discharge.
- **Spread**: e.g. kill Burning enemy -> Wildfire; kill Poisoned enemy -> Toxic Release.
- **Cross-element**: e.g. Fire hit on Frozen target -> Thermal Fracture. These are proposals, not PoE rules or approved mechanics.
Other concept: Blood Rupture. Prioritize limited prototypes: Frost Shatter, Storm Discharge, Wildfire.
Reactions are unlocked/enhanced via Atlas and Weapon Mastery, not a standalone resource system. Atlas provides global access; Mastery defines weapon-specific triggering/targeting/behavior.

### Anti-recursion and mobile performance — STRONG PROPOSAL
- Reaction damage cannot trigger another reaction by default.
- Event ownership: source_id and unique trigger/event id, dedupe hits/kills.
- Separate eligible direct-hit tags from return hits, anchors, storm ticks, DoT ticks; avoid Thunderstorm proc amplification with 12 Fan blades.
- Independent valid events may overlap, but no automatic refreshing/deleting existing persistent effects.
- Cap targets/events; centralize simulation and batch visual effects; no Node/Timer per stack.

## 8. Weapon AI integration — PROPOSED
AI may use enemy ailment state to prioritize threats and optimize application (finish Freeze buildup, avoid wasting Poison at cap, seek spreading targets), only when consistent with that weapon's identity. Do not homogenize all weapons. Tags should describe eligibility and reaction sources. Preserve autonomous FSM and existing combat identity. No weapon changes before Atlas finalized and audit completed.

## 9. Open decisions / next tasks
1. Final damage-type taxonomy: Physical, Elemental, Poison; whether Chaos exists.
2. Whether armor reduces Bleed and how AP interacts with physical DoT.
3. Whether Elemental Resistance is a single stat or per-element; how bosses scale.
4. Precise `Final Damage` application, additive category ownership, and no double dip.
5. Freeze/Chill/Shock magnitude, durations, caps, boss thresholds.
6. Poison max stacks, replacement rules, tick timing, and performance limits.
7. Reaction eligibility, proc ownership, chain limits, and AoE damage formulas.
8. Atlas topology, Notables, Key Nodes, mutually exclusive paths, points and refund costs.
9. Current engine/repo audit before implementation.

## 10. Astra implementation guardrails
This document is a DESIGN HANDOFF, not permission to rewrite systems. Do not add Mana/Spirit/Heralds/Gold; do not change affix-type selection to RNG; do not alter existing caps, damage formula, save format, or weapons until explicitly approved. Before coding: inspect source, report current behavior and divergences, propose migration plan, tests and rollback strategy. Preserve dual XP, deterministic scaling, independent Weapon AI, portrait UX, and persistent-world gameplay.

## 11. Foundation 03 — defensive interactions (2026-12-23; DESIGN PROPOSALS)

### Existing established armor math
For nonnegative effective armor A, physical direct damage taken multiplier = 90/(90+A); DR=A/(90+A). At armor 0/90/180/360, a raw 1000 hit deals 1000/500/333.33/200. Effective HP scales linearly for fixed K=90. Existing Armor Penetration cap remains 60; the exact application of penetration (flat vs percentage and order) MUST be audited in source, not assumed. Negative armor handling is separately defined in prior design; preserve pending audit.

### Proposed, NOT yet approved
- **Bleed bypasses ordinary Armor**; Armor Penetration does not automatically increase Bleed. Bleed strength is balanced with base, duration, movement, boss rules. This creates a distinct physical DoT niche, but needs boss TTK and mitigation review.
- **One Elemental Resistance stat** applies to direct Fire/Cold/Lightning damage, Burn and elemental reaction damage; control magnitudes/buildup are governed by their own resistance/threshold rules, not assumed to use damage mitigation. Candidate formula for R>=0: elemental damage taken = K_E/(K_E+R), with K_E TBD, and negative R handling TBD. Do not reuse K=90 without testing.
- **Poison remains a separate DoT type**; do not add Chaos Resistance automatically. Its mitigation and resistance treatment are OPEN, so this is not permission for unmitigated, unconditional boss damage.
- **Final Damage** should apply once per distinct damage event, not be inherited from a triggering hit and multiplied again. Reaction and DoT source base must be independently defined.
- DoT ticks never count as eligible hits, Crits or triggers for on-hit/kill reaction chains unless explicitly whitelisted later. All caps/trigger deduplication preserved.

### Illustrative TTK sanity test (not tuning targets)
Boss HP=10000, raw direct physical DPS=1000, armor=180, no penetration or regeneration: effective DPS ~333.33, TTK ~30s. With a separate raw Bleed DPS=200 bypassing Armor, combined DPS ~533.33, TTK ~18.75s. The example assumes 100% uptime, no movement multipliers, and no other effects. Its purpose is to expose how armor-bypassing DoT can change boss TTK; it is NOT a proposed damage ratio or balance target.

### Remaining critical checks
1. Test armor bypass Bleed against high-armor bosses, and whether physical DoT needs a different mitigation path.
2. Specify Elemental Resistance ranges/caps and K_E; compare against armor EHP and high-level gear.
3. Decide Poison mitigation without automatically importing PoE Chaos Resistance.
4. Define damage snapshot vs dynamic scaling, stacking/refresh, status application ownership, and tick rounding.
5. Audit existing Godot implementation and no code changes before Atlas approval.

---
## Foundation 04 — Defense model and Atlas transition (2026-12-23)

**CONFIRMED existing constraints:** Armor damage-taken factor for nonnegative effective armor is `90 / (90 + A)`; Armor Penetration cap remains 60 in the established stat scale. DoT is independently based, with additive applicable scaling; DoT ticks do not inherently crit or trigger on-hit effects. No Mana, Spirit, reservation or Herald skills. Atlas is global; Weapon Mastery is weapon-specific; autonomous Weapon AI remains intact. No XP Gain nodes are currently planned for Atlas.

**PROPOSED defense routing (not implementation approval):**
- Physical direct hits: armor mitigation; penetration is applied according to the existing penetration semantics, which must be inspected before coding.
- Bleed: physical DoT bypasses ordinary Armor; do not apply Armor Penetration again. Exact damage type and boss resistance behavior remain to be validated.
- Fire/Cold/Lightning direct damage, Burn, and elemental reaction damage: a shared Elemental Resistance for initial design; `damage_taken = raw * K_E/(K_E+R_E)` for nonnegative resistance. `K_E=100` is a simulation value only, not a locked constant.
- Poison: independent DoT; do not invent Chaos Resistance yet. Enemy-specific modifiers and caps remain to be designed.
- Chill/Freeze/Shock magnitude/buildup: distinguish crowd-control thresholds from damage mitigation. Resistances must not automatically nullify ailment application.
- Reactions are separately tagged damage events, mitigated once; no recursive reaction triggering by default.

**IMPORTANT unresolved engineering details:** behavior for negative Elemental Resistance; effective armor and armor-penetration ordering; whether Final Damage applies to all pipelines exactly once; damage typing and resistance for Poison; damage-type and source ownership for multi-element reactions; rounding/tick integration; boss immunities vs resistance; actual available resistance values at level 1–200; performance budgets and target TTK. Avoid silently deciding these in implementation.

**Atlas architecture recommendation:** central common Soul Core, interconnected regions (Offense, Precision, Execution, Tempo, Affliction/Elemental, Survival, Sustain, Mobility), useful connector passives, limited spendable points, mostly Small Passives, some Notables, few rule-changing Key Nodes with explicit incompatibilities. Avoid standalone XP Gain/farming-tax paths. These are conceptual regions, not an approved exact node map or counts.

**NEXT:** map concrete existing stats to global Atlas vs Weapon Mastery vs Profession/Parkour; draft spatial clusters and connections; only then propose node budgets, key nodes and numeric caps. Perform Weapon Compatibility Audit after Atlas is designed, not before.

---
## Atlas Architecture 01 — Spatial regions and ownership (2026-12-23)

**STATUS: PROPOSED ARCHITECTURE, not authorized implementation.** User approved continuing Atlas design and has favored one shared Soul Core, connected regions, finite allocatable points, and no XP Gain utility tax.

### Spatial concept
- One central Soul Core, with a connected network of six conceptual regions: Offense, Precision, Execution, Affliction, Survival, Mobility.
- Tempo (Attack Speed) bridges Precision/Offense and Sustain (Leech, HP Regen) bridges Survival and adjacent combat regions; neither needs a standalone isolated branch.
- Cross-region connector nodes should be genuinely useful; paths are costly in the finite-point budget, but not arbitrary filler.
- Region placement is illustrative, not a final node graph or finalized counts.

### Global Atlas stat ownership
- Offense: All Damage; Melee/Ranged Damage where weapon-agnostic and applicable.
- Precision: Crit Chance, Crit Damage, Attack Speed.
- Execution: Slayer, Overkill, Armor Penetration (preserve existing 60 cap/semantics).
- Affliction: candidate DoT Damage and Elemental Damage (both still require approval as stats); ailment mechanics Bleed, Poison, Burn, Chill, Freeze, Shock and opt-in reaction notables.
- Survival: Max HP, Armor, Dodge (65% cap), HP Regen, Leech.
- Mobility: Movement Speed (preserve existing cap).
- No Atlas XP Gain nodes currently planned. Parkour stamina/skill levels and profession gathering XP remain outside Atlas. Weapon-specific AI behavior, attack patterns and individual skill mechanics remain Weapon Mastery responsibilities.

### Node taxonomy and guardrails
- Small Passives = straightforward stat increases, using existing approved stats wherever possible.
- Notables = meaningful local synergies, e.g. ailment application or reaction improvements, without inventing additional resources.
- Few Key Nodes = rule-changing tradeoffs, persistent while allocated, mutually incompatible where required, reset via Refund; no separate active slots.
- Atlas unlocks globally applicable reaction permissions/bonuses; Weapon Mastery determines a weapon's distinct method of applying and exploiting them. No Mana, Spirit, reservation, or Herald skills.
- No recursive reaction chains by default; deterministic application, event deduplication, mobile performance budgets.

### NEXT DESIGN STEP
Draft 2–3 concrete regional path examples with Small Passives -> Notable -> Key Node, and audit interactions across regions. Do not lock exact point budget or numeric node values before evaluating paths and existing caps. Later define spendable point budget, progression and Refund; only after Atlas approval conduct a weapon-by-weapon compatibility audit.

---
## Atlas Architecture 02 — Sample paths and cross-region design (2026-12-23)
STATUS: DESIGN PROPOSAL; not implementation approval.

Three example paths are used to validate the connected Atlas architecture:
1. Precision & Execution: All Damage -> Crit Chance -> potential Critical Focus notable -> Armor Penetration -> potential Execution Focus notable. These notables are placeholders, not finalized mechanics.
2. Affliction & Reactions: DoT Damage and Elemental Damage form the approach to branches containing potential Wildfire (Burn spread on a defined trigger) and Frost Shatter (cold burst on qualifying frozen enemy death). They should be BRANCHES, not mandatory sequential purchases. These reaction candidates remain proposals.
3. Survival & Sustain: Max HP -> Armor -> possible Fortified Recovery notable -> Leech -> possible Sustained Combat notable. No new Leech rules are authorized; retain 4 heal triggers per 0.15s and existing caps.

Atlas topology principles:
- All characters share a central Soul Core; no class starting nodes.
- Regions are interconnected, with meaningful small-passive travel nodes and cross-region routes.
- Tempo and Sustain are bridging subregions, not necessarily standalone branches.
- Avoid forced paths that make every player take the same Notables; allow partial investment.
- Small passives provide applicable existing stats; Notables improve meaningful interactions; rare Key Nodes alter rules with tradeoffs and may have mutually exclusive alternatives.
- Do not give every weapon elemental ailments automatically. Weapon AI / tags / mastery determine whether the underlying ailment can be applied; Atlas supports and can unlock explicitly defined reactions.
- No XP Gain farming tax, Mana, Spirit, Heralds, resource reservation, or new currency.
- Do not finalize node values, tree size, point cap, costs, or key nodes until topology and sample build testing are done.
- Do not modify gameplay or weapons yet. Perform a weapon compatibility audit after Atlas specification is completed.

Next: validate 3 hybrid routes (Precision+Affliction, Affliction+Survival, Precision+Survival), design cross-region connectors and first candidate Key Nodes with meaningful tradeoffs, then point economy.

---
## Atlas Architecture 03 — Cross-Region Connectivity (2026-12-23)

**Status: architecture proposal, NOT implementation authorization.**

- One shared Soul Core, one connected spatial graph, no character classes.
- Six planning regions: Offense, Precision, Execution, Affliction, Survival, Mobility. Tempo and Sustain are connective themes, not isolated branches.
- Candidate lateral links: Precision–Offense (Crit/All Damage), Offense–Execution (Melee/Ranged/Slayer), Execution–Affliction (All Damage/DoT), Affliction–Survival (HP/Regen), Survival–Mobility (Dodge/Movement Speed), Mobility–Precision (Movement Speed/Attack Speed). All edges represent paid paths containing passive nodes, not free jumps. Final geometry subject to revision.
- Small Passives provide existing/applicable stats; Notables create coherent synergies; rare Key Nodes change rules and carry explicit tradeoffs. Not every region needs a Key Node. Do not create new stats or mechanics to fill space.
- Proposed reaction Notables such as Wildfire and Frost Shatter remain candidates, not approved nodes. Atlas may enhance applicable tags/reactions but must not arbitrarily grant Burn/Poison/Freeze to every weapon.
- Key Node brainstorm (UNAPPROVED): Relentless Precision (guaranteed crit after misses, reduced crit damage), Lingering Cataclysm (stronger DoT, weaker direct hits), Lasting Resolve (more recovery at low HP, less at high HP). **Critical review:** Relentless Precision risks obsolescence at 100% crit; Lingering Cataclysm must not claim that DoTs persist after moving away as a perk, since persistence is already baseline. None should be implemented until redesigned/tested.
- No Mana, Spirit, reservations or Herald skills. PoE Heralds are visual/trigger inspiration only.
- Next design stage: Atlas point budget and path-length economics, then region-specific Notables/Key Nodes, then weapon compatibility audit. Preserve existing gameplay/weapon AI and do not implement yet.

---
## Architecture 04 — Atlas point budget and spatial distances (2026-12-23)
**Status: PROPOSAL FOR DESIGN VALIDATION, NOT APPROVED IMPLEMENTATION.**

- Proposed maximum spendable Atlas points: **100**. Player Atlas remains global, shared across weapons, and capped; player progression continues beyond spendable Atlas points through other already established systems.
- Provisional network size: **approximately 300 nodes**, explicitly NOT a content quota. Prefer fewer meaningful nodes to filler.
- All ordinary nodes tentatively cost **one point**; path length and opportunity cost create specialization. No escalating purchase costs proposed.
- Estimated shortest-path cumulative spend from central Soul Core: first Notable 5–8 points; meaningful regional specialization 15–25; first Key Node 25–35; deep specialization with supporting nodes 40–50. These are *targets*, not mandatory distances for every region.
- A viable endgame build should be able to buy one deep primary specialty, a meaningful secondary synergy, and some survival/mobility, but not exhaust all regions. Evaluate actual reachable nodes by graph/path tests, not simply 100/300 ratio.
- Key Nodes must have real tradeoffs, remain allocated until Refund, and incompatible pairs must be explicitly disallowed in UI. No toggle-slot budget.
- Proposed progression pacing: do NOT equate point cap with player level automatically; define acquisition after checking player XP curve, quest progression and whether level 200 remains the correct reference. First Atlas point and post-cap growth are still open decisions.
- Preserve no Mana, no Spirit, no Heralds, no XP Gain passive requirement, no new affix-type RNG. Do not rework weapons until Atlas architecture is approved and a weapon compatibility audit is complete.

### Validation checklist before approval
1. Graph reachability: ensure all six regions reachable and no accidental dead ends or free shortcuts.
2. Build simulations: primary offense, primary DoT/reactions, primary survival, plus hybrids; record travel tax and spend split.
3. Opportunity costs: no route should be universally mandatory; mobility/defense must not be punitive taxes.
4. Confirm each Key Node is useful at Crit Chance 100%, honors stat caps, and doesn't resell baseline DoT persistence.
5. Compare allocation cadence with Dual XP and Weapon Mastery (separate, capped at 60 spendable points); avoid conflating XP systems.
6. Ensure one-handed portrait pan/zoom, legible node paths, tooltip exact deltas and refund warnings.

**Open:** final points cap, total node count, level/quest sources of points, refund cost, numeric node bonuses, final Key Nodes, and precise graph layout.

---
## Architecture 05 — Three-build budget validation (2026-12-23)
**Status: illustrative design proposals, NOT graph-validated builds or approved implementation.**

Provisional global Atlas budget: 100 points; six reporting regions: Offense, Precision, Execution, Affliction, Survival, Mobility. Example region allocations (sum to 100, but do NOT prove connectivity or path affordability):

| Build | Offense | Precision | Execution | Affliction | Survival | Mobility | Total |
|---|---:|---:|---:|---:|---:|---:|---:|
| Precision Execution | 25 | 20 | 25 | 5 | 15 | 10 | 100 |
| Affliction Cascade | 10 | 10 | 5 | 45 | 20 | 10 | 100 |
| Enduring Vanguard | 10 | 5 | 5 | 10 | 50 | 20 | 100 |

Balance *intent*, not observed gameplay results: Direct should excel at burst and armored bosses with Armor Penetration/Slayer; DoT/Reactions should excel at sustained damage and packs when relevant reactions are unlocked; Survival should offer error tolerance and sustained presence at a damage/TTK opportunity cost. None should be the automatic best choice for every encounter. Weapon AI and Mastery still determine actual attack behavior and skill access; Atlas enhances existing tagged capabilities and may unlock defined reactions but does not automatically grant every ailment to every weapon.

**Critical findings:**
1. A single Affliction path that cheaply grants Bleed armor bypass, Poison stacking, Burn spread, and Freeze/Shock control risks dominating both boss and AoE encounters. Proposed internal subclusters: (a) Bleed/Poison, (b) Burn/Spread, (c) Freeze/Shock; all connected but require meaningful point spend to combine. These are design clusters, not automatically granted ailments.
2. Survival must be a viable elective, not a mandatory tax; equipment, movement and baseline survivability must sustain offensive builds.
3. DoT duration persistence when the player leaves is already a baseline rule and must not be sold as a paid Atlas perk.
4. No graph has yet been constructed, so region allocation alone does not verify travel cost, shortest paths, double-counting, cross-region reachability, Notable/Key access, or exclusion constraints.

**Next mandatory validation:** Create a small explicit graph prototype with numbered nodes/edges, shortest-path reachability, entry costs to representative Notables and Key Nodes, and legal 100-point build routes. Count all travel nodes within the 100-point cap; avoid fake 'free' links. Then compare actual opportunity costs and only then approve the point budget or node targets. Final numeric bonuses and point acquisition pacing remain open. No code or weapon changes authorized.


## Architecture 06 — Computable Atlas Graph Prototype (2026-12-23)

**Status: PROPOSED / TEST PROTOTYPE, not implementation authorization.** A companion machine-readable JSON graph was created: `MULTIVERSE_HERO_ATLAS_GRAPH_PROTOTYPE.json`.

- Explicit graph: **58 nodes, 63 undirected edges**, including free Soul Core, six six-node regional spokes, twelve cross-region bridge nodes, and nine Affliction subbranch nodes. Each non-core node costs 1 point.
- Regions: Offense, Precision, Execution, Affliction, Survival, Mobility. Ring order is a TEST topology, not a finalized world-space placement. Cross-region links have two paid bridge nodes each.
- Affliction forks: Bleed/Poison, Burn/Spread, Freeze/Shock, three nodes each; branch terminal is a provisional Notable. Affliction main spine remains a test proxy, not finalized effects.
- All target routes computed from connected owned nodes, paying once for each unique acquired node. Greedy sequential shortest-path selection; **not globally optimal** for multiple targets.

| Build | Target nodes (ordered) | Connected points required | Points left of proposed 100 |
|---|---|---:|---:|
| Precision Execution | PRE6, EXE6, OFF5, SUR3, MOB2 | 21 | 79 |
| Affliction Cascade | BP3, BU3, FS3, AFF6, SUR4, MOB2 | 20 | 80 |
| Enduring Vanguard | SUR6, MOB6, OFF3, PRE3, AFF2 | 19 | 81 |

**Interpretation:** These are access skeletons only, not fully allocated 100-point builds. Remaining points are available for depth, side paths, and tuning. A low access cost alone does not prove build diversity or that 100 is the correct cap.

**Required next:** Verify alternate path order, shared-node discounts, the need for Key Nodes, and scale to a graph where meaningful investment uses 60–100 points. Keep all Ailment triggers deterministic, Weapon Mastery separate, and do not introduce Mana/Spirit/Gold.


## Architecture 07 — Deep Specialization (2026-12-23)

Status: **PROTOTYPE / NOT APPROVED**. Extended the Architecture 06 graph to 202 nodes and 207 edges, adding eight 18-node deep chains to test distances. All nodes cost one point except the free Soul Core. These chains are structural placeholders, not finished gameplay content.

Exact minimum connected subgraph costs (Steiner dynamic programming, CORE included):

- Direct Key: **24** points.
- DoT Key: **24** points.
- Tank Key: **24** points.
- Direct+Execution: **48** points.
- DoT Burn+Bleed: **45** points.
- Tank+Mobility: **47** points.
- All three Affliction: **66** points.
- Offense+Affliction+Survival: **71** points.

Key candidates (not approved): Measured Strikes (DP18), Boss Hunter (DE18), Iron Covenant (DS18), Swift Evasion (DM18), Focused Assault (DO18), Deep Wounds (DBP18), Wildfire Specialist (DBU18), Fractured Winter (DFS18). Measured Strikes is explicitly rejected pending redesign due to 100% crit redundancy.

Design direction: first Notables stay accessible; deep Key Nodes require commitment; combining deep branches has a measurable opportunity cost. The 100-point cap remains a test target. Validate combat balance and graph layout before approving Key Nodes or point budget. The companion JSON is `MULTIVERSE_HERO_ATLAS_GRAPH_ARCHITECTURE_07.json`. No game code changed.


## Architecture 08 — Key Node Combat Specifications (2026-12-23)

**STATUS: PROPOSED ONLY — NO GAME CODE CHANGED.** The Architecture 07 graph remains unchanged (202 nodes, 207 edges). Architecture 08 provides a separate machine-readable candidate specification, `MULTIVERSE_HERO_ATLAS_KEY_NODES_ARCHITECTURE_08.json`. Proposed Atlas budget stays 100 points.

Four initial candidate Key Nodes, each on an existing deep branch:

| Graph node | Key | Benefit (test) | Tradeoff (test) |
|---|---|---|---|
| DO18 | Focused Assault | +25 percentage points to Direct Hit Damage modifier | -30 percentage points to DoT Damage modifier |
| DBP18 | Deep Wounds | +35 percentage points to Bleed/Poison Damage modifier | -20 percentage points to Direct Hit Damage modifier |
| DBU18 | Wildfire Specialist | Wildfire transfers 80% of source Burn intensity instead of experimental 50% | -15 percentage points primary-target Burn Damage modifier |
| DS18 | Iron Covenant | +30 percentage points Max HP modifier | -15 percentage points Direct Hit Damage modifier |

**Revision alert:** Architecture 07 proposed Deep Wounds as Bleed boost at Poison's expense. Architecture 08 instead tests a Bleed+Poison specialization at Direct Hit expense. This is a proposal revision, **not** an approved replacement.

Numbers are additive modifiers in their applicable bucket, **not** independent multiplicative Final Damage factors. Their illustrated effect assumes no other same-bucket modifiers: base Direct DPS 1000, DoT DPS 400, HP 2000. Focused Assault -> 1250 Direct, 280 DoT, 2000 HP. Deep Wounds -> 800 Direct, 540 DoT, 2000 HP (assumes all test DoT is Bleed/Poison). Iron Covenant -> 850 Direct, 400 DoT, 2600 HP. In real builds with existing bonuses, the percent changes relative to current totals will be smaller.

Wildfire requires a separately unlocked Wildfire Notable and a valid Burn source. Spread must not recurse; transfer scaling, target cap, radius, snapshots, and interaction with other modifiers remain open. Atlas never grants an unsupported weapon Ailment.

Next tests: compare boss TTK with armor-bypassing Bleed and Poison mitigation; test multi-Key combinations and modifier floors; validate graph prerequisites and Wildfire target cap; design Execution and Mobility keys. Preserve 100% Crit Chance, 65% Dodge, AP 60 caps and existing Weapon AI event/proc protections.


## Architecture 08 — User Feedback / Revision (2026-12-23)

**Explicit user rejection:** Wildfire Specialist is rejected as a Key Node. Wildfire may remain a proposed Notable; do not implement Wildfire Specialist or treat its 80% transfer as approved. No replacement Key has been selected yet.

**Explicit user direction:** Iron Covenant's pure-tank +HP / -Direct Damage design is unsuitable for a predominantly solo ARPG. Survival investment must support an offensive HP-to-Damage archetype, not merely passive tanking. Retire the old Iron Covenant proposal.

**New candidate, NOT approved: Bloodbound Might (Survival/Offense).** Convert eligible *bonus Max HP* into an additive All Damage modifier; illustrative trial +1 percentage point All Damage per 500 eligible bonus Max HP. Example base HP 2,000, bonus HP 3,000 -> 5,000 Max HP and +6 percentage points All Damage. Proposed tradeoff: reduced HP Regen effectiveness, but exact value and desirability remain open. Source eligibility must be defined, avoid recursive conversions, and test endgame item scaling and additive buckets. Do not compute from Current HP or introduce a per-frame damage recalculation.

**Open design question:** Distinguish this passive HP-scaling archetype from the preexisting HP-cost skill mechanic (skills consume a percentage of Max HP but stop at a safe floor and retain their bonuses). Consider synergy without automatically stacking double-dip multipliers or changing the skill's safe-floor guarantee. Validate boss TTK, survivability, and Leech/Regeneration interactions before approval.


## Architecture 09 — Solo TTK Comparison (2026-12-23)

**Illustrative simulation only; no game telemetry or code change.** Normal 3000 HP/30 Armor; Elite 12000 HP/90 Armor; Boss 60000 HP/180 Armor; Armor K=90. Weapon raw DPS: 1000 physical direct + 400 Bleed, assumed 100% Bleed uptime and proposed Bleed armor bypass. Poison, AP, Crit, reactions and attack downtime excluded. All key modifier changes modeled as additive percentage points in isolated buckets with no other bonuses.

| Build | Normal TTK | Elite TTK | Boss TTK |
|---|---:|---:|---:|
| No Key | 2.61s | 13.33s | 81.82s |
| Focused Assault | 2.46s | 13.26s | 86.12s |
| Deep Wounds | 2.63s | 12.77s | 74.38s |
| Bloodbound Might | 2.46s | 12.58s | 77.19s |
| Focused + Deep | 2.48s | 12.70s | 77.92s |

Bloodbound illustrative conversion: 3000 eligible bonus HP -> +6 percentage points All Damage; baseline 2000 HP -> 5000 HP. This is **not a cost-matched comparison**: HP investment and damage opportunity cost have not been modeled. HP Regen penalty is TBD and could be circumvented by Leech. Skill HP costs based on Max HP grow with Bloodbound, and safe-floor protection must be preserved. Test source snapshotting and conversion non-recursion.

**Design implication:** At the proposed 1% per 500 bonus HP, Bloodbound barely improves damage, and its HP advantage is large; it may not meet the desired solo offensive identity. Do not approve rate or tradeoff yet. Focused + Deep example uses additive direct +5 points and Bleed +5 points; do not multiply 1.25×0.8. Need cost-matched build tests and actual ailment uptime before finalizing. Machine-readable companion: `MULTIVERSE_HERO_ATLAS_ARCHITECTURE_09_TTK.json`.


## Architecture 10 — Equal Investment Validation (2026-12-23)

Status: DESIGN EXPERIMENT, NOT APPROVED BALANCE. Compare 30 equal Atlas points, identical baseline gear and weapon, and equalized access path costs. Baseline 2,000 HP; 1,000 physical direct DPS; 400 Bleed DPS; Armor K=90. Direct path gives +30% Direct Damage. HP path gives +60% Max HP = 1,200 eligible Bonus HP, and proposed Bloodbound Might conversion of +1 percentage point additive All Damage per 100 eligible Bonus HP, hence +12% All Damage. The conversion has no approved rate or cap. Bleed bypassing Armor is still a proposed rule.

- Armor 30: Direct 1375.0 DPS / 43.64s TTK; HP Bruiser 1288.0 DPS / 46.58s TTK (60,000 HP dummy).
- Armor 90: Direct 1050.0 DPS / 57.14s TTK; HP Bruiser 1008.0 DPS / 59.52s TTK (60,000 HP dummy).
- Armor 180: Direct 833.333 DPS / 72.0s TTK; HP Bruiser 821.333 DPS / 73.05s TTK (60,000 HP dummy).

Do not treat this as full build equivalence: graph travel and Key access costs, gear opportunity costs, enemy damage, Leech/HP regen, HP-cost skills, uptime, crit, AP and other tags omitted. Key cannot scale recursively from its own HP output; conversion based on eligible finalized Bonus Max HP, snapshot/recalculation on stat change only, not Current HP. No Final Damage multiplier. Next: compare effective survivability and real investment costs; test against zero-Bleed weapon.


## Architecture 11 — Bloodbound Solo Survivability Validation (2026-12-23)

**DESIGN EXPERIMENT; no game changes and no approved final tuning.** Same 30-point isolated comparison as Architecture 10, with no Bleed: baseline 2,000 HP and 1,000 raw physical direct DPS; Direct route +30 percentage points direct damage; Bloodbound route +60% HP = 3,200 HP, with +12 percentage points additive All Damage from 1,200 eligible Bonus HP (proposed rate 1% per 100). Boss 60,000 HP, 180 Armor, K=90.

- Direct: 433.33 effective DPS; TTK 138.46s.
- Bloodbound: 373.33 effective DPS; TTK 160.71s.
- At incoming 300 raw physical DPS and equal 90 player Armor: 150 received DPS; survival without recovery Direct 13.33s vs Bloodbound 21.33s (+60%).
- Hypothetical skill HP cost 5% Max HP: Direct 100 HP per use vs Bloodbound 160 HP per use. HP safe-floor behavior remains mandatory; this is not an approved cost.
- Equal Armor implies EHP ratio follows HP ratio. Real survival is determined by uptime, enemy telegraphs, dodge, Leech, regen, and HP-cost skills; these are excluded.
- Key travel cost, item affix tradeoffs, scaling beyond sample, and offensive value per point remain unvalidated.

**Next decision proposal:** Keep Bloodbound as HP-to-offense key candidate; no extra penalty until complete equal-cost graph and gear comparison. Test boss combat including hit intervals, telegraphed attacks, heal and HP-cost cadence. Ensure Bloodbound not a mandatory universal damage key; make investment threshold meaningful.

Companion data: `MULTIVERSE_HERO_ATLAS_ARCHITECTURE_11_SURVIVAL.json`.

## Architecture 12 — Combat Sustain Simulation (2026-12-23)

**STATUS: SIMULATED / PROPOSED; not gameplay implementation, not approved tuning.**

Compared Direct Build (2000 Max HP) with Bloodbound Might (3200 Max HP) over a deterministic 60-second combat trace. Shared assumptions: 90 Armor, boss attacks for 300 raw Physical every 2 seconds (=150 after armor), movement avoids every third boss attack, HP Regen 10 flat HP/sec, one valid weapon hit/sec providing 20 flat HP Leech, HP-cost skill every 8 seconds consuming 5% Max HP with a **provisional** 20% Max HP skill-cost-only safety floor. Per-second ordering: Regen and Leech, boss attack, HP-cost. This ordering and all tuning values are test-only. The safety floor does not mitigate enemy damage.

| Scenario | Direct (2000 HP) | Bloodbound (3200 HP) |
|---|---|---|
| Baseline (movement, Leech, HP cost) | 160 HP at 60s | 820 HP at 60s |
| No Leech | death at 40s | death at 58s |
| No movement avoidance | death at 38s | death at 56s |
| No HP-cost skills | 740 HP at 60s | 1940 HP at 60s |

**Interpretation:** Additional Max HP creates real survival headroom but does not replace movement or sustain. HP-cost scales in absolute HP with Max HP (100 vs 160 HP per cast here), while flat Leech need not scale; this may create a sustain tradeoff without an additional Key Node defensive penalty. This does **not** establish equal total investment cost, true boss TTK, or final balance. Keep Bloodbound conversion coefficient, floor percentage, and other numerical tuning PROPOSED. Do not add new Armor/Dodge/Leech penalties absent evidence. Respect the preexisting Leech event cap of 4 triggers within 0.15s. No Leech procs from DoT ticks, reaction events, returning blades, or invalid attacks by default.

**Next tests:** simultaneous outgoing/incoming damage until kill/death; equal-cost path/gear comparison; varying attack rates and actual Leech stat; skill frequency and max HP cost; boss telegraphs and movement performance; armor/elemental mix; HP investment sources and conversion anti-feedback rules.

**Machine-readable experiment:** MULTIVERSE_HERO_ATLAS_ARCHITECTURE_12_SUSTAIN.json.


## Architecture 13 — Full Boss Encounter (2026-12-23)

**STATUS: deterministic toy simulation; NOT Godot gameplay; not final tuning.** Simulates 60,000 HP boss with 180 Armor, 300 raw physical damage per attack every 2 seconds; player 90 Armor. Direct: 2,000 HP and 1,300 raw physical DPS. Bloodbound: 3,200 HP and 1,120 raw physical DPS. Each second, deal weapon damage (one legal hit), apply 10 HP regen and 20 flat leech, then boss attack if scheduled (avoid every third), then skill HP cost if scheduled (5% max HP every 8s; provisional 20% floor applies ONLY to skill cost). If boss dies before retaliation, encounter ends. No additional damage from the HP-cost skill is modeled, to isolate sustain.

- baseline: Direct death at 64s (boss HP left 32266.67), Bloodbound death at 100s (boss HP left 22666.67)
- better_avoidance: Direct death at 126s (boss HP left 5400.0), Bloodbound victory at 161s (boss HP left 0)
- no_movement: Direct death at 38s (boss HP left 43533.33), Bloodbound death at 56s (boss HP left 39093.33)
- double_leech: Direct victory at 139s (boss HP left 0), Bloodbound victory at 161s (boss HP left 0)
- no_hp_cost: Direct death at 94s (boss HP left 19266.67), Bloodbound death at 154s (boss HP left 2506.67)

**Interpretation:** This is a survival-vs-kill feasibility check, not an equal-cost proof. Scenario changes must be compared with exact rules and event order. Do not infer actual game combat performance. Earlier Architecture 12 illustrative checkpoints were not validated against this independently implemented step model; any mismatch should be resolved before treating the old checkpoints as authoritative. Key access, gear budget, weapon attack cadence, skill damage, Boss telegraphs and realistic movement remain open. Machine-readable: `MULTIVERSE_HERO_ATLAS_ARCHITECTURE_13_FULL_ENCOUNTER.json`.


## Architecture 14 — Bloodbound Might Scaling (proposal, not approved)

Proposed Key: `AllDamageBonus = min(30%, 20% * EligibleBonusHP / BaseHP)`. Adds percentage points to the existing additive All Damage bucket, not Final Damage. Reaches cap when eligible bonus HP equals 150% of BaseHP. At BaseHP 2000, +1200 eligible HP gives +12% All Damage; +3000 gives +30%.

BaseHP and eligibility require precise source-of-truth definitions before implementation. Proposed whitelist: independently calculated permanent gear and Atlas Max HP bonuses. Exclude current/missing HP, temporary buffs, self-referential key bonuses, and any circular derived HP. Preserve weapon-specific AI and skill damage. Preserve existing HP-cost skills: percent of MaxHP, cannot kill by their own cost, keep working at safety floor; 20% floor was illustrative, not approved. No added defensive penalty yet.

Outstanding: test equal total travel and item opportunity costs, final coefficient/cap, boss AI uptime, HP multipliers, sustain/leech event limits. Wildfire Specialist and Iron Covenant remain rejected. No code implementation.


## Architecture 14 — User correction: no premature numerical locks (2026-12-23)

**User directive:** Do not lock Bloodbound Might conversion ratio, a special cap, or balance figures before all interacting systems are implemented and tested together. Diminishing Returns (DR) was omitted from earlier illustrative tests and must be accounted for.

**Current status:** Bloodbound Might is a *conceptual candidate*: eligible investment in Max HP contributes to offensive power via additive All Damage. No numeric conversion, cap, drawback, eligibility rules, or DR stacking order is approved. The 20%-per-100%-bonus-HP conversion and 30% cap in Architecture 14 are examples only and explicitly **not locked**. Earlier TTK/sustain models are illustrative, not balancing evidence sufficient to approve numbers.

**Integration audit before balance:** (1) determine which source-specific stats actually have DR; do not assume generic HP DR; (2) trace additive stat buckets and source-specific Mastery DR; (3) preserve Armor formula and its linear EHP property; (4) test HP-Cost, Leech trigger limits, Weapon AI attack uptime, Ailments, AP, gear Affixes/Resonance, enemy damage, and movement together; (5) tune numbers from real gameplay and device testing, not arbitrary early caps.

**Workflow:** Continue Atlas architecture and Key Node identities without prolonged numerical simulations; mark proposed values as placeholders and defer balance pass to integrated implementation. No code changes made.