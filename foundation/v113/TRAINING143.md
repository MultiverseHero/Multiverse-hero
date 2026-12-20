# V143 · Training Ground

Isolated entry with V142.3 combat. Run training.tscn, or use Godot 4.8 --headless -s lab_test.gd after editor import. lab_pack.gd builds sun.pck for training143.pck in a clean checkout.

Hero and weapon levels advance together in these samples. All gear is level 1. Armor presets include the Rare fan. Selecting a new level or preset replaces custom allocations. No save I/O, XP, loot, armor on targets or incoming attacks. Timings are simulation seconds. Active measures union of storm or wave lifetimes. Peak counts simultaneous instances. Zero first time means no cast.

Last six rows isolate blade count with Signature and ranks 2 and 5 of node 6. Identical seed, level, equipment and fixed target positions within each pair.

    Last   Boss · Ranged · L1 · Basic · Starter   ·   36.8 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   12 · Ranged · L1 · Basic · Starter   ·   111.1 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   Boss · Melee · L1 · Basic · Starter   ·   34.1 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   12 · Melee · L1 · Basic · Starter   ·   342.7 DPS blades=4 casts=0 first=0.0 uptime=0.0 peak=0
    Last   Boss · Ranged · L1 · Signature · Starter   ·   42.6 DPS blades=4 casts=15 first=3.8 uptime=61.6111111111111 peak=1
    Last   12 · Ranged · L1 · Signature · Starter   ·   201.3 DPS blades=4 casts=37 first=1.53333333333333 uptime=97.4722222222222 peak=2
    Last   Boss · Melee · L1 · Signature · Starter   ·   42.7 DPS blades=4 casts=16 first=2.81666666666667 uptime=12.4444444444444 peak=1
    Last   12 · Melee · L1 · Signature · Starter   ·   393.9 DPS blades=4 casts=16 first=2.81666666666667 uptime=12.4444444444444 peak=1
    Last   Boss · Ranged · L1 · Signature · Rare fan   ·   82.9 DPS blades=6 casts=23 first=2.33333333333333 uptime=95.8333333333333 peak=2
    Last   12 · Ranged · L1 · Signature · Rare fan   ·   399.0 DPS blades=6 casts=58 first=1.11666666666667 uptime=98.1666666666667 peak=3
    Last   Boss · Melee · L1 · Signature · Rare fan   ·   78.5 DPS blades=6 casts=16 first=2.71666666666667 uptime=12.4444444444444 peak=1
    Last   12 · Melee · L1 · Signature · Rare fan   ·   740.5 DPS blades=6 casts=16 first=2.71666666666667 uptime=12.4444444444444 peak=1
    Last   Boss · Ranged · L30 · AoE · Windstalker   ·   990.5 DPS blades=10 casts=22 first=2.81666666666667 uptime=91.6388888888889 peak=1
    Last   12 · Ranged · L30 · AoE · Windstalker   ·   6917.2 DPS blades=10 casts=35 first=1.81666666666667 uptime=97.0 peak=2
    Last   Boss · Melee · L30 · AoE · Windstalker   ·   606.0 DPS blades=10 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   12 · Melee · L30 · AoE · Windstalker   ·   6838.8 DPS blades=10 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   Boss · Ranged · L60 · Single · Starter   ·   988.0 DPS blades=12 casts=19 first=3.18333333333333 uptime=80.4166666666667 peak=1
    Last   12 · Ranged · L60 · Single · Starter   ·   4378.2 DPS blades=12 casts=29 first=2.21666666666667 uptime=96.3333333333333 peak=2
    Last   Boss · Melee · L60 · Single · Starter   ·   982.3 DPS blades=12 casts=21 first=2.16666666666667 uptime=16.3333333333333 peak=1
    Last   12 · Melee · L60 · Single · Starter   ·   9160.0 DPS blades=12 casts=21 first=2.16666666666667 uptime=16.3333333333333 peak=1
    Last   Boss · Ranged · L60 · Hybrid · Vanguard   ·   1170.5 DPS blades=14 casts=19 first=3.23333333333333 uptime=79.6666666666667 peak=1
    Last   12 · Ranged · L60 · Hybrid · Vanguard   ·   6029.5 DPS blades=14 casts=27 first=2.43333333333333 uptime=95.9722222222222 peak=2
    Last   Boss · Melee · L60 · Hybrid · Vanguard   ·   1714.5 DPS blades=14 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   12 · Melee · L60 · Hybrid · Vanguard   ·   17778.8 DPS blades=14 casts=22 first=2.06666666666667 uptime=17.1111111111111 peak=1
    Last   Boss · Ranged · L60 · Signature · Starter   ·   144.1 DPS blades=6 casts=22 first=2.38333333333333 uptime=93.9444444444444 peak=1
    Last   Boss · Ranged · L60 · Signature · Starter   ·   259.5 DPS blades=12 casts=15 first=4.08333333333333 uptime=61.1666666666667 peak=1
    Last   Trio · Ranged · L60 · Signature · Starter   ·   461.0 DPS blades=6 casts=56 first=1.15 uptime=98.1111111111111 peak=3
    Last   Trio · Ranged · L60 · Signature · Starter   ·   653.8 DPS blades=12 casts=22 first=2.96666666666667 uptime=92.9444444444444 peak=1
    Last   12 · Ranged · L60 · Signature · Starter   ·   669.3 DPS blades=6 casts=55 first=1.16666666666667 uptime=98.0833333333333 peak=3
    Last   12 · Ranged · L60 · Signature · Starter   ·   870.5 DPS blades=12 casts=22 first=2.9 uptime=90.7777777777778 peak=1
