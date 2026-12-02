# GOAL-002 — MC Movement & Boundary Collision System

**Goal ID:** `GOAL 02`  
**Completion Status:** `VERIFIED` / `COMPLETED` (Approved by project owner on 2026-12-02)  
**Feature Condition:** `REFACTOR`

---

## 1. Goal Objective

Refactor Main Character movement and physics collision configuration for responsive 8-direction top-down movement, normalized diagonal speed, stable 4-way facing animations, and group-based player identification—removing the dummy `func player(): pass` method.

---

## 2. Implementation Summary

- **[`scenes/player.tscn`](../../../scenes/player.tscn)** (via Godot MCP editor tools):
  - Added root `CharacterBody2D` (`player`) to group `"player"`.
  - Set `motion_mode = 1` (`CharacterBody2D.MOTION_MODE_FLOATING`) for smooth 2D top-down sliding.
  - Configured `collision_layer = 2` (Layer 2: Player) and `collision_mask = 17` (Layer 1: World + Layer 5: NPCs, excluding self-layer 2), verified against `NPC1` (`collision_layer = 16`, `collision_mask = 2`) and `apple_tree/pickable_area` (`collision_mask = 3`).
- **[`scripts/player.gd`](../../../scripts/player.gd)**:
  - Added `class_name Player` and typed GDScript 2.0 signatures (`@export var move_speed: float = 100.0`, `var last_direction: String = "f"`, `_physics_process(_delta: float) -> void`, `update_animation(direction: Vector2) -> void`).
  - Removed `func player(): pass`.
  - Refined `update_animation()` tie-breaking on equal diagonals (`is_zero_approx(abs_x - abs_y)`) to preserve current horizontal vs. vertical facing without animation jitter.
- **[`scripts/apple_tree.gd`](../../../scripts/apple_tree.gd)**:
  - Updated `_on_pickable_area_body_entered` and `_on_pickable_area_body_exited` from `body.has_method("player")` to `body.is_in_group("player")`.

---

## 3. Files Modified

- [`scenes/player.tscn`](../../../scenes/player.tscn)
- [`scripts/player.gd`](../../../scripts/player.gd)
- [`scripts/apple_tree.gd`](../../../scripts/apple_tree.gd)
- [`docs/project/DEVELOPMENT_ROADMAP.md`](../../project/DEVELOPMENT_ROADMAP.md)
- [`docs/development/CHANGELOG.md`](../CHANGELOG.md)

---

## 4. Technical Decisions

- **`MOTION_MODE_FLOATING` (`motion_mode = 1`):** Replaces Godot's default `MOTION_MODE_GROUNDED` (`0`) so 2D top-down wall/NPC collisions slide along all edges rather than treating horizontal edges as platformer floors/ceilings.
- **`collision_mask = 17` (Bits 1 + 5):** Matches the project's actual obstacle/entity layers (Layer 1 World + Layer 5 `NPC1`) without self-masking Layer 2.
- **Horizontal/Vertical Tie-Breaking on Equal Diagonals:** Preserves `"l"`/`"r"` when `|x| == |y|` if the character was already facing horizontally, avoiding abrupt vertical flips on diagonal input.

---

## 5. Testing Results

Validated via `godot_script_validate` (both `player.gd` and `apple_tree.gd` valid, 0 errors) and live runtime testing in Godot `4.7.stable.official.5b4e0cb0f` (`godot_run_start`, `mode: "editor"`, `scene: "main"`):
- **Error Output (`godot_run_output`):** `error_count: 0`, `warning_count: 0`.
- **Cardinal & Diagonal Speed Normalization (`godot_game_input` + `godot_game_get`):**
  - Cardinal `move_right` (~11 frames): `176.0 -> 194.33` px (`+18.33` px ≈ `100.0` px/s).
  - Diagonal `move_left + move_down` (~31 frames): `(194.33, 89.0) -> (157.79, 125.60)` (`dx = -36.54`, `dy = +36.60`, total distance `51.72` px ≈ `100.0` px/s normalized).
  - Executed all 8 movement directions (`up/down/left/right` + 4 diagonals) cleanly.
- **Animation Stability:** Confirmed `idle r`, `idle l` (stable across `"r"` → `move_left + move_down`), `idle b`, and `walk f` transitions.
- **Collision & Apple Tree Verification:**
  - Verified `NPC1` (`collision_layer = 16`) physics slide (`y` deflected `125.60 -> 127.06` when brushing past `NPC1`).
  - Verified `apple_tree.player_in_area` toggled `false -> true -> false` via `"player"` group, and pressing `e` triggered apple drop (`"0 +1 apples"` printed).

---

## 6. Recording Reference

- **OBS Raw Recording:** `C:/Users/sakti/Videos/2026-12-02 14-03-30.mkv` (unmodified raw footage covering coding, validation, and runtime testing).

---

## 7. Known Limitations

- `scenes/world.tscn` currently defines no physics collision shapes on its legacy `TileMap` tiles, and `godot_game_eval` is disabled (`--allow-eval` off), so solid Layer 1 world-wall sliding will be tested directly against painted `TileMapLayer` walls in **GOAL 04 — Starter Town World Blockout**.
- `scenes/npc_dialogue.gd` still uses `body.name == "player"` (intentionally left untouched until **GOAL 05**).

