# Spectral Fan encounter playtest
[Open](https://multiversehero.github.io/Multiverse-hero/fan-trial/spectral.html)

Twelve autonomous blades. Ranged, projectile, spectral and pierce tags. Dock, launch on nearest eligible target, swept hits once per enemy per flight, return without damage, recover. Prototype tuning only (10 flat damage per outbound hit, 110 enemy HP, 3.55 detection radius). V toggles blade visibility for inspection only. Enemy attacks count hits without player HP loss. No XP, inventory or save writes. V112 remains independent.

Guards alternate roaming with pauses, notice at 2.85 and disengage beyond 8.5 from home or outside the courtyard. Fallen guards respawn after 14 seconds if the player is over 3 units from home.

Climb uses staggered wall contacts and procedural elbow and knee bends. The grip test samples a planted hand in world coordinates. Physical mobile and flicker investigation remain outstanding.

## Compact fan and edge correction
[Play](https://multiversehero.github.io/Multiverse-hero/fan-trial/spectral-compact.html)

Docked arc reduced from 154 to 86 degrees. Launch origins follow the new formation. Attack cadence, speed, targeting and damage parameters unchanged. Contact targets stay inside arm reach. Arm segment lengths checked across both sides of a climb.

The previous radius projection returned invalid terrain in 812 of 4096 sampled directions. Project slightly inside, validate again and reject invalid movement. All sampled directions and additional bridge, terrace and cliff edge probes passed in run 50317800727. This is directional coverage, not a gameplay fall probability.

## Ivory silhouette
[Play current preview](https://multiversehero.github.io/Multiverse-hero/fan-trial/ivory.html)

Use the pointed ivory hood with a dark inset, narrow shoulders, flared short robe, brown gloves and red side scarf. Keep shoulder width and limb lengths consistent through climbing. Browser crop from run 50318912246 at gameplay zoom.

![Ivory figure](ivory.jpg)
