# Bladed Fan Trial

Open this directory in Godot 4.5.1. Run the project to play in portrait mode. Choose an encounter and weapon style, then press Start. Drag in the arena or use the arrow keys. Reset ends the current attempt and lets you select another style. The Mastery Effect selector updates the displayed skill damage as you change it.

- **Melee** activates Glacial Cascade every fourth sweep. Enable Cascade Split to fan out against a pack or converge against the primary boss for double skill damage.
- **Ranged** uses independent blades which prefer to change targets within range. Choose 3, 6, or 12 active blades. Every 18 blade strikes starts an anchored Lightning Storm.
- **Monster Pack**, **Boss**, and **Boss + Minions** use fixed encounters so runs can be compared.

This prototype gives access to the core abilities immediately. The full Mastery tree, character progression, and production combat and loot integration belong to later work. Skill damage, timing, and the Storm boss multiplier are working values for playtesting.

For the Web export, install the official 4.5.1 export templates and export the Web preset. Serve the output directory over HTTP.

Run the combat checks from this directory.

```sh
godot --headless --path . --script res://combat_test.gd
```
