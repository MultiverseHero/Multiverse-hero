# V106 training baseline

No equipment or Atlas was equipped. Each build uses 60 Mastery points. Base adds no lab bonuses. Early, Mid, End and Max are simulated bonuses, not progression or drop targets. Max is a limit test.

The Godot test selects six weapon modes, three presets, five profiles and two stationary target layouts, recording 5-second and 30-second DPS from the same fight. The boss has 30 armor. The 12 dummies have zero armor. Damage to the group is summed. Neither encounter measures survival, pursuit, movement or kill speed.

- balance.csv contains all 180 measurements.
- comparison.csv reports the gap as 100 × (highest DPS / lowest DPS − 1). Best preset takes each mode's best result for that target, profile and window. Hybrid uses one unchanged preset against both layouts. The other rows hold the named preset fixed.
- test106.gd runs the matrix. Run it against the corresponding Godot pack using Godot 4.8 in headless mode.

When equipment, Atlas or another source of power is introduced, replay this control with the new source disabled. Check deltas by matching weapon, preset, profile, target and window. Then repeat with only the new source enabled. Avoid counting real gear and its simulated equivalent twice. Compare combined builds separately to identify interactions.
