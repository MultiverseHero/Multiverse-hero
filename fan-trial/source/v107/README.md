# V107 equipment lab

Open Gear from the trial header. The training inventory contains 22 fixed samples. Select a slot or a sample to preview the next change. The two ring slots share a pool. A weapon item belongs to its matching weapon, and the two Fan modes share the same item. The other eleven slots carry across weapons. Gear OFF keeps the items in place and disables their stats. Changing equipment resets the current training fight.

The training kit is saved locally in user://training_gear_v107.cfg. This save covers the equipment slots, item levels, remaining test shards and the gear toggle. It does not save the training fight, lab profile, or weapon mastery. Browser persistence depends on site storage.

## Test data

Items start at level 1. Quality is preassigned at up to 70%. Each slot has one fixed affix. Each rank after Common adds one fixed suffix in the training catalog. The Legendary chest is a test fixture. There is no drop table in this build. Item level has a hard ceiling of 200. Test shards can be refilled. Costs and scaling are provisional. There are no live economy transactions, promotions, scrolls or salvage.

- balance.csv is the 180-scenario control without equipment. Compare to V106 using matching profile, weapon, preset and target.
- equipment.csv measures the same 36 Base cases with a fixed level-one loadout. It includes both control values and the percentage change at 30 seconds. The kit is Visor, Cuirass, Mantle, Greaves, Veil, Grips, Striders, Talisman, Ember, Tide, Sash and the matching Rare weapon. The Base profile has no simulated bonuses.
- test107.gd also checks the preview, ring replacement, switching weapons, local save, leveling and disabling equipment.

The preview runs the active weapon against one stationary boss. Item deltas are raw gear changes before caps. Compare effective stats in Stats after equipping.
