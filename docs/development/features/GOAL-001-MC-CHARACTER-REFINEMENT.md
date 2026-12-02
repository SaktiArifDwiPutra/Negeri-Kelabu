# GOAL-001 — MC Character Visual & Scene Refinement

**Goal ID:** `GOAL 01`  
**Completion Status:** `VERIFIED` / `COMPLETED` (Approved by project owner on 2026-12-02)  
**Feature Condition:** `POLISH`

---

## 1. Goal Objective

Refine the Main Character (`res://scenes/player.tscn`) visual presentation, animation speed consistency, and collider alignment using the existing chibi pixel-art assets—preserving `Inv_UI` and empty `run` placeholders untouched per approved scope.

---

## 2. Implementation Summary

All scene modifications were performed via Godot MCP live editor tools (`godot_node_set`, `godot_anim_frames`, `godot_scene_save`) against Godot `4.7.stable.official.5b4e0cb0f`:
- Set `AnimatedSprite2D.scale` from non-uniform `Vector2(0.54958695, 0.5157208)` to uniform `Vector2(0.5, 0.5)` (preserving original aspect ratio on `92x92` sprite frames).
- Standardized `idle b` animation speed from `5.0` to `6.0`, matching `idle f`, `idle l`, `idle r`, and `walk f/b/l/r`.
- Verified `CollisionShape2D` (`CapsuleShape2D`, `radius = 5`, `height = 10`, `position = Vector2(0, 0)`) against `AnimatedSprite2D` (`position = Vector2(0, -8)`): source pixels span `X = 35..55`, `Y = 23..67` inside `92x92`, placing feet at local `y = +2.5` cleanly within the bottom half of the capsule (`y = -5..+5`). No collider shift was needed.
- Preserved `Inv_UI` inside `player.tscn` and preserved the four empty `run b/f/l/r` animations untouched as instructed.

---

## 3. Files Modified

- [`scenes/player.tscn`](../../../scenes/player.tscn) (`AnimatedSprite2D.scale` and `idle b` FPS only)
- [`docs/project/DEVELOPMENT_ROADMAP.md`](../../project/DEVELOPMENT_ROADMAP.md) (updated GOAL 01 status)
- [`docs/development/CHANGELOG.md`](../CHANGELOG.md) (recorded GOAL 01 changes)

---

## 4. Technical Decisions

- **`Vector2(0.5, 0.5)` Initial Scale:** Eliminates the horizontal/vertical pixel-ratio distortion while keeping the MC proportional to `32x32` world tiles and existing prototype nodes (`NPC1`, `apple_tree`), pending final visual review against upcoming district tiles.
- **Collider Kept at Origin `(0, 0)`:** Keeps the character's world origin centered on the feet/lower-body collider rather than introducing an arbitrary collider offset.

---

## 5. Testing Results

Tested in Godot 4.7 via `godot_run_start` (`mode: "editor"`, `scene: "main"` → `res://scenes/world.tscn`):
- **Error Output (`godot_run_output`, `level: "error"`):** `error_count: 0`, `warning_count: 0`.
- **Visual Inspection (`godot_game_screenshot`):** MC renders crisply at `Vector2(0.5, 0.5)` with balanced proportions alongside `NPC1` and `apple_tree`; `editor_2d` view confirms `CollisionShape2D` sits accurately around the feet.
- **Runtime Node & Input Checks (`godot_game_input` + `godot_game_get`):**
  - `player/AnimatedSprite2D.scale` confirmed `Vector2(0.5, 0.5)`.
  - Verified `walk f` (`is_playing(): true`), `idle f`, `idle b`, `walk r`, and `idle l` transitions during directional inputs.
  - Verified `i` action still toggles `player/Inv_UI` (`visible: true`, `is_open: true`).
- *Note:* `godot_run_start` with `mode: "process"` could not run because `GODOT_PATH` is not configured (`GODOT_NOT_FOUND`), so tests ran via `mode: "editor"` on the live connected Godot 4.7 editor.

---

## 6. Screenshots / Recording References

- Runtime and 2D editor visual inspections were captured during this session via `godot_game_screenshot` (`source: "game"` and `source: "editor_2d"`).
- No OBS MCP recording was started (none authorized for this task).

---

## 7. Known Limitations

- `Inv_UI` remains embedded inside `player.tscn` (moves with player/screen space until future UI goal).
- Empty `run b/f/l/r` animations remain in `SpriteFrames` (not triggered by `scripts/player.gd`).
- MC sprite assets still reside under `arts/characters/NPC/` (out of scope for GOAL 01).
- Because `world.tscn` has no `Camera2D` yet (deferred to GOAL 03), sustained directional walking can move the player off-screen.

