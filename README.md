# Multiverse Hero

[Play V112](https://multiversehero.github.io/Multiverse-hero/fan-trial/v112.html) · [Release history](CHANGELOG.md) · [Trial source](fan-trial/source/v112/)

## Current milestone

V112 is a portrait Godot combat and gear test. The root HTML prototype is separate. Use the training build to compare six weapon configurations against a boss and a 4 × 3 pack. The player moves while weapons attack independently. Keep active effects running to expiry after the player moves away.

- Mastery has a 60-point budget, three presets and skill specializations. Each node costs 1–5 points. Follow-ups take 1–3 and final upgrades take one. Evisceration always pays its own HP cost. See [V112 mechanics and tests](fan-trial/source/v112/README.md).
- Gear has seven independent armor slots, two families and no set completion bonus. Only the relevant melee or ranged damage stat applies. Other compatible stats stay active. The V111 training save is reused. It stores equipment, locking, upgrade progress and supplies.
- Training items have fixed stat identities, 70% Resonance and neutral Craftsmanship for comparison. The 15 stages cover Common through Nexus, level 200. Upgrades use scrolls and Essence. Test refills and instant loadouts are development tools.
- Test caps include 100% crit chance, 350% bonus attack speed, 250% bonus movement speed, 60 armor penetration and 65% dodge. No general cooldown reduction. Leech heals a flat amount on eligible damage, up to four triggers per rolling 0.15 s. Balance is provisional.

## Design direction

### Mastery across progression

The 60-point budget gives players room to build a viable character and then specialize. Players should be able to survive ordinary encounters and progress with several sensible paths. Completing every node is intentionally out of reach.

- Each point should have a concrete benefit visible in play or in a clear preview. Show marginal gains after caps, and flag wasted points before spending.
- Allow early utility, late scaling and enduring core skills to coexist. A useful leveling skill can retire when gear covers its role. Players can also keep a favorite skill from their first levels through endgame.
- Reduce fear of missing out through clear prerequisites, reversible allocation and an explicit preview of affected branches before refunding.
- Evaluate incomplete builds as well as full presets. At early, middle and late progression compare multiple paths with appropriate equipment. Track clear time, deaths, time at low HP and the effect of the next point. If every viable path needs the same defensive sequence, check baseline survival and encounter tuning before increasing the budget.

### Visual target

The game world, characters, enemies and weapons are fully 3D, viewed from above in portrait orientation. V112 is a 2D combat prototype. Current artwork, effects, inventory and HUD are provisional. Preserve the gameplay findings while testing visual direction in a real 3D scene.

### Art direction

Use a distant overhead portrait camera as the default. Frame enough terrain to see incoming packs and branching routes. Test a hero roughly 3% of screen height with the HUD visible. Confirm legibility in motion on a phone before locking the framing.

- World 1 leads with sunlit fantasy. Warm limestone paths, turquoise sky, floating cliffs, red maple silhouettes and brass orbital arches define the landscape. A violet crescent and luminous plants in shade hint at World 2.
- World 2 develops that lunar theme with blue slate, curved roots, cool mist and glowing violet flora. Carry over the same character proportions, circular architecture and combat silhouettes.
- Use simple faceted forms selectively. Favor modular meshes, painted gradients and restrained emissive accents. Cluster detail at the margins so enemy telegraphs and autonomous weapons read clearly.

These are visual targets for the 3D trial. World names, specific landmarks and camera numbers remain provisional.

## Next playable milestone — proposed

**V113 camera and movement trial.** Start with a small Godot 3D blockout. Compare orthographic and low-perspective overhead views on a phone before choosing the camera. Move on the XZ plane, with Y for height. Test one-handed movement, enemy visibility behind scenery, attack telegraphs, weapon silhouettes and ground range indicators with the HUD visible. Keep weapon AI autonomous. Verify that a timed effect keeps ticking when the player leaves its range or the camera moves away. Choose the camera and scale before expanding the map.

Expand the 3D trial into one persistent field alongside the Training Ground. Keep a single gameplay model for both. Introduce a new world save namespace so test supplies cannot enter progression.

1. **Field combat.** One spawn point, two packs and one elite. Enemies acquire, chase, telegraph, attack and leash. Damage occurs on attacks. Test leaving a bleeding pack, taking lethal damage and respawning without resetting the map.
2. **Kill rewards.** Attribute each death once, including delayed damage. Keep player XP separate from XP for the weapon responsible for the kill. Swapping weapons must preserve both tracks. Give the first level a visible stat or mastery change.
3. **First loot loop.** Drop one real level-one armor piece and materials. Use deterministic affix types. Let the player compare, equip, salvage an unlocked duplicate and improve one item. No gold. Remove free supply buttons from the field.
4. **Persistence.** Use stable IDs, a versioned save and a recoverable backup. Verify reload after death, pickup, upgrade and a weapon swap. Avoid repeated kill rewards and duplicate pickups.
5. **Atlas pilot.** Reserve a separate global passive layer and point ledger now. After measuring time to kill, damage taken, XP pace and time to first upgrade, test a small refundable Atlas branch. Keep weapon-specific choices in Mastery.

**Exit test** — Start empty, kill a pack, gain both XP types, equip a drop, survive or respawn at the elite and reload with the same progress. Keep this loop playable with no Atlas points spent.

## Open design questions

- Find the Leech range that allows recovery without trivializing self-cost. Measure incoming damage and time below 40% HP on moving enemies.
- Recheck the largest off-type equipment penalties in live combat. Compare survival and clear time alongside DPS.
- Event equipment, additional families, advanced forging and the full Atlas remain future design topics.
