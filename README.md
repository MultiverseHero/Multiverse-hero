# Multiverse Hero

[Play V112](https://multiversehero.github.io/Multiverse-hero/fan-trial/v112.html) · [Release history](CHANGELOG.md) · [Trial source](fan-trial/source/v112/)

## Current milestone

V112 is a portrait Godot combat and gear test. The root HTML prototype is separate. Use the training build to compare six weapon configurations against a boss and a 4 × 3 pack. The player moves while weapons attack independently. Keep active effects running to expiry after the player moves away.

- Mastery has a 60-point budget, three presets and skill specializations. Each node costs 1–5 points. Follow-ups take 1–3 and final upgrades take one. Evisceration always pays its own HP cost. See [V112 mechanics and tests](fan-trial/source/v112/README.md).
- Gear has seven independent armor slots, two families and no set completion bonus. Only the relevant melee or ranged damage stat applies. Other compatible stats stay active. The V111 training save is reused. It stores equipment, locking, upgrade progress and supplies.
- Training items have fixed stat identities, 70% Resonance and neutral Craftsmanship for comparison. The 15 stages cover Common through Nexus, level 200. Upgrades use scrolls and Essence. Test refills and instant loadouts are development tools.
- Test caps include 100% crit chance, 350% bonus attack speed, 250% bonus movement speed, 60 armor penetration and 65% dodge. No general cooldown reduction. Leech heals a flat amount on eligible damage, up to four triggers per rolling 0.15 s. Balance is provisional.

## Next playable milestone — proposed

Build one persistent field beside the Training Ground. Keep a single gameplay model for both. Introduce a new world save namespace so test supplies cannot enter progression.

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
