# Bladed Fan Trial

Open this directory in Godot 4.8. Run the project to play in portrait mode. Choose an encounter and weapon style, then press Start. Drag in the arena or use the arrow keys. Reset ends the current attempt and lets you select another style. The Mastery Effect selector updates the displayed skill damage as you change it.

- **Melee** activates learned Glacial Cascade every fourth sweep. Cascade Split sends five shards in nearest-first rounds to up to five living targets within the 220-unit player detection circle, ignoring basic attack focus and enemy type. Each ray pierces to 245 units. Each carries 25% of base damage and rolls critical independently. Freeze rolls once per target. A lone enemy receives all five.
- **Ranged** uses independent blades which prefer to change targets within range. Choose 3, 6, or 12 active blades. An anchored Lightning Storm costs 18 blade strikes through six active blades. Each active blade above six adds two required strikes, up to 30. The storm radius is 56 units. Each storm lasts three seconds and strikes everyone inside at 0, 0.75, 1.5 and 2.25 seconds, even after the hero leaves.
- **Monster Pack**, **Boss**, and **Boss + Minions** use fixed encounters so runs can be compared.

V60 starts at 60 unspent points. Ice Nova and Frost Fang have individual style slots paired with Arc Relay and Skyfall. Active ranks follow style changes. Only learned skills trigger. Nova applies Brittle for 2s around the struck target. Frost Fang prioritizes frozen or Brittle enemies, shattering them for splash damage. Split shares flat bonuses across the five rays.

For the Web export, install the official 4.8 export templates and export the Web preset. Serve the output directory over HTTP.

Run the combat checks from this directory.

```sh
godot --headless --path . --script res://combat_test.gd
```

