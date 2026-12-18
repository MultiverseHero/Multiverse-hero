# V112 training build

Godot 4.8. The web launcher loads fan-112-85d9d573.pck. Run the test scripts with the exported pack, for example `godot --headless --main-pack fan-trial/fan-112-85d9d573.pck -s "$PWD/fan-trial/source/v112/refund.gd"`. Use a temporary user data directory to isolate trial saves.

## Mastery

60 points per weapon configuration. All nodes cap at 1–5. Fill the previous node before entering a branch. Shorter follow-ups concentrate power. A refund below a prerequisite shows the affected nodes and returns their points after confirmation.

| Weapon | Example branch | Cost |
|---|---|---|
| Fan melee | Blade Cascade → Wider Cascade → Ice Nova | 5 + 3 + 1 |
| Fan ranged | Lightning Storm → Storm Reach → Blade Relay | 5 + 3 + 1 |
| Dual Pistols | Bullet Damage → Twin Surge → Titan Stun | 5 + 2 + 1 |
| Scythe | Army Might → Dark Haste | 5 + 2 |
| Staff | Chain Spark → Conduit → Resonance | 5 + 3 + 1 |
| Claws | Serration → Deep Cut → Evisceration | 5 + 2 + 1 |
| Claws | Blade Dance → Crimson Cyclone → Blood Hunt | 5 + 3 + 1 |

## Blood cost

Every landed Evisceration spends up to 15% maximum HP, limited to current HP above 30% maximum. Below that threshold it costs zero and keeps its full 1.25× direct hit multiplier. Enemy attacks can still kill. Eligible bleeding hits can heal 5% with Recovery or 2.5% with Expose, with a 3-second healing cooldown. Leech is separate.

## Measurements

Test112 ran in six isolated processes, one per weapon configuration. 180 gear-free control scenarios cover three presets, five stat profiles and two targets. 288 armor tests use the hybrid preset, three stages and a full set or one swap. In mix.csv, -1 is the matching set, 0–6 the swapped slot, 580 the pack and 165 the boss. Tests are deterministic samples. Base Boss preset at 30 seconds ranged from 770 DPS (Fan melee) to 1163 (Claws). Further tuning is needed.

Risk12 runs a 60-second Claws Hybrid trial at Mythic level 80. Minimum HP against the stationary boss was about 30% at zero Leech and 86% at three. Dummies do not measure incoming pressure. Validate on live enemies before locking the numbers.
