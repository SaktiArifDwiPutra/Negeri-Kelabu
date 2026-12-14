# GOAL-017 — Ambient NPC System

**Goal ID:** `GOAL 17`  
**Completion Status:** `VERIFIED / COMPLETED` *(Approved by project owner on 2026-12-14)*  
**Feature Condition:** `REBUILD`

---

## 1. Goal Objective

Replace the prototype `NPC1` random walker inside [`scenes/world.tscn`](../../../scenes/world.tscn) with lightweight, unnamed town passersby (`AmbientNPC`) matching Negeri Kelabu's `92×92` chibi pixel-art direction, displaying rotating casual Indonesian town dialogue (`Warga`), bounded to walkable street areas, pause-safe, and managed by a per-district `AmbientNpcSpawner` density cap (`max_npcs = 3` on the starter street).

---

## 2. Implementation Summary

### A. Visual Assets & SpriteFrames (`arts/characters/ambient/`, `resources/npcs/`)
- Created 3 original Indonesian town citizen pixel-art variants matching the MC's exact `92×92` canvas, `0.5` world scale, foot baseline, 1-px `#131720` outlines, top-left lighting, and 4-direction `Idle` (4 frames) / `Walk` (6 frames) structure:
  - **`variant_01`** ([`ambient_variant_01.tres`](../../../resources/npcs/ambient_variant_01.tres)): Male commuter in warm ochre casual batik shirt, charcoal trousers, and sandals.
  - **`variant_02`** ([`ambient_variant_02.tres`](../../../resources/npcs/ambient_variant_02.tres)): Middle-aged neighborhood mother (*emak-emak komplek*) in a loose chest-draping *bergo* hijab, modest floral indigo-teal *daster*, and home sandals.
  - **`variant_03`** ([`ambient_variant_03.tres`](../../../resources/npcs/ambient_variant_03.tres)): Youth in brick-red cap, olive open vest over cream t-shirt, faded indigo trousers, and sneakers.
- All legacy prototype `NPC1` files ([`scenes/NPC1.tscn`](../../../scenes/NPC1.tscn), [`scripts/NPC1.gd`](../../../scripts/NPC1.gd), [`dialogues/json/npc_chats.json`](../../../dialogues/json/npc_chats.json), `arts/characters/player/Unarmed_*`) remain preserved untouched on disk.

### B. `AmbientNPC` Actor & Dialogue Integration (`scenes/ambient_npc.tscn`, `scripts/ambient_npc.gd`, `dialogues/`)
- [`scripts/ambient_npc.gd`](../../../scripts/ambient_npc.gd) (`AmbientNPC` extends `CharacterBody2D`, `collision_layer = 16`, `collision_mask = 19`):
  - Supports `MoveMode.WANDER` and `MoveMode.STAND`.
  - Constrains the full visible `92×92` `@ 0.5x` sprite footprint (`left = 6`, `right = 6`, `top = 20`, `bottom = 4`) inside `roam_bounds` (with fallback `tether_radius`) and away from `excluded_zones` (doors, shops, player spawns).
  - Enters a brief natural idle pause (`_enter_idle_pause()`) on boundary reach or slide collision instead of snapping 90° mid-stride, and filters blocked directions in `_pick_valid_direction()` via consistent `12.0 px` `test_move()` probing so NPCs neither pass through, continuously push, nor deadlock against walls, the player, or each other.
  - Normalizes direction codes to valid `SpriteFrames` animations (`"idle f/b/l/r"`, `"walk f/b/l/r"` with `"f"` fallback, resolving the legacy `"idle down"` initialization bug).
  - Stops velocity and idle-freezes whenever `get_tree().paused`, `GameState.is_survival_paused()`, `GameState.is_modal_open()`, `SceneTransition.is_transitioning()`, or active dialogue blocks movement.
  - Exposes `face_toward()` and `get_next_dialogue_lines()` to turn toward the player, deduplicate available dialogue sets (`variation_indices`), and prevent consecutive identical lines whenever 2+ unique sets exist (safe exit when only 1 exists) under speaker `"Warga"` from [`dialogues/json/ambient_npc_chats.json`](../../../dialogues/json/ambient_npc_chats.json).
- [`dialogues/dialogueNPC.gd`](../../../dialogues/dialogueNPC.gd), [`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd), and [`dialogues/dialogue.tscn`](../../../dialogues/dialogue.tscn):
  - Added `start_lines(lines: Array)` and `dialogue_finished` signal to `dialogueNPC.gd` while preserving existing `start()` / `d_file` behavior.
  - Updated `npc_dialogue.gd` to face the NPC toward the interacting actor and consume `get_next_dialogue_lines()` when present.
  - Widened `NinePatchRect/name` (`offset_right = -15`, `autowrap_mode = 0`) in `dialogue.tscn` so `"Warga"` renders cleanly on a single line.

### C. District Spawner & Starter Street Placement ([`scripts/ambient_npc_spawner.gd`](../../../scripts/ambient_npc_spawner.gd), [`scripts/ambient_npc_spawn_point.gd`](../../../scripts/ambient_npc_spawn_point.gd), [`scenes/world.tscn`](../../../scenes/world.tscn))
- Built reusable `AmbientNpcSpawner` (`max_npcs`, `min_spawn_spacing`, `excluded_zones`, duplicate-spawn guard, `clear_spawned_npcs()`) paired with `AmbientNpcSpawnPoint` (`Marker2D`) configuration markers.
- Replaced the legacy `NPC1` node inside `scenes/world.tscn` with `AmbientNpcSpawner` (`max_npcs = 3`) spawning directly under `world` for native Y-sorting:
  - `SpawnWarga01` (`(336, 314)`): `variant_01`, `WANDER` inside `Rect2(208, 288, 320, 56)` along the north-mid sidewalk/road edge.
  - `SpawnWarga02` (`(592, 384)`): `variant_02`, `WANDER` inside `Rect2(432, 356, 336, 68)` along the south street/sidewalk band.
  - `SpawnWarga03` (`(688, 308)`): `variant_03`, `STAND` inside `Rect2(672, 288, 64, 32)` along the north-east sidewalk.

---

## 3. Verification & Test Results (`VERIFIED`)

- **LSP Diagnostics (`godot_code_diagnostics`):** `ambient_npc.gd`, `ambient_npc_spawn_point.gd`, `ambient_npc_spawner.gd`, `dialogueNPC.gd`, `npc_dialogue.gd` — **`0` errors, `0` warnings**.
- **Focused Audit (`audit_goal17_review.gd`):**
  - `6s` (`360` real physics frames) telemetry: `397` walk / `503` idle frames on `AmbientNPC_1`, `3` direction changes, **`0` instant mid-walk pivots**.
  - NPC-to-NPC collision: `AmbientNPC_1` walking toward standing `AmbientNPC_3` stopped at exact `8.00 px` tangent with `stand_moved = 0.00 px` and entered idle pause; head-on `AmbientNPC_1` vs `AmbientNPC_2` (`2.5s`) maintained `min_center_dist = 8.00 px`, paused cleanly, and resolved alternate paths without deadlock.
  - Visual sprite boundaries: top-left `(214, 308)` and bottom-right `(522, 340)` clamps kept `get_sprite_world_rect_at()` (`12×24 px`) `100%` enclosed inside `roam_bounds` (`0 px` overflow).
  - Dialogue variation: `8/8` open/close/reopen cycles had `3/3` unique sets and `0` consecutive repeats; `[1, 1]` single unique variation exited safely; `[0, 0, 2]` deduplicated cleanly with `0` consecutive repeats.
- **Automated Suite & Regressions (`test_goal17.gd`, post-final-edit):** **`1837/1837` assertions passed, `0` failed, `0` warnings** — covering GOAL 17 movement, collision, visual bounds, excluded zones, deduplicated dialogue, spawner caps, legacy `NPC1.*` preservation, `GameState` wallet/debt/equipment, `GameClock` `OUTDOOR` mode, and `NPC1.tscn` / `kos_courtyard.tscn` / `kos_mc_room.tscn` / `clinic_interior.tscn` / `waiter_minigame.tscn` / `job_shift_stub.tscn`.
- **Live Godot Runtime Verification (`world.tscn`):**
  - Verified `[E] Talk` prompt above `AmbientNPC_3`, single-line `"Warga"` speaker header, consecutive `[E]` dialogue variation change (`"Baru ngekos..."` → `"Restoran di ujung jalan..."`), `AmbientNPC_1` & `AmbientNPC_2` wandering inside sidewalk/street bounds, and `godot_run_output` `error_count = 0`, `warning_count = 0`.

---

## 4. Known Limitations & Out-of-Scope Items

- NPC collision pauses politely (`_enter_idle_pause()`) and chooses unobstructed alternate directions rather than steering smoothly around curved obstacles (`NavigationAgent2D`), which keeps the system lightweight for GOAL 17 sidewalks.
- Named Living NPCs (`NpcProfile`), deterministic schedules (`GOAL 18`), interactive choice dialogue (`GOAL 19`), and friendship/reputation (`GOAL 20`) remain intentionally out of scope.

