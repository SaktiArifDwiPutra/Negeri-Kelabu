# GOAL-018 — Living NPC Foundation & Daily Schedules

**Goal ID:** `GOAL 18`  
**Completion Status:** `VERIFIED / COMPLETED` *(Approved by project owner on 2026-12-15)*  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Establish persistent, named Living NPCs (`Bu Sari` and `Raka`) driven by data resources (`NpcProfile` and `NpcScheduleEntry`), centralized simulation in the `NpcManager` autoload tied to `GameClock`, scene hosting via `NpcSceneHost` and `NpcAnchor` markers across `scenes/world.tscn` and `scenes/kos_courtyard.tscn`, and original `92×92` pixel-art sprites matching the MC's visual scale and proportions — while keeping all verified GOAL 01–17 systems (including `AmbientNPC` and legacy `NPC1.*` files) intact.

---

## 2. Implementation Summary

### A. Visual Assets & SpriteFrames (`arts/characters/living/`, `resources/npcs/`)
- Created 2 original named NPC sprite sets (`80` PNG frames total: `Idle` 4 frames + `Walk` 6 frames × 4 directions) on `92×92` canvases at `0.5` world scale matching the MC's head proportions, outline weight, lighting direction, and foot baseline:
  - **`Bu Sari`** ([`bu_sari_frames.tres`](../../../resources/npcs/bu_sari_frames.tres), `arts/characters/living/bu_sari/`): Neighborhood *warung* keeper in a warm coral blouse with cream apron.
  - **`Raka`** ([`raka_frames.tres`](../../../resources/npcs/raka_frames.tres), `arts/characters/living/raka/`): Restoran Kelabu waiter / kos neighbor in a teal casual shirt with rolled sleeves.

### B. Data-Driven Profiles & Schedule Resources (`scripts/npc_schedule_entry.gd`, `scripts/npc_profile.gd`, `resources/npcs/profiles/`)
- **[`scripts/npc_schedule_entry.gd`](../../../scripts/npc_schedule_entry.gd)** (`NpcScheduleEntry` extends `Resource`):
  - Defines schedule entries with `entry_id`, `start_hour`, `start_minute`, target `scene_path`, `anchor_id`, `portal_anchor_id` (departure portal anchor in the source scene), `behavior` (`ScheduleBehavior.STAND` or `ScheduleBehavior.STROLL_NEAR_ANCHOR`), `activity_label`, and scheduled `dialogue_lines`.
- **[`scripts/npc_profile.gd`](../../../scripts/npc_profile.gd)** (`NpcProfile` extends `Resource`):
  - Stores `npc_id`, `display_name`, `sprite_frames`, `dialogue_lines`, `move_speed`, and `schedule_entries`.
  - `resolve_entry_at(hour, minute)` deterministically selects the active `NpcScheduleEntry` at any clock time, including midnight wrap-around to the previous evening entry before the first morning cutoff.
- Starter profiles (`resources/npcs/profiles/bu_sari.tres`, `resources/npcs/profiles/raka.tres`):
  - **`Bu Sari` (`&"bu_sari"`):**
    - `05:00` → `kos_courtyard.tscn` / `courtyard_front` (`portal_anchor_id = &"to_kos_courtyard"`, `STAND`)
    - `07:00` → `world.tscn` / `warung_post` (`portal_anchor_id = &"to_world"`, `STAND`)
    - `19:00` → `kos_courtyard.tscn` / `courtyard_front` (`portal_anchor_id = &"to_kos_courtyard"`, `STAND`, wraps midnight)
  - **`Raka` (`&"raka"`):**
    - `05:00` → `kos_courtyard.tscn` / `courtyard_corridor` (`portal_anchor_id = &"to_kos_courtyard"`, `STAND`)
    - `08:00` → `world.tscn` / `restaurant_front` (`portal_anchor_id = &"to_world"`, `STAND`)
    - `17:00` → `world.tscn` / `street_evening` (`portal_anchor_id = &"to_world"`, `STROLL_NEAR_ANCHOR`)
    - `20:00` → `kos_courtyard.tscn` / `courtyard_corridor` (`portal_anchor_id = &"to_kos_courtyard"`, `STAND`, wraps midnight)

### C. Persistent Schedule Autoload (`scripts/npc_manager.gd`, `project.godot`)
- Registered `NpcManager="*res://scripts/npc_manager.gd"` in [`project.godot`](../../../project.godot) after `SceneTransition`.
- Connects `GameClock.time_changed`, `GameClock.day_phase_changed`, `GameClock.date_changed`, and `get_tree().scene_changed`.
- Maintains persistent per-NPC state across scene changes (`ScheduleState`: `AT_DESTINATION`, `MOVING_LOCAL`, `MOVING_TO_EXIT`, `UNAVAILABLE_FALLBACK`) and exposes `sync_all_schedules()`, `get_npc_state()`, and `complete_scene_exit()`.
- Uses gradual local/cross-scene walking when advancing across continuous time boundaries, and snaps cleanly when loading, sleeping (`transition_sleep`), or jumping large time spans so NPCs never stall mid-transit after morning wake-ups or sleep/faint recovery.
- Halts schedule progression safely indoors because `GameClock` pauses while inside buildings (`kos_mc_room.tscn`, `clinic_interior.tscn`, `waiter_minigame.tscn`), and preserves GOAL 07–17 clock/pause/transition behavior.

### D. Scene Hosting, Anchors & Actor Behavior (`scripts/npc_anchor.gd`, `scripts/npc_scene_host.gd`, `scripts/living_npc.gd`, `scenes/living_npc.tscn`)
- **[`scripts/npc_anchor.gd`](../../../scripts/npc_anchor.gd)** (`NpcAnchor` extends `Marker2D`): Declares `anchor_id`, `default_facing`, `stroll_bounds`, and `is_default_fallback` for destination, exit-portal, and fallback recovery resolution.
- **[`scripts/npc_scene_host.gd`](../../../scripts/npc_scene_host.gd)** (`NpcSceneHost`): Synchronizes active Living NPCs inside a hosted scene (`sync_scene_npcs()`), prevents re-entrant signal loops during `_ready()`, assigns anchor coordinates/stroll bounds/excluded zones, and resolves `complete_scene_exit()` when a `MOVING_TO_EXIT` NPC reaches its departure portal.
- **[`scripts/living_npc.gd`](../../../scripts/living_npc.gd)** & **[`scenes/living_npc.tscn`](../../../scenes/living_npc.tscn)** (`LivingNPC`, `collision_layer = 16`, `collision_mask = 19`):
  - Implements `apply_schedule_state()`, local travel, exit travel, anchored strolling (`STROLL_NEAR_ANCHOR`), stuck recovery, and pause gating alongside `AmbientNPC`.
  - Integrates with `Interactable` / `npc_dialogue.gd` / `dialogueNPC.gd`: shows `[E] Talk (Bu Sari)` / `[E] Talk (Raka)`, calls `face_toward()`, and serves active schedule `get_next_dialogue_lines()` under the NPC's `display_name`.
- Placed `NpcSceneHost` + `NpcAnchor` nodes in [`scenes/world.tscn`](../../../scenes/world.tscn) (`AnchorWarungPost` `(392, 246)` fallback, `AnchorRestaurantFront` `(236, 504)`, `AnchorStreetEvening` `(816, 260)` with `stroll_bounds = Rect2(768, 232, 96, 56)`, `AnchorToKosCourtyard` `(156, 248)`) and [`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn) (`AnchorCourtyardFront` `(168, 496)` fallback, `AnchorCourtyardCorridor` `(152, 272)`, `AnchorToWorld` `(128, 536)`).

---

## 3. Verification & Test Results (`VERIFIED`)

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked `npc_schedule_entry.gd`, `npc_profile.gd`, `npc_anchor.gd`, `npc_manager.gd`, `living_npc.gd`, `npc_scene_host.gd` post-final-edit — **`0` errors, `0` warnings** (and earlier check of all `9` scripts including `game_clock.gd`, `scene_transition.gd`, `game_state.gd` also returned `0` errors, `0` warnings).
- **Project Validation (`godot_project_validate`):** Checked `961` files (`23` resources, `24` scenes, `51` scripts) — **`0` warnings** and only **`1` pre-existing `duplicate_uid` error** on `arts/object/item sample kayu.png` vs `inventory/items/item sample kayu.png` (unchanged from prior goals).
- **GOAL 18 Automated Suite (`test_goal18.gd`, post-final-edit):** **`41 passed, 0 failed`**.
- **GOAL 18 Focused Review Suite (`review_goal18.gd`, post-final-edit):** **`49 passed, 0 failed`** — verifying:
  - All `1,440` minutes of daily time (including midnight wrap and every cutoff minute `04:59/05:00`, `06:59/07:00`, `07:59/08:00`, `16:59/17:00`, `18:59/19:00`, `19:59/20:00`, `23:59/00:00`) resolve deterministically with exactly one active scene per NPC and zero duplicate/stale nodes across repeated scene transitions.
  - Full physics walks (`Raka 17:00` across `world.tscn` arriving at `(816, 260)` `0.0 px` error; `Bu Sari 19:00` and `Raka 20:00` exiting `world.tscn` via `AnchorToKosCourtyard`; `Bu Sari 07:00` and `Raka 08:00` exiting `kos_courtyard.tscn` via `AnchorToWorld`).
  - Completely blocked local travel transitions to `UNAVAILABLE_FALLBACK (3)` after `STUCK_RECOVERY_SECONDS` instead of faking arrival at `AT_DESTINATION`.
  - Non-overlap (`collision_layer = 16`, `collision_mask = 19`) against walls, player, and `AmbientNPC`, plus zero interference with `WarungShopInteractable`, `ClothingShopInteractable`, `ClinicEntranceDoor`, `KosEntranceDoor`, and `WaiterWorkplaceInteractable`.
  - Normal sleep (`06:00`), `LATE_FAINT` (`07:00`), `HEALTH_FAINT` (`07:00` clinic), indoor pauses (`kos_mc_room.tscn`, `clinic_interior.tscn`), open inventory/modal pauses, and large clock jumps (`08:30 → 21:00`).
- **GOAL 13–17 Regression Suites (post-final-edit):**
  - `test_goal13.gd`: **`66 passed, 0 failed`**
  - `test_goal14.gd`: **`51 passed, 0 failed`**
  - `test_goal15.gd` *(updated `gs.add_item(&"waiter_uniform", 1)` after `reset_employment()` to reflect Phase 2B Equipment storage removal from Backpack)*: **`39 passed, 0 failed`**
  - `test_goal16.gd` *(updated `DetailVBox/DetailTopRow/EatButton` path and Phase 2B/2C Backpack-to-Equipment equip + `select_equipment_slot` Unequip behavior)*: **`38 passed, 0 failed`**
  - `test_goal17.gd`: **`1837 passed, 0 failed`**
- **Clean Live Godot 4.7 Editor Runtime Walkthrough:**
  - `world.tscn` (`08:20 Pagi`): `LivingNPC_bu_sari` spawned at `AnchorWarungPost` (`[E] Talk (Bu Sari)`) alongside `AmbientNPC` passersby; interacted to verify `"Bu Sari"` dialogue header and lines (`"Mampir ke warung kalau butuh air mineral atau nasi..."`).
  - `world.tscn` (`17:20 Sore`): `LivingNPC_raka` strolled inside `street_evening` (`[E] Talk (Raka)`) alongside an ambient `Warga`.
  - `world.tscn → kos_courtyard.tscn` (`KosEntrySpawn`, `20:20 Malam`): Both `LivingNPC_bu_sari` and `LivingNPC_raka` spawned inside `kos_courtyard.tscn`.
  - `kos_mc_room.tscn` (`transition_sleep`, `McRoomSpawn`, Day 2 `06:00`) → `world.tscn` (`StreetKosSpawn`, Day 2 `07:20`): `NpcManager` updated cleanly (`bu_sari` at `world/warung_post`, `raka` at `kos_courtyard/courtyard_corridor`).
  - `godot_run_output(level="warning")`: **`error_count = 0`, `warning_count = 0`**.

---

## 4. Known Limitations & Out-of-Scope Items

- NPC navigation uses direct directional steering + collision fallback rather than full pathfinding (`NavigationAgent2D`), and relies on `NpcAnchor` markers placed in each hosted scene (`world.tscn`, `kos_courtyard.tscn`). Scenes without an `NpcSceneHost` (such as indoor interiors) do not spawn Living NPCs yet.
- Friendship/gifting (`GOAL 19+`), interactive branching dialogue choices, public Reputation, NPC employment simulation, and custom resident interiors beyond `kos_courtyard.tscn` remain intentionally out of scope for GOAL 18.

