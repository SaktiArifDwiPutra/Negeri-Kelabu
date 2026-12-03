# GOAL-005 — Object Interaction System

**Goal ID:** `GOAL 05`  
**Completion Status:** `VERIFIED / COMPLETED`  
**Feature Condition:** `REFACTOR`

---

## 1. Goal Objective

Implement a unified, reusable interaction system allowing the Main Character (MC) to detect nearby interactables, display a minimal world-space prompt (`[E] ...`) above the single closest valid target, and trigger interactions cleanly via a standardized `interact` input action (`E`).

---

## 2. Implementation Summary

### A. Unified Input Action (`project.godot`)
- Added the `interact` input action bound exclusively to `E` (`deadzone = 0.2`) and removed the legacy standalone `"e"` action.
- Preserved `ui_accept` (`Enter` / `Space` / Left Click) exclusively for dialogue progression (`dialogues/dialogueNPC.gd`) and UI navigation.

### B. Reusable `Interactable` Component ([`scripts/interactable.gd`](../../../scripts/interactable.gd))
- Implemented `class_name Interactable extends Area2D` isolated on physics layer 6 (`collision_layer = 32`, `collision_mask = 0`, `monitorable = true`).
- Configurable properties: `prompt_text`, `enabled`, `interaction_priority`, and `prompt_offset`.
- Supports dynamic runtime gating via `availability_check: Callable`, emits `interacted(actor: Node2D)`, and exposes `can_interact()`, `get_prompt_text()`, and `get_prompt_global_position()`.

### C. `InteractionDetector` & World-Space Prompt ([`scripts/interaction_detector.gd`](../../../scripts/interaction_detector.gd), [`scenes/player.tscn`](../../../scenes/player.tscn))
- Attached `InteractionDetector` (`Area2D`, `collision_mask = 32`, `CircleShape2D` radius `12.0` at `(0, -4)`) and `InteractionPrompt` (`NinePatchRect` using `arts/dialogue_box.png` + `Label` at `font_size = 8`, `top_level = true`, `z_index = 100`) to `scenes/player.tscn`.
- Evaluates overlapping `Interactable` candidates every physics frame:
  - Selects **only one** valid target (closest valid candidate in world pixels).
  - Applies `interaction_priority` strictly as a tie-breaker when distances are equal or within `EQUAL_DISTANCE_EPSILON = 4.0` px.
  - Applies `SWITCH_HYSTERESIS = 4.0` px to prevent unstable prompt flickering when moving near overlapping targets.
  - Automatically hides the prompt when no valid target is in range or while `get_tree().paused` is `true` (e.g., during active dialogue).
  - Integer-pixel-snaps the prompt's world `global_position` centered above `target.get_prompt_global_position()`.
- Consumes `interact` via `_unhandled_input` (`get_viewport().set_input_as_handled()`) and triggers `target.interact(_actor)`.

### D. Existing Target Integrations
- **`NPC1` ([`scenes/NPC1.tscn`](../../../scenes/NPC1.tscn), [`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd)):** Refactored `NPC1/Area2D` onto `Interactable` (`prompt_text = "Talk"`, `prompt_offset = Vector2(0, -26)` centered on `NPC1`, `collision_layer = 32`), gating availability with `not dialogue.d_active` so pressing `E` cannot restart dialogue while active or during the `0.4s` close cooldown.
- **`apple_tree` ([`scenes/apple_tree.tscn`](../../../scenes/apple_tree.tscn), [`scripts/apple_tree.gd`](../../../scripts/apple_tree.gd)):** Refactored `pickable_area` onto `Interactable` (`prompt_text = "Pick Apple"`, `prompt_offset = Vector2(0, -26)`, `collision_layer = 32`), gating availability dynamically with `state == "apples"` and disconnecting legacy `body_entered`/`body_exited` connections.

---

## 3. Files Created / Modified
- `project.godot` — Replaced `"e"` action with unified `"interact"` (`E`).
- `scripts/interactable.gd` (+ `.uid`) — New reusable `Interactable` `Area2D` base component.
- `scripts/interaction_detector.gd` — New detector, arbitration/hysteresis selector, and floating prompt controller.
- `scenes/player.tscn` — Added `InteractionDetector`, `CollisionShape2D`, `InteractionPrompt`, and `Label`.
- `scenes/npc_dialogue.gd` & `scenes/NPC1.tscn` — Integrated `NPC1/Area2D` as `Interactable` (`[E] Talk`).
- `scripts/apple_tree.gd` & `scenes/apple_tree.tscn` — Integrated `pickable_area` as `Interactable` (`[E] Pick Apple`), preserving apple drop and respawn cycle.

---

## 4. Technical Decisions
- **Physics Layer Isolation:** Placing `Interactable`s on bit 6 (`32`) prevents interaction scans from colliding with world walls (`1`), player body (`2`), or NPC bodies (`16`).
- **`interaction_priority` Naming:** Named `interaction_priority` instead of `priority` to avoid shadowing `Area2D.priority`.
- **`_unhandled_input` + `set_input_as_handled()`:** Prevents a single `E` press from double-firing or interfering with paused UI states.

---

## 5. Runtime Testing Results (`godot_run_start`, `mode: "editor"`)
- **Console Errors (`godot_run_output`):** `error_count: 0`, `warning_count: 0`.
- **No Target at Spawn:** `InteractionPrompt.visible` confirmed `false`.
- **NPC1 Interaction & Dialogue Flow:** Approaching `NPC1` displayed `[E] Talk` (`size = Vector2(38, 16)`); pressing `E` opened `NPC1/dialogue` (`d_active = true`, line `"Haiii antek antek asingg"`) and hid `InteractionPrompt`; pressing `E` again while paused did not advance/restart dialogue; pressing `ui_accept` advanced all 3 lines cleanly; `[E] Talk` restored after the `0.4s` cooldown and hid immediately upon leaving range.
- **Apple Tree Availability & Collection:** `[E] Pick Apple` appeared only when `state == "apples"`; pressing `E` switched `state` to `"no apples"`, spawned `apple_collectable`, and immediately hid `InteractionPrompt`.
- **Overlapping Targets, Tie-Breaker & Hysteresis:** Positioned `NPC1` (`(828, 168)`) overlapping `apple_tree` (`(816, 144)`):
  - Closer to `apple_tree` (`(816, 154)`) selected `[E] Pick Apple` and triggered only `apple_tree` (`NPC1/dialogue.d_active` remained `false`).
  - Closer to `NPC1` (`(828, 166)`) selected `[E] Talk`.
  - Moving `0.9px` past midpoint (`(821, 156)`) retained `NPC1/Area2D` without flickering (`SWITCH_HYSTERESIS = 4.0`).
  - At equal midpoint (`(822, 156)`), setting `apple_tree/pickable_area.interaction_priority = 1` over `0` broke the tie cleanly to `[E] Pick Apple`.

---

## 6. Known Limitations
- `godot_project_validate` reports that `scenes/npc_dialogue.gd` (`extends Interactable`) and missing `.uid` sidecar for `interaction_detector.gd` refresh global `class_name` metadata only upon editor restart/scan; runtime execution and all tested scenes run with `0` errors.
- No unrelated doors, scene transitions (GOAL 06), or shop UIs were added in this goal.

