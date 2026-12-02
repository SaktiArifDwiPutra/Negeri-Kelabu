# Changelog

All notable changes to **Negeri Kelabu** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).  
Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §8, historical entries must never be fabricated or silently rewritten.

---

## [Unreleased]

### Added (GOAL 03 — Camera Follow & Pixel-Snap System — `VERIFIED` / `COMPLETED`)
- **2026-12-02:** Implemented physics-synchronized MC camera follow with integer world-pixel snapping and configurable bounds:
  - Created `scripts/player_camera.gd` (`class_name PlayerCamera`) with exponential smoothing, settle threshold, `.round()` pixel snapping, and `set_bounds(Rect2i)` / `clear_bounds()`.
  - Added `Camera2D` child node (`process_callback = Physics`) to `scenes/player.tscn` while keeping `project.godot` untouched.
  - Added [`features/GOAL-003-CAMERA-FOLLOW-SYSTEM.md`](features/GOAL-003-CAMERA-FOLLOW-SYSTEM.md).

### Changed (GOAL 02 — MC Movement & Boundary Collision System — `VERIFIED` / `COMPLETED`)
- **2026-12-02:** Refactored MC movement, collision, and group detection:
  - Added `"player"` group, `motion_mode = 1` (`MOTION_MODE_FLOATING`), and `collision_mask = 17` (Layer 1 World + Layer 5 NPCs) in `scenes/player.tscn`.
  - Refactored `scripts/player.gd` with `class_name Player`, typed GDScript 2.0, `@export var move_speed: float = 100.0`, jitter-free diagonal facing logic, and removed `func player(): pass`.
  - Updated `scripts/apple_tree.gd` player detection to `body.is_in_group("player")`.
  - Added [`features/GOAL-002-MC-MOVEMENT-SYSTEM.md`](features/GOAL-002-MC-MOVEMENT-SYSTEM.md).

### Changed (GOAL 01 — MC Character Visual & Scene Refinement — `VERIFIED` / `COMPLETED`)
- **2026-12-02:** Refined `scenes/player.tscn` via Godot MCP editor tools:
  - Updated `AnimatedSprite2D.scale` from `Vector2(0.54958695, 0.5157208)` to uniform `Vector2(0.5, 0.5)`.
  - Standardized `idle b` animation speed from `5.0` to `6.0` to match `idle f/l/r` and `walk f/b/l/r`.
  - Verified `CollisionShape2D` alignment at MC's feet and preserved `Inv_UI` and empty `run` animations untouched.
  - Added [`features/GOAL-001-MC-CHARACTER-REFINEMENT.md`](features/GOAL-001-MC-CHARACTER-REFINEMENT.md).

### Documentation
- **2026-12-02:** Initialized structured documentation hierarchy under `docs/` from [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md), [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md), and a read-only inspection of the repository:
  - [`../project/PROJECT_OVERVIEW.md`](../project/PROJECT_OVERVIEW.md)
  - [`../project/GAME_DESIGN_DOCUMENT.md`](../project/GAME_DESIGN_DOCUMENT.md)
  - [`../project/GAME_FEATURES.md`](../project/GAME_FEATURES.md)
  - [`../project/DEVELOPMENT_ROADMAP.md`](../project/DEVELOPMENT_ROADMAP.md)
  - [`../design/ART_DIRECTION.md`](../design/ART_DIRECTION.md)
  - [`../design/WORLD_DESIGN.md`](../design/WORLD_DESIGN.md)
  - [`../design/UI_UX_GUIDELINES.md`](../design/UI_UX_GUIDELINES.md)
  - [`../technical/GAME_ARCHITECTURE.md`](../technical/GAME_ARCHITECTURE.md)
  - [`../technical/CODING_STANDARDS.md`](../technical/CODING_STANDARDS.md)
  - Created `docs/development/features/` directory for future per-feature technical docs.

### Existing Repository Baseline (Observed at Governance Setup — Unversioned Pre-Changelog State)
- Existing prototype files inspected (not newly implemented in this entry):
  - `project.godot` (Godot 4.7, `gl_compatibility`, `godot_mcp` plugin enabled, no autoloads).
  - `scenes/world.tscn` (main scene with `TileMap`, `player`, `NPC1`, `apple_tree`).
  - `scripts/player.gd`, `scripts/NPC1.gd`, `scripts/apple_tree.gd`, `scripts/apple_collectable.gd`.
  - `dialogues/dialogue.tscn`, `dialogues/dialogueNPC.gd`, `scenes/npc_dialogue.gd`, `dialogues/json/npc_chats.json`.
  - `inventory/` (`inventory.gd`, `inventoy_item.gd`, `inv_ui.gd`, `inv_ui.tscn`, `inv_ui_slot.gd`, `inv_ui_slot.tscn`, `playerinv.tres`, `items/apple.tres`, `items/wood.tres`).
  - Duplicate prototype scene/script `scenes/static_body_2d.tscn` & `scenes/static_body_2d.gd`.

