# PROJECT MONSTER

PROJECT MONSTER is a low-distraction Windows desktop monster companion built with Godot 4.

## Adopted direction

[正式遊戲開發計劃書 v1.2](docs/PROJECT_PLAN_v1.2.md) is the source of truth. The desktop pet is the primary mode; horizontal exploration and optional queued turn-based rare encounters are planned for later milestones.

## Current milestone: v0.2

- Godot 4.7, Compatibility renderer, transparent borderless always-on-top 800×260 horizontal canvas.
- MON-001 sits on the right. The functional tabs are below the pet.
- Clicking a tab expands its content into the left half; clicking it again collapses the page.
- Status shows hunger, mood, energy, affinity, and health. Other tabs are future feature entry points.
- Petting raises mood and affinity. Save version 2 persists monster data and window position.
- User confirmed desktop click-through, pet dragging, cross-monitor movement, position restoration, and DPI behavior before the tab UI update.

## Run

Open the project in Godot 4.x and run `scenes/main.tscn`.
