# V144 · Lightning Storm cadence

The same blade + pass identifier can earn credit only once. First approach and repeat-target loops count fully. Short target changes are weighted by their nominal leg duration relative to the 0.869 s loop. This uses pre-tempo time, so attack speed still helps. Threshold = 18 + 3 per blade beyond four. No cooldown. Storm Shelter retains its V143 progression on a separate meter.

The purple portal west of the gate spawn runs dojo.gd from a separate copy of the equipped fan and player loadout. No practice progress is saved. The standalone lab is a QA fixture only.

Same V143 training seed and fixed 60 s window. Last nine rows isolate blade count at level 60 (node ranks 0, 2, 5). The additional overlap test triggers two storms 0.5 s apart, checks separate anchors, pulse counts, expiry and meter invariance.

    Last   Boss · Ranged · L1 · Basic · Starter   ·   36.8 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   12 · Ranged · L1 · Basic · Starter   ·   111.1 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   Boss · Melee · L1 · Basic · Starter   ·   34.1 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   12 · Melee · L1 · Basic · Starter   ·   342.7 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   Boss · Ranged · L1 · Signature · Starter   ·   42.6 DPS blades=4 casts=15 first=3.8 uptime=61.6111111111111 peak=1
    Last   12 · Ranged · L1 · Signature · Starter   ·   144.7 DPS blades=4 casts=14 first=3.45 uptime=59.8888888888889 peak=1
    Last   Boss · Melee · L1 · Signature · Starter   ·   42.7 DPS blades=4 casts=16 first=2.81666666666667 uptime=12.4444444444444 peak=1
    Last   12 · Melee · L1 · Signature · Starter   ·   393.9 DPS blades=4 casts=16 first=2.81666666666667 uptime=12.4444444444444 peak=1
    Last   Boss · Ranged · L1 · Signature · Rare fan   ·   80.0 DPS blades=6 casts=17 first=3.16666666666667 uptime=72.4444444444444 peak=1
    Last   12 · Ranged · L1 · Signature · Rare fan   ·   276.4 DPS blades=6 casts=17 first=3.05 uptime=71.3055555555556 peak=1
    Last   Boss · Melee · L1 · Signature · Rare fan   ·   78.5 DPS blades=6 casts=16 first=2.71666666666667 uptime=12.4444444444444 peak=1
    Last   12 · Melee · L1 · Signature · Rare fan   ·   740.5 DPS blades=6 casts=16 first=2.71666666666667 uptime=12.4444444444444 peak=1
    Last   Boss · Ranged · L30 · AoE · Windstalker   ·   1034.4 DPS blades=10 casts=26 first=2.38333333333333 uptime=96.0555555555556 peak=2
    Last   12 · Ranged · L30 · AoE · Windstalker   ·   6404.1 DPS blades=10 casts=25 first=2.1 uptime=96.5 peak=2
    Last   Boss · Melee · L30 · AoE · Windstalker   ·   606.0 DPS blades=10 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   12 · Melee · L30 · AoE · Windstalker   ·   6838.8 DPS blades=10 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   Boss · Ranged · L60 · Single · Starter   ·   1029.8 DPS blades=12 casts=25 first=2.53333333333333 uptime=95.8055555555556 peak=2
    Last   12 · Ranged · L60 · Single · Starter   ·   4152.4 DPS blades=12 casts=25 first=2.18333333333333 uptime=96.0833333333333 peak=2
    Last   Boss · Melee · L60 · Single · Starter   ·   982.3 DPS blades=12 casts=21 first=2.16666666666667 uptime=16.3333333333333 peak=1
    Last   12 · Melee · L60 · Single · Starter   ·   9160.0 DPS blades=12 casts=21 first=2.16666666666667 uptime=16.3333333333333 peak=1
    Last   Boss · Ranged · L60 · Hybrid · Vanguard   ·   1230.3 DPS blades=14 casts=26 first=2.43333333333333 uptime=95.9722222222222 peak=2
    Last   12 · Ranged · L60 · Hybrid · Vanguard   ·   5952.6 DPS blades=14 casts=25 first=2.18333333333333 uptime=96.3888888888889 peak=2
    Last   Boss · Melee · L60 · Hybrid · Vanguard   ·   1714.5 DPS blades=14 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   12 · Melee · L60 · Hybrid · Vanguard   ·   17778.8 DPS blades=14 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   Boss · Ranged · L60 · Signature · Starter   ·   96.3 DPS blades=4 casts=15 first=3.8 uptime=61.6111111111111 peak=1
    Last   Boss · Ranged · L60 · Signature · Starter   ·   139.0 DPS blades=6 casts=17 first=3.25 uptime=69.7222222222222 peak=1
    Last   Boss · Ranged · L60 · Signature · Starter   ·   263.5 DPS blades=12 casts=19 first=3.25 uptime=79.6388888888889 peak=1
    Last   Trio · Ranged · L60 · Signature · Starter   ·   237.4 DPS blades=4 casts=15 first=3.55 uptime=60.0 peak=1
    Last   Trio · Ranged · L60 · Signature · Starter   ·   342.7 DPS blades=6 casts=16 first=3.31666666666667 uptime=68.4444444444444 peak=1
    Last   Trio · Ranged · L60 · Signature · Starter   ·   657.5 DPS blades=12 casts=19 first=2.91666666666667 uptime=78.1666666666667 peak=1
    Last   12 · Ranged · L60 · Signature · Starter   ·   328.3 DPS blades=4 casts=14 first=3.45 uptime=59.8888888888889 peak=1
    Last   12 · Ranged · L60 · Signature · Starter   ·   467.4 DPS blades=6 casts=16 first=3.2 uptime=68.4444444444444 peak=1
    Last   12 · Ranged · L60 · Signature · Starter   ·   848.4 DPS blades=12 casts=19 first=2.86666666666667 uptime=77.6111111111111 peak=1

## V144.1

Only practice_pack.gd ships the portal. It substitutes practice_world.gd for sanctuary.gd and uses a separate save namespace. Build pack.gd for normal play. Run portal_test.gd with an empty user data directory. For balancing, stationary tests only measure trigger rates and controlled damage. Check moving combat in the normal world separately.
