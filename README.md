# PROJECT MONSTER — Desktop Pet Prototype

PROJECT MONSTER is a low-distraction desktop companion for Windows. The pet lives in a small, transparent, borderless, always-on-top window and explores by itself while the user works.

## Product direction
- Desktop pet is the primary and only main mode; this is not a traditional RPG screen.
- A compact horizontal scene shows the pet wandering, meeting ordinary creatures, auto-attacking, and collecting drops.
- Ordinary encounters never interrupt the user. They resolve automatically and show only a short-lived toast.
- Rare encounters are added to a pending queue capped at five. They never open a dialog or start a battle automatically.
- The user opens the small encounter control and explicitly selects a pending rare encounter to begin a turn-based battle.
- When the queue is full, new rare encounters are skipped while ordinary auto-combat and collection continue.
- Growth systems remain available: level, training, skills, equipment, evolution, and paper-doll appearance. They should remain secondary to desktop companionship.
- Three starter pet designs will replace the temporary placeholder after the user supplies the artwork.

## Current prototype
- Transparent desktop-style viewport configured at 800×260, borderless and always on top.
- Minimal floating ground, autonomous pet movement, tap/pat response, and temporary placeholder pet drawing.
- Ordinary creatures auto-resolve into EXP and material drops.
- Rare encounter queue: maximum five, manually opened and manually selected.
- Manual rare battle panel with attack and completion controls; Escape pauses/closes the battle panel.
- JSON save to `user://project_monster_save.json` every 20 seconds, including EXP, level, materials, and pending rare encounters.

## Run
Open this folder in Godot 4.5+ and run `scenes/main.tscn`.

## Controls
- Click the pet to give it a pat.
- Click the compact `遭遇 n/5` control to open or close pending rare encounters.
- Select a pending rare encounter to begin it.
- Click `攻擊` or press Space during a rare battle.
- Click `完成` or press Enter after victory.
- Escape closes the current overlay without discarding an active rare encounter.

## Project structure
- `scripts/main.gd`: desktop companion loop, low-interruption feedback, encounter queue, manual battle, save flow.
- `scripts/pet_controller.gd`: placeholder pet movement and reactions; to be replaced/adapted to the three supplied designs.
- `scripts/monster_data.gd`: ordinary and rare creature data.
- `scripts/encounter_queue.gd`: five-entry pending rare encounter queue.
- `scripts/save_manager.gd`: JSON save/load.

## Deprecated direction
The previous v0.2 RPG-style full-screen forest, resource HUD, minimap, action bar, and always-visible encounter panel are deprecated and are not part of the product direction.

## Automated tests
```bash
godot --headless --path . --script res://tests/run_tests.gd
```
