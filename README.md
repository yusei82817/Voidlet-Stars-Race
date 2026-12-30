# Voidlet Stars Race

A kart-racing game project built with Godot 4.

## Fixed race rules

- Every race is exactly **3 laps**.
- Lap count is a global rule in `scripts/race/race_rules.gd`; it is not configurable per course.
- Checkpoints must be passed in ascending order, from index `0` through `checkpoint_count - 1`.
- A lap advances only after the final checkpoint in that sequence.
- A racer finishes only after completing the final checkpoint of lap 3.
- A finished racer cannot advance again.

## Race system

| Script | Responsibility |
| --- | --- |
| `scripts/race/race_rules.gd` | Shared fixed rules, including the 3-lap constant |
| `scripts/race/race_progress.gd` | Per-racer lap and checkpoint validation |
| `scripts/race/race_checkpoint.gd` | Detects kart checkpoint crossings and forwards them to progress |
| `scripts/race/race_manager.gd` | Countdown, race state, elapsed time, finish order, and ranking |
| `scripts/kart/kart_controller.gd` | Arcade kart movement and drift |
| `scripts/items/item_inventory.gd` | One-slot item inventory |

## Scene integration

1. Add a `RaceProgress` node as a **direct child** of every kart's `KartController` node.
2. Set `RaceProgress.checkpoint_count` to the number of checkpoints on the course.
3. Add one `RaceCheckpoint` Area3D for each checkpoint. Assign unique, sequential indices starting at `0`.
4. Ensure each checkpoint has a collision shape and collision masks that detect kart bodies.
5. Register every kart with `RaceManager.register_racer(kart)` before calling `start_race()`.
6. Connect UI to `countdown_changed`, `lap_changed`, `race_started`, and `race_finished` as needed.

The race manager registers the progress component found directly under each kart. The checkpoint forwards valid kart crossings to that component. Out-of-order, repeated, and out-of-range checkpoint indices do not advance progress.

## Input actions

The kart controller currently expects these Godot Input Map actions:

- `accelerate`
- `brake`
- `steer_left`
- `steer_right`
- `drift`

Input Map bindings and the project scene setup must be configured in the Godot project before running the game.

## Validation status

The scripts have been committed to the repository. Runtime validation in the Godot editor is still required after the project configuration and scenes are present.
