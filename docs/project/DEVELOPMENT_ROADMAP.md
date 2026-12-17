# Negeri Kelabu — Feature-Based Development Goal Roadmap (`PROPOSED`)

**Document Status:** `PROPOSED` Sequential Feature Roadmap (Planning Only — Not Execution Authorization)  
**Workflow Standard:** [`GOAL_DEVELOPMENT_GUIDELINES.md`](GOAL_DEVELOPMENT_GUIDELINES.md) | [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md)  
**Core Principle:** **One Goal. One Feature. One Finished Result. Then Move Forward.**

> [!IMPORTANT]
> All goal groupings, technical details, and unapproved features below are **`PROPOSED`** until approved one goal at a time by the project owner. **Runtime status:** `godot_status` reports `godot: null` and `editor_connected: false`, so no runtime tests have been executed yet.

---

## 1. Feature Readiness Assessment (Inspected Repository)

| Feature Area | Condition | Evidence Inspected |
| --- | --- | --- |
| **MC Character & Visuals** | `POLISH` | Existing chibi pixel-art frames in `arts/characters/NPC/` (Idle 4-dir, Walk 4-dir, 8-dir rotations) match the intended Indonesian chibi style and should be **refined, not recreated**. However, `player.tscn` scales `AnimatedSprite2D` unevenly `(0.5496, 0.5157)`, embeds `Inv_UI` directly under `player`, and assets sit under `NPC/`. |
| **MC Movement & Collision** | `REFACTOR` | `scripts/player.gd` provides working 4-way movement (`SPEED = 100`) and directional animations, but mixes raw `move_*` actions with a dummy `func player(): pass` marker and has no camera or boundary limits. |
| **Camera Follow** | `BUILD` | No `Camera2D` exists in `player.tscn` or `world.tscn`. |
| **Starter World Environment** | `REBUILD` | `scenes/world.tscn` uses deprecated `TileMap` with mixed `32x32` (`SIMPLE CITY 32X32.png`) and `37x37` (`niru rumah1 v2.png`) tile regions; no district layout or interior portals exist. |
| **Object & Building Interaction** | `REFACTOR` | `scenes/npc_dialogue.gd` uses `body.name == "player"` + `get_parent().get_node("dialogue")`, and `apple_tree.gd` uses `body.has_method("player")` + `"e"`. Needs unified `Interactable` pattern. |
| **Inventory & Items** | `REFACTOR` | `Inv` / `InvItem` resources and 12-slot `Inv_UI` exist, but `inv_ui.gd` hard-preloads `playerinv.tres` instead of player state, lacks stack counts/categories/actions, and `inventoy_item.gd` has a typo. |
| **Dialogue UI** | `REFACTOR` | `dialogues/dialogue.tscn` + `dialogueNPC.gd` work for linear JSON lines (`npc_chats.json` meme text), but lack JSON null-safety, choice buttons, and relationship/event hooks. |
| **NPC System** | `REBUILD` | `NPC1.tscn` + `NPC1.gd` is a random-wander prototype using mismatched `arts/characters/player/Unarmed_*` sheets and has an `"idle down"` fallback bug. Needs proper `AmbientNPC` and scheduled `LivingNPC`. |
| **UI Art Assets** | `POLISH` | `arts/dialogue_box.png` and `arts/inventory_art/*` are crisp functional 9-patch pixel assets usable with minor polish. |
| **Prototype Cleanup / Unused Stubs** | `REVIEW` | `apple_tree.*`, `apple_collectable.*`, duplicate `static_body_2d.*`, `wood.tres`, `npc_chats.json` require owner review to archive/remove when ready. |
| **Time, Calendar, Sleep, Survival, Economy, Jobs, Debt, Events, Save/Load** | `BUILD` | Not yet implemented in repository (`autoloads = []`). |

---

## 2. Recommended First Goal

**Recommended First Goal:** **GOAL 01 — MC Character Visual & Scene Refinement** (`POLISH`)

**Justification:**
1. **Builds directly on strong existing art:** Visual inspection confirms the existing chibi character (`arts/characters/NPC/` frames) already fits Negeri Kelabu's 2D top-down Indonesian identity—refining its scale, alignment, and scene cleanliness avoids wasteful rework.
2. **Fixes immediate technical blockers cleanly:** Removing the distorted `(0.5496, 0.5157)` non-integer sprite scale, aligning the collider, and detaching the misplaced `Inv_UI` node from `player.tscn` gives a clean protagonist scene before tuning movement (`GOAL 02`) and attaching `Camera2D` (`GOAL 03`).
3. **Achievable & visible:** `LOW` complexity, zero architectural sprawl, immediately verifiable on screen once Godot 4.7 is launched.

---

## 3. Goal Dependency Overview (`PROPOSED`)

```text
Vertical Slice Path (GOAL 01 → GOAL 22):
[01 MC Refinement] → [02 MC Movement] → [03 Camera Follow] → [04 Starter World Blockout]
   → [05 Object Interaction] → [06 Kontrakan Interior & Doors]
   → [07 In-Game Clock] → [08 Calendar & Normal Sleep] → [09 Survival Needs]
   → [10 Backpack Inventory] → [11 Food Consumption & Auto Breakfast]
   → [12 Currency & Warung Shop] → [13 Clinic Doctor Healing]
   → [14 Job Shift Framework] → [15 First Job Minigame (Waiter)] → [16 Clothing Shop]
   → [17 Ambient NPCs] → [18 Living NPCs & Schedules] → [19 Semi-Interactive Dialogue] → [20 Relationships & Gifts]
   → [21 Main Debt & Monthly Installment] → [22 Save & Load System]

Broader Base Game Expansion (GOAL 23 → GOAL 31):
[23 Multi-District Town] → [24 Hospital Night Cycle] → [25 Chef & Factory Jobs]
   → [26 Slum & Illegal Jobs] → [27 World Events & Inflation] → [28 Family Letters]
   → [29 Progression & Side Activities] → [30 Prologue & Name Entry] → [31 Housing, Romance & Marriage]
```

```mermaid
flowchart TD
    G01["01 MC Refinement"] --> G02["02 MC Movement"]
    G02 --> G03["03 Camera Follow"]
    G03 --> G04["04 Starter World"]
    G04 --> G05["05 Interaction"]
    G05 --> G06["06 Kontrakan & Doors"]
    G06 --> G07["07 In-Game Clock"]
    G07 --> G08["08 Calendar & Sleep"]
    G08 --> G09["09 Survival Needs"]
    G05 --> G10["10 Backpack Inventory"]
    G09 --> G11["11 Food & Auto Breakfast"]
    G10 --> G11
    G10 --> G12["12 Currency & Warung"]
    G11 --> G12
    G09 --> G13["13 Clinic Healing"]
    G12 --> G13
    G07 --> G14["14 Job Framework"]
    G09 --> G14
    G14 --> G15["15 Waiter Minigame"]
    G12 --> G15
    G10 --> G16["16 Clothing Shop"]
    G14 --> G16
    G04 --> G17["17 Ambient NPCs"]
    G07 --> G18["18 Living NPC Schedules"]
    G17 --> G18
    G05 --> G19["19 Semi-Interactive Dialogue"]
    G18 --> G20["20 Relationships & Gifts"]
    G19 --> G20
    G10 --> G20
    G08 --> G21["21 Main Debt System"]
    G12 --> G21
    G20 --> G22["22 Save & Load (Vertical Slice)"]
    G21 --> G22
```

---

## 4. Ordered Feature Goals — Player Foundation

### GOAL 01 — MC Character Visual & Scene Refinement
**Status:** VERIFIED / COMPLETED (Approved by project owner on 2026-12-02)
**Feature Condition:** POLISH
**Objective:** Standardize the Main Character (`player.tscn`) visuals, animation consistency, collider alignment, and scene cleanliness using the existing chibi pixel-art assets.
**Current Condition:** Chibi idle/walk sprites exist in `arts/characters/NPC/`, but `player.tscn` uses non-uniform scale `(0.5496, 0.5157)`, misfiled folder references, and an embedded `Inv_UI` child node.
**Scope:**
- Audit all 4-direction Idle/Walk animations of the existing chibi character.
- Set clean pixel-consistent sprite scale/offset against the `32x32` world scale.
- Adjust `CollisionShape2D` at MC's feet for top-down depth feel.
- Detach `Inv_UI` from `player.tscn` so `player` represents the character entity cleanly.
**Out of Scope:** New character creator, outfit switching, movement rewrites, inventory refactoring, deleting `NPC/` art files.
**Dependencies:** Godot 4.7 editor/runtime availability for visual verification.
**Implementation Tasks:**
1. Verify all 8 animations (`idle f/b/l/r`, `walk f/b/l/r`) and frame speeds in `player.tscn`.
2. Normalize `AnimatedSprite2D` scale (e.g., uniform integer/pixel ratio matching `32x32` tiles) and feet `CollisionShape2D` placement.
3. Remove `Inv_UI` instance from `player.tscn` (keeping `inventory/` intact for GOAL 10).
**Acceptance Criteria:**
- MC renders crisply with no pixel distortion or squashing.
- All 4 idle and 4 walk animations play cleanly without missing frames.
- `player.tscn` contains only character nodes (collider, sprite, script).
**Testing Requirements:** Launch scene in Godot 4.7, inspect MC visually at default `3.5` canvas stretch, confirm zero errors in `godot_run_output`.
**Deliverables:** Refined `scenes/player.tscn`, `docs/development/features/GOAL-001-MC-CHARACTER-REFINEMENT.md`, `CHANGELOG.md` update.
**Estimated Complexity:** LOW

---

### GOAL 02 — MC Movement & Boundary Collision System
**Status:** VERIFIED / COMPLETED (Approved by project owner on 2026-12-02)
**Feature Condition:** REFACTOR
**Objective:** Provide responsive, consistent 4-way movement and clean obstacle collision without dummy marker methods.
**Current Condition:** `scripts/player.gd` moves via `Input.get_vector()` and plays animations, but includes unused `func player(): pass`, relies on raw `move_*` actions, and has not been collision-tested against town obstacles.
**Scope:**
- Refine `player.gd` speed, diagonal normalization/animation tie-breaking, and `player` group membership (replacing `func player(): pass`).
- Configure consistent 2D collision layers/masks for player vs. world walls/NPCs.
**Out of Scope:** Sprinting, stamina drain on movement, camera follow, interaction triggers.
**Dependencies:** GOAL 01.
**Implementation Tasks:**
1. Assign `player` to a typed class (`class_name Player`) and/or `"player"` group.
2. Review directional facing rules so diagonal movement does not jitter animations.
3. Verify collision layers against static test walls.
**Acceptance Criteria:**
- MC moves smoothly in 8 input directions with clean 4-way facing animations.
- MC stops cleanly at solid boundaries without snagging or clipping.
**Testing Requirements:** Runtime movement test across cardinal/diagonal inputs and corner wall sliding in Godot 4.7; zero `godot_run_output` errors.
**Deliverables:** Updated `scripts/player.gd`, `scenes/player.tscn`, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** LOW

---

### GOAL 03 — Camera Follow & Pixel-Snap System
**Status:** VERIFIED / COMPLETED (Approved by project owner on 2026-12-02)
**Feature Condition:** BUILD
**Objective:** Keep the MC smoothly framed during exploration with pixel-art-friendly `Camera2D` settings and map boundary limits.
**Current Condition:** Neither `player.tscn` nor `world.tscn` has a `Camera2D`.
**Scope:**
- Add `Camera2D` tracking the MC with configurable bounds/limits and crisp pixel rendering.
**Out of Scope:** Cutscene camera pans, dynamic zoom effects, multi-room camera zones.
**Dependencies:** GOAL 02.
**Implementation Tasks:**
1. Add `Camera2D` to `player.tscn` (or scene camera controller) with pixel-safe smoothing/rounding.
2. Expose map limit bounds so the camera stops at world edges.
**Acceptance Criteria:**
- Camera follows MC smoothly without pixel shimmering.
- Camera respects configured map edge limits.
**Testing Requirements:** Walk across map boundaries in Godot 4.7 and confirm framing and zero jitter.
**Deliverables:** Updated `player.tscn` / camera script, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** LOW

---

## 5. Ordered Feature Goals — World Foundation

### GOAL 04 — Starter Town World Blockout
**Status:** VERIFIED / COMPLETED
**Feature Condition:** REBUILD
**Objective:** Replace the `world.tscn` tutorial sandbox with a clean `TileMapLayer`-based starter street/neighborhood blockout using `SIMPLE CITY 32X32.png`.
**Current Condition:** `scenes/world.tscn` uses deprecated `TileMap` with mixed `32x32` and `37x37` tile sources and contains `apple_tree` / `NPC1` test placements.
**Scope:**
- Build starter neighborhood scene using Godot 4.7 `TileMapLayer` nodes (ground, obstacles/buildings, decoration) at uniform `32x32` grid.
- Define solid wall/building collision tiles and camera limits.
**Out of Scope:** Full multi-district town, NPC schedules, shops, `apple_tree` cleanup unless approved separately.
**Dependencies:** GOAL 03.
**Implementation Tasks:**
1. Create starter district `.tscn` with `TileMapLayer` ground, road, sidewalks, and building exteriors from `SIMPLE CITY 32X32.png`.
2. Paint tile physics collisions and set `Camera2D` bounds.
**Acceptance Criteria:**
- MC walks freely on walkable streets/sidewalks and collides cleanly with buildings/fences.
- Zero deprecated `TileMap` warnings or tile-size mismatches.
**Testing Requirements:** Runtime traversal across the starter blockout in Godot 4.7; check `godot_run_output`.
**Deliverables:** Starter district `.tscn` & `TileSet` resource, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 05 — Object Interaction System
**Status:** VERIFIED / COMPLETED
**Feature Condition:** REFACTOR
**Objective:** Implement a unified, reusable interaction system allowing the MC to interact with nearby doors, beds, shops, and NPCs with an on-screen prompt.
**Current Condition:** `npc_dialogue.gd` checks `body.name == "player"` and `apple_tree.gd` checks `body.has_method("player")`. No interaction prompt exists.
**Scope:**
- Standardized `interact` input action in `project.godot`.
- `Interactable` area/component + `InteractionDetector` on MC selecting the closest valid target and displaying a simple prompt.
**Out of Scope:** Full dialogue branching, inventory pickup logic, shop UIs.
**Dependencies:** GOAL 02, GOAL 04.
**Implementation Tasks:**
1. Add `interact` input action (`E` / `Space` or approved key).
2. Create `Interactable` component emitting `interacted(actor)` and prompt label.
3. Attach `InteractionDetector` (`Area2D`) to `player.tscn` and verify with 1–2 test props.
**Acceptance Criteria:**
- Approaching an interactable shows prompt; pressing `interact` triggers only the nearest target's signal.
- Leaving range hides prompt cleanly.
**Testing Requirements:** Test overlapping interactables and single-trigger execution in Godot 4.7.
**Deliverables:** `Interactable` & detector scripts/nodes, test prop verification, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** LOW

---

### GOAL 06 — Starting Boarding House (*Kos-kosan*) & Door Transitions
**Status:** VERIFIED / COMPLETED
**Feature Condition:** BUILD
**Objective:** Create the MC's starting Indonesian boarding house (*kos-kosan*) using separated courtyard (`kos_courtyard.tscn`) and MC room interior (`kos_mc_room.tscn`) scenes connected to the neighborhood street (`world.tscn`) via a compound-boundary boarding-house gate and bidirectional `SceneTransition` / `DoorPortal` flow.
**Current Condition:** Completed, redesigned, and runtime-verified in Godot 4.7 with updated `32×32` pixel-art sheets (`kos_architecture_sheet.png`, `kos_courtyard_props_sheet.png`, `kos_mc_room_sheet.png`), `kos_courtyard.tscn` (`8×20`), `kos_mc_room.tscn` (`5×6`), `world.tscn` *KOS KELABU* compound gate frontage, `SceneTransition` autoload, and `DoorPortal` transitions.
**Design Context — Planned Housing Progression (Future Goals Only):**
1. **Kos-kosan** *(Starting residence — GOAL 06)*: Cheapest option; one small room (`kasur lipat`, slim wardrobe, floor portable gas stove, backpack/books) with shared narrow corridor courtyard and compact public toilet stalls.
2. **Apartment** *(Mid-game upgrade)*: Larger private space with indoor bathroom and multiple small areas.
3. **Kontrakan** *(Higher monthly rental)*: Modest complete rental house.
4. **Owned House** *(Late-game milestone)*: Unlocked after debt repayment and story progression; electricity costs only, expandable through three renovation stages.
**Scope:**
- *KOS KELABU* street-to-compound boundary gate & symmetric N–S wings integrated into `world.tscn` (`x=1..6, y=1..5`) opening visually straight into the outdoor corridor with unbroken gate/perimeter collisions.
- Shared narrow open-sky courtyard scene (`scenes/kos_courtyard.tscn`, `8×20` / `256×640`) with aged cheap cement-asphalt ground, raised *teras keramik* ledges, Rooms `01..06` (only Room `03` interactive), leveled rear-left `2`-stall public WC + *bak cuci*, rear-right rusty iron *toren air* tower, organized `6`-rack stacked *jemuran* bay, corridor scooter/*galon*/sandals, and street-matched sidewalk exterior.
- Separate strictly-indoor MC room scene (`scenes/kos_mc_room.tscn`, `5×6` / `160×192`, `3×3` inner walkable floor) with *ubin keramik*, *kasur lipat*, upper-wall-aligned slim wardrobe, floor stove + pot/kettle pad, backpack/books, East exit doorway, and no outdoor/bathroom elements.
- `SceneTransition` autoload (`0.16s` fade, re-entrancy lock, `Marker2D` spawn + facing resolution, `Inv_UI` close, `playerinv.tres` persistence, `PlayerCamera.snap_to_target()`) and reusable `DoorPortal` interactables.
**Out of Scope:** Sleep/bed interaction, bathroom usage/hygiene, cooking/kitchen systems, resident schedules/AI, rent economy, apartments, *kontrakan*, owned houses, or renovation systems.
**Dependencies:** GOAL 04, GOAL 05.
**Implementation Tasks:**
1. Create and refine original *kos-kosan* pixel-art sheets (`kos_architecture_sheet.png`, `kos_courtyard_props_sheet.png`, `kos_mc_room_sheet.png`) and TileSets (`kos_courtyard_tileset.tres`, `kos_mc_room_tileset.tres`, `starter_city_tileset.tres` `source 4`).
2. Build separated `kos_courtyard.tscn` (`8×20`) + `kos_mc_room.tscn` (`5×6`) scenes and integrate the *KOS KELABU* compound gate frontage in `world.tscn`.
3. Implement `SceneTransition` autoload (`project.godot`) and bidirectional `DoorPortal` transitions with `Marker2D` spawns.
**Acceptance Criteria:**
- MC flows `world.tscn` ↔ `kos_courtyard.tscn` ↔ `kos_mc_room.tscn` cleanly with a single `player` instance, unbroken gate/wing collisions, closed `Inv_UI`, preserved inventory, and centered pixel-snapped camera bounds (`960×576`, `-48..304×0..640`, `-85..245×3..189`).
**Testing Requirements:** Multi-leg enter/exit transition test in Godot 4.7 verifying spawn positions, facing direction, `Inv_UI` closing, inventory preservation, transition lock, visual inspection, and zero runtime errors.
**Deliverables:** `kos_courtyard.tscn`, `kos_mc_room.tscn`, `kos_architecture_sheet.png`, `kos_courtyard_props_sheet.png`, `kos_mc_room_sheet.png`, `kos_courtyard_tileset.tres`, `kos_mc_room_tileset.tres`, `SceneTransition` autoload, `DoorPortal`, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

## 6. Ordered Feature Goals — Daily Life & Survival


### GOAL 07 — In-Game Clock & Day-Phase System
**Status:** VERIFIED / COMPLETED
**Feature Condition:** BUILD
**Objective:** Track continuous in-game time across outdoor scenes, freeze time inside buildings via reusable `OUTDOOR`/`INDOOR` scene modes, and display time + five day phases (`Pagi`, `Siang`, `Sore`, `Malam`, `Tengah Malam`) on the HUD.
**Current Condition:** Completed and runtime-verified in Godot 4.7 (`scripts/game_clock.gd`, `scenes/clock_hud.tscn`, `scripts/clock_hud.gd`, `scripts/day_phase_lighting.gd`, `scripts/scene_transition.gd`, `world.{tscn,gd}`, `kos_courtyard.{tscn,gd}`, `kos_mc_room.gd`).
**Scope:**
- Approved `GameClock` autoload (`06:00` start, `10` in-game minutes per `7.0` real seconds) emitting `time_changed`, `day_phase_changed` (`Pagi` `05–11`, `Siang` `11–15`, `Sore` `15–19`, `Malam` `19–23`, `Tengah Malam` `23–05`), `time_mode_changed`, and `day_wrapped` strictly at `00:00` (with `05:00` kept strictly as a separate phase boundary).
- Reusable `GameClock.TimeMode` (`OUTDOOR` / `INDOOR`) read per scene without hardcoded scene names: time runs in outdoor scenes, freezes completely inside interiors, and resumes upon returning outdoors.
- Top-right pixel `NinePatchRect` HUD (`scenes/clock_hud.tscn`) displaying `HH:MM` and Indonesian day phase.
- Outdoor `CanvasModulate` day-phase lighting (`scripts/day_phase_lighting.gd`) on `world.tscn` and `kos_courtyard.tscn` (`kos_mc_room.tscn` kept un-tinted indoors).
**Out of Scope:** Calendar date UI/counters (GOAL 08), sleep/fainting (GOAL 08), job shift skipping (GOAL 14).
**Dependencies:** GOAL 06.
**Implementation Tasks:**
1. Approved `GameClock` autoload (`project.godot`), `06:00` start, and `10m / 7s` speed.
2. Implemented five-phase cycle (`Pagi` through `Tengah Malam`), reusable `OUTDOOR` / `INDOOR` time mode, dialogue/transition pause locking, top-right HUD, and outdoor lighting.
**Acceptance Criteria:**
- Clock advances smoothly outdoors, freezes indoors and during dialogue/transitions, updates HUD & five outdoor lighting states, preserves time across *kos-kosan* transitions, and emits `day_wrapped` strictly at `00:00`.
**Testing Requirements:** Runtime clock progression, all five phase transitions, indoor pause / outdoor resumption, dialogue pause, and scene-transition persistence checks in Godot 4.7.
**Deliverables:** [`scripts/game_clock.gd`](../../scripts/game_clock.gd), [`scenes/clock_hud.tscn`](../../scenes/clock_hud.tscn), [`scripts/clock_hud.gd`](../../scripts/clock_hud.gd), [`scripts/day_phase_lighting.gd`](../../scripts/day_phase_lighting.gd), [`GOAL-007-IN-GAME-CLOCK.md`](../development/features/GOAL-007-IN-GAME-CLOCK.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 08 — Calendar & Normal Sleep Cycle
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-11)*
**Feature Condition:** BUILD
**Objective:** Track calendar dates and implement the normal daytime sleep cycle (<23:00 bedtime rule and >23:00 fainting fallback).
**Current Condition:** Persistent `30 days/month × 12 months/year` calendar, `ClockHud` date display (`"1 Jan, Thn 1"`), MC *kasur lipat* bed `Interactable` (`[E] Sleep`), and outdoor `23:00` fainting recovery implemented and tested in Godot 4.7.
**Scope:**
- Calendar date tracking (`day`, `month`, `year`) inside `GameClock` (`30` days/month, `12` months/year, Indonesian month names `Jan–Des`, `"%d %s, Thn %d"` HUD format).
- Bed `Interactable` (`SleepBed`) in MC's *kos-kosan* room (`kos_mc_room.tscn`): sleeping anytime before `23:00` advances to `06:00` the next morning.
- Outdoor-only fainting trigger when reaching `23:00` without Night Cycle access, returning MC to `kos_mc_room.tscn` (`McRoomSpawn`) at `07:00` the next morning.
**Out of Scope:** Hospital night-cycle service and `23:00–05:00` night mode (GOAL 24), survival stat recovery (GOAL 09), monthly rent/debt triggers.
**Dependencies:** GOAL 06, GOAL 07.
**Implementation Tasks:**
1. Confirmed owner decisions: `30` days/month × `12` months/year, `"1 Jan, Thn 1"` display format, `06:00` manual wake-up / `07:00` faint wake-up, manual sleep allowed anytime before `23:00`.
2. Added calendar state/signals, duplicate-free `advance_to_next_morning()`, and outdoor-only `23:00` `faint_triggered` deadline to [`scripts/game_clock.gd`](../../scripts/game_clock.gd) plus `DateLabel` to [`scenes/clock_hud.tscn`](../../scenes/clock_hud.tscn) / [`scripts/clock_hud.gd`](../../scripts/clock_hud.gd).
3. Added `SceneTransition.transition_sleep()` ([`scripts/scene_transition.gd`](../../scripts/scene_transition.gd)) and `SleepBed` ([`scripts/sleep_bed.gd`](../../scripts/sleep_bed.gd)) in [`scenes/kos_mc_room.tscn`](../../scenes/kos_mc_room.tscn).
**Acceptance Criteria:**
- Sleeping before `23:00` increments the calendar day cleanly without double-counting across midnight.
- Passing `23:00` outdoors automatically faints MC and starts the next day (`07:00`) on the normal cycle inside MC's room while indoor scenes remain immune.
**Testing Requirements:** Fast-clock calendar rollovers, manual bed sleep (<23:00), outdoor `23:00` fainting, re-entrancy guard, and indoor immunity verified in Godot 4.7 (`mode: "editor"`).
**Deliverables:** [`scripts/game_clock.gd`](../../scripts/game_clock.gd), [`scripts/clock_hud.gd`](../../scripts/clock_hud.gd), [`scenes/clock_hud.tscn`](../../scenes/clock_hud.tscn), [`scripts/scene_transition.gd`](../../scripts/scene_transition.gd), [`scripts/sleep_bed.gd`](../../scripts/sleep_bed.gd), [`scenes/kos_mc_room.tscn`](../../scenes/kos_mc_room.tscn), [`GOAL-008-CALENDAR-AND-SLEEP-CYCLE.md`](../development/features/GOAL-008-CALENDAR-AND-SLEEP-CYCLE.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 09 — Health, Stamina & Hunger Survival System
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-11)*
**Feature Condition:** BUILD
**Objective:** Implement the three survival stats (Health, Stamina, Hunger) with an independent survival timer, HUD bars, and confirmed drain/recovery rules.
**Current Condition:** `GameState` autoload, independent survival timer, stamina-shortage HP conversion, configurable sleep hunger depletion, modular `RecoveryProfile`s, and top-left `SurvivalHud` implemented and tested in Godot 4.7.
**Scope:**
- Approved `GameState` autoload (`scripts/game_state.gd`) tracking `health`, `stamina`, and `hunger` (`0–100`, initial `100`) + `SurvivalHud` (`scenes/survival_hud.tscn`).
- Independent survival timer (ticks indoors and outdoors, pauses during dialogue/game pause and `scene_transition`): `-1.0` Hunger per `10` min, `-2.0` Health per `10` min at `0` Hunger, and `1:1` shortage HP conversion when exceeding Stamina.
- Modular `RecoveryProfile` recovery (`NORMAL_SLEEP`: `06:00` wake, `100` STM, `+20` HP; `LATE_FAINT` at `23:00`: `07:00` wake, `50` STM, `-10` HP w/ `30` safeguard; `HEALTH_FAINT` at `0` HP: `07:00` wake in `kos_mc_room.tscn`, `30` HP, `50` STM) + `0.25x` reduced Hunger depletion over actual sleep duration.
**Out of Scope:** Eating food items (GOAL 11), doctor/hospital healing destination & fees (GOAL 13), hygiene (excluded).
**Dependencies:** GOAL 08.
**Implementation Tasks:**
1. Register approved `GameState` autoload in [`project.godot`](../../project.godot) with stat APIs, independent timer, and modular `RecoveryProfile`s.
2. Create top-left [`scenes/survival_hud.tscn`](../../scenes/survival_hud.tscn) / [`scripts/survival_hud.gd`](../../scripts/survival_hud.gd) with `0` warning states.
3. Integrate `SceneTransition` pause/sleep duration calculation and [`scripts/sleep_bed.gd`](../../scripts/sleep_bed.gd).
**Acceptance Criteria:**
- Hunger depletes indoors and outdoors independently of `GameClock`, pauses on dialogue/transitions, triggers `-2` Health/10m at `0`, converts Stamina shortages `1:1` into Health loss, and applies sleep/faint recovery cleanly without double-drain or recursive triggers.
**Testing Requirements:** Verify independent indoor/outdoor ticking, dialogue pause, Stamina shortage math, `0`-Hunger HP drain, normal sleep, `23:00` faint + safeguard, and `0`-HP faint re-entrancy in Godot 4.7.
**Deliverables:** [`scripts/game_state.gd`](../../scripts/game_state.gd), [`scenes/survival_hud.tscn`](../../scenes/survival_hud.tscn), [`scripts/survival_hud.gd`](../../scripts/survival_hud.gd), [`scripts/scene_transition.gd`](../../scripts/scene_transition.gd), [`scripts/sleep_bed.gd`](../../scripts/sleep_bed.gd), [`GOAL-009-HEALTH-STAMINA-HUNGER.md`](../development/features/GOAL-009-HEALTH-STAMINA-HUNGER.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 10 — Backpack Inventory & Item Stacking
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-11)*
**Feature Condition:** REFACTOR
**Objective:** Upgrade the existing `inventory/` prototype into a dynamic, stackable inventory system bound to `GameState` and displayed in a centered HUD `CanvasLayer`.
**Current Condition:** `ItemData` resource, `GameState` `12`-slot inventory (`max_stack = 10` + non-stackable slot isolation), Citampi-style `"Backpack Full!"` pickup toast, and centered `4×3` `Inv_UI` HUD implemented and tested in Godot 4.7.
**Scope:**
- `ItemData` resource ([`inventory/item_data.gd`](../../inventory/item_data.gd): `id`, `display_name`, `icon`, `category` Food/Gift/Clothing/Key/Material, `stackable`, `max_stack = 10`, `description`) with migrated [`apple.tres`](../../inventory/items/apple.tres) and [`wood.tres`](../../inventory/items/wood.tres).
- `GameState` `12`-slot backpack container with `add_item()`, `collect_item()`, `remove_item()`, `has_item()`, `get_item_count()`, non-stackable slot isolation, and stack merging up to `max_stack`.
- Centered `4×3` HUD `InvUI` inside `GameState`'s `InventoryHud` `CanvasLayer` (`layer = 3`) toggled by `"inventory"` (`I`) or `Escape`, showing stack counts, selection name/description, gameplay pause ownership (respecting dialogue/transition locks), and pickup/`"Backpack Full!"` toasts wired to [`scripts/apple_collectable.gd`](../../scripts/apple_collectable.gd).
**Out of Scope:** Eating/equipping item effects (GOAL 11 / GOAL 16), shop UI (GOAL 12), deletion of legacy `inventoy_item.gd` / `playerinv.tres` files.
**Dependencies:** GOAL 05, GOAL 09 (`GameState` container).
**Implementation Tasks:**
1. Create `ItemData` resource and migrate `apple.tres` / `wood.tres` while moving inventory state into `GameState`.
2. Detach `Inv_UI` from `player.tscn` into `InventoryHud` `CanvasLayer` with stack counts, selection details, pause ownership, and pickup toast feedback.
3. Wire `apple_collectable.gd` to `GameState.collect_item()` including Citampi-style full-backpack item removal + `"Backpack Full!"` warning.
**Acceptance Criteria:**
- Adding duplicate stackable items merges up to `10` per slot; non-stackable items use separate slots; toggling `I`/`Escape` pauses safely without colliding with dialogue/transitions; world items trigger pickup/`"Backpack Full!"` feedback and persist across scenes.
**Testing Requirements:** Verify stack overflow, non-stackable isolation, atomic remove, `I`/`Escape` pause ownership, dialogue/transition guards, world pickup/`"Backpack Full!"`, and scene persistence in Godot 4.7.
**Deliverables:** [`inventory/item_data.gd`](../../inventory/item_data.gd), [`scripts/game_state.gd`](../../scripts/game_state.gd), [`inventory/inv_ui.tscn`](../../inventory/inv_ui.tscn), [`inventory/inv_ui.gd`](../../inventory/inv_ui.gd), [`inventory/inv_ui_slot.tscn`](../../inventory/inv_ui_slot.tscn), [`inventory/inv_ui_slot.gd`](../../inventory/inv_ui_slot.gd), [`scripts/apple_collectable.gd`](../../scripts/apple_collectable.gd), [`GOAL-010-BACKPACK-INVENTORY.md`](../development/features/GOAL-010-BACKPACK-INVENTORY.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 11 — Food Consumption (Fridge & Auto-Breakfast deferred)
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-11)*
**Feature Condition:** BUILD
**Objective:** Allow the MC to eat food items from the backpack. Fridge storage and automatic breakfast are deferred to the Kontrakan housing goal (owner decision; the starting Kos room has no fridge).
**Current Condition:** `ItemData.hunger_restore` / `stamina_restore`, `GameState.consume_food_at_slot()`, and an Eat button + `E`/`Enter` hotkey in `InvUI` are implemented; only the apple (+15 HNG, +5 STM) is edible. See [`GOAL-011-FOOD-CONSUMPTION.md`](../development/features/GOAL-011-FOOD-CONSUMPTION.md).
**Scope:**
- Food metadata on `ItemData` (`hunger_restore`, `stamina_restore`).
- Use/Eat action in `InvUI` consuming 1 item and updating Hunger/Stamina; blocked with "Already Full!" when nothing would be restored.
**Out of Scope:** Fridge storage and automatic breakfast (moved to Kontrakan goal), spouse breakfast (GOAL 31), cooking system.
**Dependencies:** GOAL 09, GOAL 10.
**Acceptance Criteria:**
- Eating food restores the configured Hunger/Stamina and removes 1 unit; eating at full stats is blocked without consuming.
**Testing Requirements:** Manual eating via button and hotkey, full-stats guard, non-food item, and starvation-drain stop verified in Godot 4.7.
**Deliverables:** Food consumption logic, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** SMALL

---

## 7. Ordered Feature Goals — Economy & Progression

### GOAL 12 — Currency Wallet & Starter *Warung* Shop
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-11)*
**Feature Condition:** BUILD
**Objective:** Introduce the fictional currency wallet (**Receh / `RCH`**), HUD cash display, and a functional *warung* shop to purchase food and drinks.
**Current Condition:** `GameState` wallet (`150 RCH` initial, `can_afford`, `spend`, `earn`, `set_money`, atomic `purchase_item`), top-right `WalletPanel`, `4` custom `16×16` *warung* items (`Air Mineral`, `Kopi Hitam`, `Mie Instan`, `Nasi Bungkus` + `Apple`), `WarungShopInteractable`, and `WarungShopUI` implemented and tested in Godot 4.7.
**Scope:**
- Persistent `Receh (RCH)` currency wallet in [`scripts/game_state.gd`](../../scripts/game_state.gd) (`set_money` / `reset_wallet` save-ready, atomic `purchase_item` checking affordability + `can_add_item` capacity) + top-right `WalletPanel` in [`scenes/clock_hud.tscn`](../../scenes/clock_hud.tscn).
- `buy_price` metadata on `ItemData` + five *warung* food/drink items (`Air Mineral 15`, `Apple 15`, `Kopi Hitam 20`, `Mie Instan 25`, `Nasi Bungkus 35 RCH`).
- Starter *warung* storefront `Interactable` in [`scenes/world.tscn`](../../scenes/world.tscn) opening centered `WarungShopUI` (`1` item per Buy click, mutually guarded against Backpack/Dialogue/Transition overlap).
**Out of Scope:** Event-driven inflation (GOAL 27), selling items, quantity selector, clothing shop (GOAL 16).
**Dependencies:** GOAL 10, GOAL 11.
**Acceptance Criteria:**
- Purchases validate affordability and backpack capacity atomically (`Buy` × 1), wallet updates HUD and persists across scenes, and Shop/Inventory/Dialogue never open over each other.
**Testing Requirements:** Verify atomic purchase guards, live Buy flow, modal/pause guards, and cross-scene wallet persistence in Godot 4.7.
**Deliverables:** [`scripts/game_state.gd`](../../scripts/game_state.gd), [`scenes/clock_hud.tscn`](../../scenes/clock_hud.tscn), [`scripts/clock_hud.gd`](../../scripts/clock_hud.gd), [`scripts/warung_shop.gd`](../../scripts/warung_shop.gd), [`scenes/warung_shop_ui.tscn`](../../scenes/warung_shop_ui.tscn), [`scripts/warung_shop_ui.gd`](../../scripts/warung_shop_ui.gd), `arts/items/*.png`, `inventory/items/*.tres`, [`GOAL-012-CURRENCY-AND-WARUNG-SHOP.md`](../development/features/GOAL-012-CURRENCY-AND-WARUNG-SHOP.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 13 — Clinic Doctor Healing & Reusable Debt Ledger
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-11)*
**Feature Condition:** BUILD
**Objective:** Provide a neighborhood clinic interior with manual doctor healing, redirect `HEALTH_FAINT` emergency recovery to the clinic with partial/unpaid fee billing, and establish a reusable `GameState` Debt Ledger foundation.
**Current Condition:** `scenes/clinic_interior.tscn` (`TimeMode.INDOOR`), `world.tscn` clinic entrance (`ClinicEntranceDoor` / `StreetClinicSpawn`), `ClinicDoctorInteractable`, `ClinicDoctorUI` (healing + medical debt repayment), `HEALTH_FAINT` clinic recovery + `25 RCH` billing, and reusable `GameState` Debt Ledger (`add_debt`, strict `pay_debt` / `pay_debt_by_source`, safe-copy queries, live overdue checks) implemented and tested in Godot 4.7. See [`GOAL-013-Clinic-Healing-and-Debt-Ledger.md`](../development/features/GOAL-013-Clinic-Healing-and-Debt-Ledger.md).
**Scope:**
- Dedicated neighborhood clinic interior (`scenes/clinic_interior.tscn`) + `ClinicEntranceDoor` in `world.tscn` with doctor reception, examination bed, medicine cabinet, waiting seats, and exit back to street.
- Manual doctor healing (`[E] Clinic Doctor`, fee `max(5, ceil((max_health - current_health) * 0.25))`, `0` when full) and `ClinicDoctorUI` modal with **Treat**, **Pay Medical Debt**, and **Close**.
- `HEALTH_FAINT` redirected to `clinic_interior.tscn` (`ClinicRecoverySpawn`, `07:00`, `30` HP, `50` Stamina, `25 RCH` emergency fee paid up to available cash with unpaid remainder recorded as `clinic_emergency` debt with a `5`-day grace period).
- Reusable `GameState` Debt Ledger with single active merged record per source, strict non-clamping atomic `pay_debt()` / `pay_debt_by_source()`, safe-copy queries, and live overdue calculation compatible with future Reputation systems.
**Out of Scope:** Public Reputation, Friendship, Employment, NPC Personality, debt interest, and hospital night-cycle service (GOAL 24).
**Dependencies:** GOAL 09, GOAL 12.
**Implementation Tasks:**
1. Create clinic interior art/TileSet, `scenes/clinic_interior.tscn`, `ClinicDoctorInteractable`, and `world.tscn` clinic entrance.
2. Implement reusable Debt Ledger, `GameClock` day-index helpers, and `HEALTH_FAINT` clinic recovery + emergency billing in `GameState` & `SceneTransition`.
3. Build `ClinicDoctorUI` modal (`Treat` + `Pay Medical Debt`) with mutual modal exclusion and run full runtime/regression tests.
**Acceptance Criteria:**
- Manual healing charges exact scaled fee (`min 5 RCH`), rejects insufficient cash without mutating state, `HEALTH_FAINT` always recovers MC to clinic at `07:00` and records unpaid balance as 5-day grace medical debt, and `pay_debt()` validates strictly and updates live overdue status atomically.
**Testing Requirements:** Test manual healing, insufficient cash, `HEALTH_FAINT` pre/post-midnight recovery & billing, strict `pay_debt` / `pay_debt_by_source`, safe-copy immutability, live overdue/merge semantics, and `NORMAL_SLEEP` / `LATE_FAINT` / modal regressions in Godot 4.7.
**Deliverables:** [`scenes/clinic_interior.tscn`](../../scenes/clinic_interior.tscn), [`scripts/clinic_interior.gd`](../../scripts/clinic_interior.gd), [`scripts/clinic_doctor.gd`](../../scripts/clinic_doctor.gd), [`scenes/clinic_doctor_ui.tscn`](../../scenes/clinic_doctor_ui.tscn), [`scripts/clinic_doctor_ui.gd`](../../scripts/clinic_doctor_ui.gd), [`resources/tilesets/clinic_interior_tileset.tres`](../../resources/tilesets/clinic_interior_tileset.tres), `arts/environment/clinic_interior_sheet.png`, `arts/characters/doctor/doctor_idle.png`, [`scripts/game_state.gd`](../../scripts/game_state.gd), [`scripts/game_clock.gd`](../../scripts/game_clock.gd), [`scripts/scene_transition.gd`](../../scripts/scene_transition.gd), [`GOAL-013-Clinic-Healing-and-Debt-Ledger.md`](../development/features/GOAL-013-Clinic-Healing-and-Debt-Ledger.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 14 — Job Application & Shift Trigger Framework
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-11)*
**Feature Condition:** BUILD
**Objective:** Create the data-driven job structure (`JobData`), hiring state, and workplace shift-entry checks (open hours, stamina, global daily shift limit, firing status, and outfit compatibility hook).
**Current Condition:** `JobData`, `resources/jobs/waiter_job.tres` (`08:00–17:00` shift, `08:00–09:00` check-in window, `40 RCH`, `20 STM`), `GameState` employment/shift APIs (global 1-shift/day limit, permanent firing, 5 outcomes, duplicate-start/completion guards), `GameClock.advance_to_time()`, `WorkplaceInteractable` at the empty teal storefront in `world.tscn`, `JobApplicationUI`, and `job_shift_stub.tscn` implemented and tested in Godot 4.7. See [`GOAL-014-JOB-APPLICATION-AND-SHIFT-FRAMEWORK.md`](../development/features/GOAL-014-JOB-APPLICATION-AND-SHIFT-FRAMEWORK.md).
**Scope:**
- `JobData` resource (`job_id`, shift hours, `stamina_cost`, `base_pay`, `required_outfit_id` / `min_reputation` compatibility hooks, `max_warnings`, `minigame_scene`, return marker).
- Workplace `Interactable` & compact `JobApplicationUI` modal checking employment, global 1-shift/day limit, shift window, stamina requirement, and permanent firing status.
- Shared shift evaluator advancing clock cleanly to shift end (`GameClock.advance_to_time`) and resolving Full Pay, Reduced Pay, No Pay, Warning, and Fired via `job_shift_stub.tscn`.
**Out of Scope:** Actual playable minigame mechanics (GOAL 15), outfit shop (GOAL 16), Reputation/Friendship systems, job reinstatement.
**Dependencies:** GOAL 07, GOAL 09, GOAL 12.
**Implementation Tasks:**
1. Define `JobData` resource, `waiter_job.tres`, `GameClock.advance_to_time()`, and employment/shift state in `GameState`.
2. Build `WorkplaceInteractable` in `world.tscn`, `JobApplicationUI` modal, and `job_shift_stub.tscn` outcome tester.
**Acceptance Criteria:**
- Shift entry rejects wrong hours, insufficient stamina, daily repeat shifts, or fired status before mutating state; valid completion advances clock cleanly (including across midnight) and applies exact salary/warnings without double payouts.
**Testing Requirements:** Test valid shift, out-of-hours rejection, insufficient stamina, global 1-shift/day limit, all 5 outcomes, midnight rollover, duplicate guards, and regressions in Godot 4.7.
**Deliverables:** [`scripts/job_data.gd`](../../scripts/job_data.gd), [`resources/jobs/waiter_job.tres`](../../resources/jobs/waiter_job.tres), [`scripts/workplace_interactable.gd`](../../scripts/workplace_interactable.gd), [`scenes/job_application_ui.tscn`](../../scenes/job_application_ui.tscn), [`scripts/job_application_ui.gd`](../../scripts/job_application_ui.gd), [`scenes/job_shift_stub.tscn`](../../scenes/job_shift_stub.tscn), [`scripts/job_shift_stub.gd`](../../scripts/job_shift_stub.gd), [`scripts/game_state.gd`](../../scripts/game_state.gd), [`scripts/game_clock.gd`](../../scripts/game_clock.gd), [`scenes/world.tscn`](../../scenes/world.tscn), [`GOAL-014-JOB-APPLICATION-AND-SHIFT-FRAMEWORK.md`](../development/features/GOAL-014-JOB-APPLICATION-AND-SHIFT-FRAMEWORK.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 15 — First Job Minigame (Restaurant Waiter)
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-14)*
**Feature Condition:** BUILD
**Objective:** Implement Negeri Kelabu's first real-time profession minigame—Restaurant Waiter—following the approved GDD workflow.
**Current Condition:** Self-contained `32×32` `Restoran Kelabu` interior (`scenes/waiter_minigame.tscn`, `TimeMode.INDOOR`), 4 numbered tables (`WaiterTable`), `KitchenPassStation`, `TrashBinStation`, 4 menu dishes (*Nasi Goreng*, *Mie Goreng*, *Soto Ayam*, *Es Teh*), `28s` patience meters, `90s` shift countdown, `SummaryHud`, and GOAL 14 outcome evaluation (`waiter_job.tres`) implemented and tested in Godot 4.7. See [`GOAL-015-WAITER-MINIGAME.md`](../development/features/GOAL-015-WAITER-MINIGAME.md).
**Scope:**
- Self-contained Waiter minigame scene (`90` real-time seconds, `TimeMode.INDOOR`): take customer orders (`E`), submit to Kitchen Pass (`2.8s` cook), pick up `1` dish at a time, deliver to matching table (or discard at Trash Bin), and prioritize by green/yellow/red customer patience.
- Maps `(served_count / total_orders_generated)` performance % to GOAL 14's `complete_shift()` evaluator (`75–100%` Full Pay, `45–74%` Reduced Pay, `25–44%` No Pay, `10–24%` Warning, `<10%` Fired) and returns MC to `WaiterWorkplaceSpawn` at `17:00`.
**Out of Scope:** Chef minigame, factory minigame, illegal jobs (deferred to Goals 25–26), outfit gating (`GOAL 16`).
**Dependencies:** GOAL 14.
**Implementation Tasks:**
1. Create restaurant pixel-art sheet/TileSet (`restaurant_interior_sheet.png`, `restaurant_interior_tileset.tres`) and isolated `waiter_minigame.tscn` (`WaiterTable`, `WaiterStation`, `WaiterHud`, `SummaryHud`).
2. Wire `waiter_job.tres` (`minigame_scene`) to `waiter_minigame.tscn` while preserving `job_shift_stub.tscn` and verify all outcomes & regressions.
**Acceptance Criteria:**
- Player can play a complete 90-second Waiter shift from start to finish; performance % produces distinct salary/warning/fired outcomes via GOAL 14 and advances time cleanly to `17:00`.
**Testing Requirements:** Test customer arrivals, duplicate order guard, kitchen cooking, 1-dish carry limit, wrong-table/trash handling, walkouts, all 5 thresholds, 90s summary pause, single `complete_shift()` return, and GOAL 13–14 regressions in Godot 4.7.
**Deliverables:** [`scenes/waiter_minigame.tscn`](../../scenes/waiter_minigame.tscn), [`scripts/waiter_minigame.gd`](../../scripts/waiter_minigame.gd), [`scripts/waiter_table.gd`](../../scripts/waiter_table.gd), [`scripts/waiter_station.gd`](../../scripts/waiter_station.gd), [`resources/tilesets/restaurant_interior_tileset.tres`](../../resources/tilesets/restaurant_interior_tileset.tres), `arts/environment/restaurant_interior_sheet.png`, [`resources/jobs/waiter_job.tres`](../../resources/jobs/waiter_job.tres), [`GOAL-015-WAITER-MINIGAME.md`](../development/features/GOAL-015-WAITER-MINIGAME.md), `CHANGELOG.md`.
**Estimated Complexity:** HIGH

---

### GOAL 16 — Clothing & Costume Shop
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-14)*
**Feature Condition:** BUILD
**Objective:** Allow the MC to buy outfits and change clothing, fulfilling job outfit prerequisites.
**Current Condition:** Separate 40-frame pixel-art outfit sprite sets (`waiter_uniform`, `dark_jacket`), `ItemData.outfit_id`, `GameState` central outfit API (`equip_outfit`, `unequip_outfit`, `outfit_changed`), `Player` dynamic `SpriteFrames` swapping across transitions, **Toko Baju Kelabu** (`ClothingShopInteractable` in `world.tscn` reusing `WarungShopUI`), Backpack `Equip`/`Unequip`, room `WardrobeInteractable` + `WardrobeUI` in `kos_mc_room.tscn`, and `waiter_job.tres` (`required_outfit_id = &"waiter_uniform"`) implemented and tested in Godot 4.7. See [`GOAL-016-CLOTHING-AND-COSTUME-SHOP.md`](../development/features/GOAL-016-CLOTHING-AND-COSTUME-SHOP.md).
**Scope:**
- Outfit `ItemData` (`outfit_id`, `CLOTHING`, `stackable = false`) + separate `4`-dir `idle`/`walk` pixel-art sprite sets on `player.tscn` (`equipped_outfit_id` in `GameState`).
- **Toko Baju Kelabu** storefront in `world.tscn` reusing `WarungShopUI` (`Waiter Uniform 45 RCH`, `Dark Jacket 60 RCH`, no auto-equip on purchase) + equip/unequip via both **Backpack (`InvUI`)** and **Wardrobe (`WardrobeUI` in `kos_mc_room.tscn`)**.
- Wired `waiter_job.tres` (`required_outfit_id = &"waiter_uniform"`) using existing GOAL 14 `can_start_shift()` validation.
**Out of Scope:** Full character creator, clothing durability/stats, large clothing catalogs, save/load disk persistence.
**Dependencies:** GOAL 01, GOAL 10, GOAL 12, GOAL 14.
**Implementation Tasks:**
1. Create pixel-art `waiter_uniform` and `dark_jacket` 4-direction sprite variants + `16×16` icons and `ItemData` resources.
2. Implement `GameState` outfit API, `Player` `SpriteFrames` swap, Backpack `Equip`/`Unequip`, `WardrobeUI` in `kos_mc_room.tscn`, **Toko Baju Kelabu** in `world.tscn`, and `waiter_job.tres` uniform gate.
**Acceptance Criteria:**
- Buying clothing leaves it unequipped in inventory; equipping via Backpack or Wardrobe updates MC visuals across all 4 directions and scene transitions; `waiter_job` rejects shifts without `waiter_uniform` equipped and accepts shifts once worn.
**Testing Requirements:** Verify purchases, non-stackable slots, Backpack & Wardrobe equip/unequip, invalid/unowned rejections, all-direction animations, scene-transition persistence, waiter outfit gate, and GOAL 13–15 regressions in Godot 4.7.
**Deliverables:** `arts/characters/outfits/*`, `arts/items/{waiter_uniform,dark_jacket}.png`, `inventory/items/{waiter_uniform,dark_jacket}.tres`, [`scripts/player.gd`](../../scripts/player.gd), [`scripts/game_state.gd`](../../scripts/game_state.gd), [`inventory/inv_ui.gd`](../../inventory/inv_ui.gd), [`scripts/wardrobe_interactable.gd`](../../scripts/wardrobe_interactable.gd), [`scenes/wardrobe_ui.tscn`](../../scenes/wardrobe_ui.tscn), [`scripts/wardrobe_ui.gd`](../../scripts/wardrobe_ui.gd), [`scenes/world.tscn`](../../scenes/world.tscn), [`scenes/kos_mc_room.tscn`](../../scenes/kos_mc_room.tscn), [`resources/jobs/waiter_job.tres`](../../resources/jobs/waiter_job.tres), [`GOAL-016-CLOTHING-AND-COSTUME-SHOP.md`](../development/features/GOAL-016-CLOTHING-AND-COSTUME-SHOP.md), `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### Corrective Milestone (Post-GOAL 16) — Inventory & Equipment Revamp
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-14)*
**Feature Condition:** REFACTOR / REBUILD
**Objective:** Fix Backpack input/selection defects, separate equipped clothing into dedicated `GameState` Equipment storage synchronized with `WardrobeUI`, and redesign `InvUI` into a Harvest Moon: Back to Nature–inspired split Backpack & Equipment screen with live Character Preview, `Pakaian` (`BODY`) slot, drag-and-drop, and HUD visibility management.
**Current Condition:** Completed across Phases 2A–2D in Godot 4.7. Supersedes GOAL 16's original stay-in-Backpack rule (`EquipSlot.BODY` items now move out of the 12-slot Backpack into Equipment) and removes LMB from `ui_accept` so only explicit focused/clicked buttons or valid drag-and-drop execute item actions. See [`REVAMP-INVENTORY-AND-EQUIPMENT.md`](../development/features/REVAMP-INVENTORY-AND-EQUIPMENT.md).
**Scope:**
- **Phase 2A (Input & Selection):** Removed LMB from `ui_accept` (`project.godot`), preserved `dialogueNPC.gd` mouse/keyboard advance, enabled 12-slot click selection + `WASD`/Arrow grid navigation + `Tab` focus cycling, cleared button focus on empty/non-action clicks, hid world prompts on pause (`InteractionDetector`), and blocked Inventory opening during active `WaiterMinigameScene`.
- **Phase 2B (Equipment Backend & Wardrobe Sync):** Added `ItemData.EquipSlot` (`HEAD`, `BODY`, `LEGS`, `FOOTWEAR`), dedicated `_equipment_slots` in `GameState` (`BODY` functional; other slots backend-only), atomic in-place swaps even at `12/12` Backpack capacity, `backpack_full` unequip protection, and `WardrobeUI` parity.
- **Phase 2C (Redesigned Split UI, Drag-and-Drop & HUD Visibility):** Built `296×156` split `InvUI` with `1:1` live Character Preview, single `Pakaian` (`BODY`) `EquipSlotUI`, `22×22` `4×3` Backpack grid + unobstructed `PickupToast`, Backpack↔`Pakaian` drag-and-drop, and `ClockHud` / `SurvivalHud` visibility snapshotting across open/close/transitions.
**Acceptance Criteria:**
- All 12 Backpack slots select cleanly via mouse/WASD/Arrows without accidental `Eat`/`Equip` calls; drag-and-drop and explicit buttons move/swap clothing atomically while preserving 12-slot capacity; HUDs hide cleanly on open and restore on close/transition; UID cache and GOAL 10–16 regressions pass with 0 runtime errors/warnings.
**Deliverables:** [`project.godot`](../../project.godot), [`inventory/item_data.gd`](../../inventory/item_data.gd), `inventory/items/{waiter_uniform,dark_jacket}.tres`, [`inventory/inv_ui.gd`](../../inventory/inv_ui.gd), [`inventory/inv_ui.tscn`](../../inventory/inv_ui.tscn), [`inventory/inv_ui_slot.gd`](../../inventory/inv_ui_slot.gd), [`inventory/inv_ui_slot.tscn`](../../inventory/inv_ui_slot.tscn), [`inventory/equip_slot_ui.gd`](../../inventory/equip_slot_ui.gd), [`inventory/equip_slot_ui.tscn`](../../inventory/equip_slot_ui.tscn), [`scripts/game_state.gd`](../../scripts/game_state.gd), [`scripts/game_clock.gd`](../../scripts/game_clock.gd), [`scripts/wardrobe_ui.gd`](../../scripts/wardrobe_ui.gd), [`scripts/interaction_detector.gd`](../../scripts/interaction_detector.gd), [`dialogues/dialogueNPC.gd`](../../dialogues/dialogueNPC.gd), [`REVAMP-INVENTORY-AND-EQUIPMENT.md`](../development/features/REVAMP-INVENTORY-AND-EQUIPMENT.md), `CHANGELOG.md`.

---

## 8. Ordered Feature Goals — NPC & Social Life

### GOAL 17 — Ambient NPC System
**Status:** VERIFIED / COMPLETED *(Approved by project owner on 2026-12-14)*
**Feature Condition:** REBUILD
**Objective:** Replace the `NPC1` random-wander prototype with lightweight, density-capped unnamed Ambient NPCs carrying 2–3 generic town lines.
**Current Condition:** Replaced `NPC1` instance in [`scenes/world.tscn`](../../scenes/world.tscn) with `AmbientNpcSpawner` (`max_npcs = 3`: 2 wandering + 1 standing) and 3 original `92×92` Indonesian citizen variants (`arts/characters/ambient/variant_01..03/`), rotating `1–2`-line `"Warga"` town dialogue (`dialogues/json/ambient_npc_chats.json`), walkable `roam_bounds` + doorway exclusion zones, and pause-safe behavior. Legacy `NPC1.*` files remain preserved on disk. See [`GOAL-017-AMBIENT-NPC-SYSTEM.md`](../development/features/GOAL-017-AMBIENT-NPC-SYSTEM.md).
**Scope:**
- `AmbientNPC` scene with clean walk/idle pathing, 2–3 random generic dialogue lines, and per-district spawn cap.
- No character-roster entry or relationship tracking.
**Out of Scope:** Living NPC schedules, branching choices, gifting.
**Dependencies:** GOAL 04, GOAL 05.
**Implementation Tasks:**
1. Build `AmbientNPC` scene with valid 4-way animation fallback and generic line array.
2. Add simple spawner/placement enforcing per-district density limits.
**Acceptance Criteria:**
- Ambient NPCs roam naturally without animation errors and show rotating generic lines on interaction.
**Testing Requirements:** Runtime check in starter district verifying animation names and non-crowded spawning.
**Deliverables:** `arts/characters/ambient/variant_01..03/`, `resources/npcs/ambient_variant_01..03.tres`, [`scenes/ambient_npc.tscn`](../../scenes/ambient_npc.tscn), [`scripts/ambient_npc.gd`](../../scripts/ambient_npc.gd), [`scripts/ambient_npc_spawner.gd`](../../scripts/ambient_npc_spawner.gd), [`scripts/ambient_npc_spawn_point.gd`](../../scripts/ambient_npc_spawn_point.gd), [`dialogues/json/ambient_npc_chats.json`](../../dialogues/json/ambient_npc_chats.json), [`dialogues/dialogueNPC.gd`](../../dialogues/dialogueNPC.gd), [`dialogues/dialogue.tscn`](../../dialogues/dialogue.tscn), [`scenes/npc_dialogue.gd`](../../scenes/npc_dialogue.gd), [`scenes/world.tscn`](../../scenes/world.tscn), [`GOAL-017-AMBIENT-NPC-SYSTEM.md`](../development/features/GOAL-017-AMBIENT-NPC-SYSTEM.md), `CHANGELOG.md`.
**Estimated Complexity:** LOW

---

### GOAL 18 — Living NPC Foundation & Daily Schedules
**Status:** VERIFIED / COMPLETED
**Feature Condition:** BUILD
**Objective:** Implement named Living NPCs (`NpcProfile`) whose locations and activities change deterministically with `GameClock` day phases/times.
**Current Condition:** Approved and completed (`2026-12-15`): `NpcManager` autoload, `NpcProfile`/`NpcScheduleEntry` data resources, `NpcAnchor`/`NpcSceneHost`, `LivingNPC` actor, and starter schedules/sprites for `Bu Sari` and `Raka` across `scenes/world.tscn` and `scenes/kos_courtyard.tscn` passed `41/41` GOAL 18 automated tests, `49/49` deep review tests, GOAL 13–17 regressions, and clean live Godot 4.7 verification (`0` errors, `0` warnings).
**Scope:**
- `NpcProfile` resource (ID, display name, schedule entries mapping `(day_phase / time)` → district + anchor/behavior).
- Implement 1–2 starter Living NPCs (e.g., *warung* owner or coworker) appearing at scheduled anchors when their district is loaded.
**Out of Scope:** Gifting/romance (GOAL 20), random life changes (prohibited by GDD).
**Dependencies:** GOAL 06, GOAL 07, GOAL 17.
**Implementation Tasks:**
1. Create `NpcProfile` resource and schedule resolver hooked to `GameClock` phase changes.
2. Spawn/position Living NPCs cleanly when entering a district.
**Acceptance Criteria:**
- Named NPC appears at different scheduled spots in Morning vs. Evening and persists cleanly across district transitions.
**Testing Requirements:** Advance clock across phases and enter/exit *kontrakan* to confirm schedule accuracy in Godot 4.7.
**Deliverables:** `NpcProfile`, `LivingNPC` scene/controller, 1–2 starter profiles, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 19 — Semi-Interactive Dialogue System
**Status:** VERIFIED / COMPLETED
**Feature Condition:** REFACTOR
**Objective:** Upgrade the existing `dialogues/dialogue.tscn` system to support both Automatic Dialogue and Interactive choice-based responses.
**Current Condition:** Approved and completed (`2026-12-15`): semi-interactive `dialogueNPC.gd` / `ChoiceContainer`, schema validator, pause ownership (`GameState`), clean Indonesian `npc_chats.json`, and context-aware (`scene_path`, `anchor_id`, `day_phase`) conversations for `Bu Sari` and `Raka` passed `28/28` Phase 1 + `32/32` Phase 2 tests, GOAL 13–18 regressions, and live Godot 4.7 checks (`0` errors, `0` warnings).
**Scope:**
- JSON dialogue schema supporting sequential lines, speaker names, conditional variants (location/relationship), and optional choice buttons emitting selected branch IDs.
- Safe JSON validation and clean `SceneTree` / `GameClock` pause handling.
**Out of Scope:** Relationship point math (GOAL 20), full prologue cutscenes (GOAL 30).
**Dependencies:** GOAL 05, GOAL 07, GOAL 18.
**Implementation Tasks:**
1. Add choice button container to `dialogue.tscn` and update `dialogueNPC.gd` (or refactored `DialogueUI`).
2. Author clean Indonesian starter dialogue replacing `npc_chats.json` meme text.
**Acceptance Criteria:**
- Automatic dialogue plays straight through without prompts; interactive nodes display choices that branch cleanly and trigger expected outcomes.
**Testing Requirements:** Test both automatic and choice-branching conversations in Godot 4.7 with zero errors.
**Deliverables:** Upgraded `DialogueUI` scene/script, clean JSON dialogue data, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 20A — Separate Hotbar Storage Refactor
**Status:** VERIFIED / COMPLETED
**Feature Condition:** REFACTOR
**Objective:** Refactor `GameState` inventory storage to support separate Backpack (`12` slots) and Hotbar (`6` slots) containers with shared atomic transfer/merge/swap APIs before adding Hotbar UI & gifting.
**Current Condition:** Approved and completed (`2026-12-15`): independent `_hotbar_slots` (`6`), `ContainerType`, shared container helpers, atomic `transfer_slot()`, cross-container `has_item()`/`get_item_count()`/`remove_item()`, and `consume_food_in_container()` implemented in `scripts/game_state.gd` (`29/29` GOAL 20A tests and full GOAL 10–19 regressions passed).

### GOAL 20B — Persistent Hotbar HUD, Quick Transfers & Quick-Use Controls
**Status:** VERIFIED / COMPLETED
**Feature Condition:** BUILD
**Objective:** Expose the `6`-slot Hotbar via a persistent bottom gameplay HUD (`HotbarHud`), synced Backpack↔Hotbar transfer controls (`Shift+Click`, `To Hotbar`/`To Backpack`, Drag-and-Drop) inside `Inv_UI`, and `1–6` / scroll / `F` + Right-Click `FOOD`-only quick-use while preserving `E` for interactions.
**Current Condition:** Approved and completed (`2026-12-15`): `HotbarHud` (`scenes/hotbar_hud.tscn`), `hotbar_1`..`hotbar_6` + `quick_use` (`F`) inputs, adaptive `296×175 px` `Inv_UI` Hotbar integration, and dynamic `PickupToast` placement passed `25/25` GOAL 20B tests, all GOAL 13–20A regressions, and clean live Godot 4.7 verification (`0` errors, `0` warnings).

### GOAL 20 — NPC Relationships & Daily Gifting
**Status:** VERIFIED / COMPLETED
**Feature Condition:** BUILD
**Objective:** Track Living NPC relationship tiers, enable 1-gift-per-day mechanics with preference discovery, Dating Unlock Flower transitions, Thread Indicator, and 3-tab `Inv_UI` integration.
**Current Condition:** Approved and completed (`2026-12-16`): added `Syera` (`romance_capable`), `4` starter gift items (`Cokelat`, `Mainan`, `Kue Stroberi`, `Bunga Mawar`) + outdoor pickups, complete `GameState` Friendship/demotion/MAX/flower/milestone/discovery state machine, drag-gated `HotbarHud` world gifting reusing `InteractionDetector` range, `12`-stage Red Thread of Destiny indicators on `LivingNPC` dialogue, and `Inventory`/`Pertemanan`/`Hadiah` tabs in `Inv_UI` (`69/69` GOAL 20C assertions, all GOAL 13–20B regressions, and live Godot 4.7 verification passed). Documented in [`features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md).
**Scope:**
- Relationship points & tiers (*Stranger → Acquaintance → Close → Friend*) per Living NPC in `GameState`.
- Gift interaction (max 1 gift/NPC/day, resetting each day) applying preference modifiers and tailored dialogue reaction.
- Character Roster UI listing Living NPCs (excluding Ambient NPCs) and relationship status.
**Out of Scope:** Romance & marriage (GOAL 31), family events (GOAL 28).
**Dependencies:** GOAL 10, GOAL 18, GOAL 19.
**Implementation Tasks:**
1. Add relationship & `gifted_today` state to `GameState` + daily reset hook.
2. Wire gift prompt when holding/selecting giftable items and build Roster UI panel.
**Acceptance Criteria:**
- Gifting updates relationship tier based on preference, blocks a second gift the same day, resets next day, and updates Roster UI.
**Testing Requirements:** Verify daily gift cap, preference reactions, and day-rollover reset in Godot 4.7.
**Deliverables:** Relationship manager, gifting flow, Roster UI, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

## 9. Ordered Feature Goals — Main Story, Hardcore Loop & Vertical Slice Completion

### GOAL 21 — Main Debt & Monthly Installment System
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Implement the early-game *pinjol* debt pressure: monthly installments with interest, 1 late-payment grace consequence, and Game Over on repeated default.
**Current Condition:** No debt state, billing check, grace handling, or Game Over screen exists.
**Scope:**
- Debt balance, monthly due date check, interest calculation, and Debt Status HUD/UI view.
- **First missed payment:** triggers grace consequence event (cash/item/reputation penalty) and rolls remaining balance into next month.
- **Subsequent missed payment:** triggers Game Over / bad ending screen.
- **Debt cleared:** unlocks debt-free status without ending the game.
**Out of Scope:** Ordinary bankruptcy Game Over (prohibited by GDD), post-debt marriage arcs (GOAL 31).
**Dependencies:** GOAL 08, GOAL 12, GOAL 15 (requires confirmed debt principal, interest rate, and grace penalty).
**Implementation Tasks:**
1. Confirm debt numbers & grace penalty rules with owner (`UNDECIDED`).
2. Hook monthly deadline check into `GameClock` month-rollover.
3. Build payment prompt, grace consequence event, Game Over screen, and Debt Cleared notice.
**Acceptance Criteria:**
- Paying monthly installment reduces debt cleanly; 1st miss applies grace penalty and carries balance; 2nd miss triggers Game Over; paying off full debt clears status.
**Testing Requirements:** Fast-forward month-end tests for on-time payment, 1st grace miss, 2nd Game Over miss, and full payoff in Godot 4.7.
**Deliverables:** Debt system, Debt UI, Game Over scene, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 22 — Save & Load System (Completes Vertical Slice)
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Enable full versioned saving and loading across all vertical slice systems so players can save progress, quit, and resume seamlessly.
**Current Condition:** No save/load serialization or Title/Pause save menu exists.
**Scope:**
- Versioned JSON save/load (`save_version: 1`) in `user://saves/` covering calendar/clock, MC location/survival/outfit, backpack & fridge inventory, currency & debt, Living NPC relationships, and world flags.
- Simple Title Screen (New Game / Continue / Load) + Pause Menu Save button.
**Out of Scope:** Multiple cloud sync profiles, save migration from non-existent older versions.
**Dependencies:** GOAL 01–21 (all vertical slice state schemas active).
**Implementation Tasks:**
1. Implement `serialize()` / `deserialize()` on `GameClock` and `GameState`.
2. Build Title / Pause Save-Load UI and reload active district + MC spawn on Load.
**Acceptance Criteria:**
- Saving during gameplay, restarting the game, and loading restores exact time, cash, debt, inventory, stats, NPC relationships, and MC position with zero errors.
**Testing Requirements:** Full end-to-end Vertical Slice playthrough (multiple days, work, shop, NPC gift, save, restart, reload) in Godot 4.7.
**Deliverables:** Save/Load system, Title/Pause menu flow, Vertical Slice verification log, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

## 10. Ordered Feature Goals — Broader Base Game Expansion (Post-Vertical Slice)

### GOAL 23 — Multi-District Town & Region Unlocking
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Expand the starter world into modular, interconnected districts with unlock flags per `WORLD_DESIGN.md`.
**Current Condition:** Only 1 starter district planned in GOAL 04; district naming conflict (§9.2 vs §14.2) unresolved.
**Scope:**
- `DistrictData` resources for all confirmed town districts, inter-district transition portals, and locked-area gates triggered by story/economy/calendar flags.
**Out of Scope:** Slum illegal jobs (GOAL 26), dynamic world changes (GOAL 27).
**Dependencies:** GOAL 04, GOAL 06, GOAL 22 (and owner confirmation of canonical district list).
**Implementation Tasks:**
1. Confirm canonical district list with owner.
2. Build district scenes (`TileMapLayer`) and `DistrictData` registry with portal connections and lock checks.
**Acceptance Criteria:**
- Player traverses seamlessly between unlocked districts; locked districts block entry with clear feedback until trigger unlocks them.
**Testing Requirements:** Portal traversal and unlock-flag toggle test across all districts in Godot 4.7.
**Deliverables:** Modular district scenes & `DistrictData` resources, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** HIGH

---

### GOAL 24 — Hospital Night Service & Night Cycle (`23:00–05:00`)
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Implement the signature Hospital Night Cycle service (`10:00–15:00`, 1-day cooldown, `40% / 40% / 20%` outcomes) and `23:00–05:00` Night Cycle rules.
**Current Condition:** Not implemented; hospital fee, exact failure stamina loss, and cooldown unit remain `UNDECIDED`.
**Scope:**
- Physical hospital service `Interactable` restricted to `10:00–15:00`, requiring fee, enforcing 1-day cooldown across any attempt.
- Exact `40%` wake `00:00` (~5h), `40%` wake `01:00` (~4h), `20%` fail (no refund, significant Stamina reduction, no Night Cycle).
- Night mode `23:00–05:00`, `05:00` sleep waking ~`12:00` noon, or `05:00` fainting reverting automatically to normal daytime cycle.
**Out of Scope:** Night-only illegal jobs (GOAL 26).
**Dependencies:** GOAL 08, GOAL 09, GOAL 12, GOAL 23 (and owner confirmation of `UNDECIDED` fee/stamina/cooldown unit).
**Implementation Tasks:**
1. Confirm fee, exact stamina loss, and cooldown definition (`UNDECIDED`).
2. Implement hospital service UI, cooldown state, and midnight-crossing `GameClock` Night Cycle transitions.
**Acceptance Criteria:**
- All 3 outcomes (`00:00`, `01:00`, Fail) match probability/consequence rules; cooldown blocks re-use; `05:00` sleep vs. fainting reverts cleanly to normal cycle.
**Testing Requirements:** Deterministic probability-override tests for all 3 branches + 05:00 sleep/faint reversion in Godot 4.7.
**Deliverables:** Hospital night service & Night Cycle state machine, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** HIGH

---

### GOAL 25 — Additional Legal Job Minigames (Chef & Factory Worker)
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Add distinct profession minigames (Chef and Factory Worker) plus persistent career consequences (e.g., *Zona Nyaman* debuff or layoffs).
**Current Condition:** Not implemented beyond Waiter (GOAL 15).
**Scope:**
- Chef minigame (recipe steps, order queue, concurrent dishes) and Factory minigame (distinct industrial loop).
- Career tenure tracking and approved persistent consequence mechanics.
**Out of Scope:** Illegal jobs (GOAL 26).
**Dependencies:** GOAL 14, GOAL 15, GOAL 23.
**Implementation Tasks:**
1. Design and build Chef & Factory minigame scenes (distinct gameplay, never reskins).
2. Add tenure tracking and consequence triggers in `GameState`.
**Acceptance Criteria:**
- Both jobs offer genuinely distinct playable minigames and trigger persistent tenure consequences properly.
**Testing Requirements:** Playtest both minigames and consequence triggers in Godot 4.7.
**Deliverables:** Chef & Factory minigames, career tenure logic, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** HIGH

---

### GOAL 26 — Slum District & Illegal Job Track
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Implement illegal work options in the Slum/Night context with dedicated risk minigames, criminal record, reputation loss, and NPC fallout.
**Current Condition:** Not implemented; exact illegal job activities must stay within target rating (`PLANNED`).
**Scope:**
- Illegal job `JobData` + risk minigame(s) accessible via Slum/Night triggers.
- Capture/failure consequences: criminal record flag, reputation loss, and NPC dialogue/relationship impact.
**Out of Scope:** Rating-inappropriate explicit content.
**Dependencies:** GOAL 20, GOAL 23, GOAL 24.
**Implementation Tasks:**
1. Confirm exact illegal job theme/rating boundaries with owner.
2. Build illegal job minigame and wire narrative/social consequence flags.
**Acceptance Criteria:**
- Illegal jobs pay higher/different rewards while carrying verifiable risk of capture, criminal record, and NPC reactions.
**Testing Requirements:** Test success and caught/failure outcomes plus NPC reaction changes in Godot 4.7.
**Deliverables:** Illegal job minigame & consequence flags, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** HIGH

---

### GOAL 27 — Event-Driven World & Inflation System
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Implement scheduled and player-triggered permanent world changes (factory/shop ownership shifts, new restaurants, NPC moves) and event-driven price inflation.
**Current Condition:** Not implemented; `Economy` uses static base prices from GOAL 12.
**Scope:**
- Trigger evaluator running on calendar/player boundaries (`world_flags`, `price_modifiers`).
- Event-driven inflation modifying targeted item/rent/transport prices without random daily drift.
**Out of Scope:** Uncontrolled procedural simulation (prohibited by GDD).
**Dependencies:** GOAL 12, GOAL 21, GOAL 23.
**Implementation Tasks:**
1. Build trigger condition/action evaluator in `GameState`.
2. Wire shop/rent price lookup to `price_modifiers` and add district state hooks (open/closed/new owner).
**Acceptance Criteria:**
- Scheduled/player events permanently alter world state and targeted prices deterministically and persist across save/load.
**Testing Requirements:** Simulate calendar/player triggers and verify shop prices, world state, and save persistence in Godot 4.7.
**Deliverables:** World event & inflation system, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 28 — Delayed Family Letters & Events
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Introduce periodic letters and requests from the MC's family in the *kampung* after the initial city-settling months.
**Current Condition:** Not implemented; exact event list `UNDECIDED`.
**Scope:**
- Delayed mailbox/letter delivery trigger activating after configured initial months.
- Family letter UI + interactive response choices (e.g., send money / refuse) with delayed consequences.
**Out of Scope:** Visitable *kampung* map.
**Dependencies:** GOAL 12, GOAL 19, GOAL 27.
**Implementation Tasks:**
1. Confirm start month & starter family event list with owner.
2. Implement letter delivery trigger, UI, and choice outcome flags.
**Acceptance Criteria:**
- No family events fire during early grace months; after threshold, letters arrive with working choices and consequences.
**Testing Requirements:** Fast-forward calendar across early months to trigger threshold and test response branches in Godot 4.7.
**Deliverables:** Family letter system & UI, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 29 — Character Progression & Side Activities
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Implement approved character attributes (e.g., Strength/Stamina, Intelligence) and non-job activities (home vs. paid gym training, fishing, *nongkrong*).
**Current Condition:** Not implemented; final attribute list is explicitly `UNDECIDED`.
**Scope:**
- Attribute data in `GameState`, free home exercise vs. paid gym training efficiency, and 1–2 starter side activities.
**Out of Scope:** Unconfirmed speculative attributes.
**Dependencies:** GOAL 09, GOAL 12, GOAL 23 (and owner confirmation of final attribute list).
**Implementation Tasks:**
1. Lock final attribute list & training balance with owner.
2. Implement attribute gains, gym fee/efficiency vs. home cost, and side activity interactions.
**Acceptance Criteria:**
- Home training gives small gains for higher time/stamina; paid gym gives larger/more efficient gains; attributes affect eligible checks.
**Testing Requirements:** Compare home vs. gym stat/stamina/time deltas in Godot 4.7.
**Deliverables:** Attribute progression & side activity interactions, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 30 — Prologue & Custom Name Entry
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Build the brief opening prologue (*kampung* phone betrayal for illegal *pinjol*/*judol*) and MC name entry transitioning into Day 1 city arrival.
**Current Condition:** Not implemented; New Game skips straight into world.
**Scope:**
- Name input screen + brief skippable/concise prologue cutscene/dialogue initializing `mc_name` and initial debt.
**Out of Scope:** Full playable *kampung* exploration.
**Dependencies:** GOAL 19, GOAL 21, GOAL 22.
**Implementation Tasks:**
1. Author concise prologue script/cutscene and name-entry UI.
2. Connect New Game → Name Entry → Prologue → Day 1 *kontrakan* spawn.
**Acceptance Criteria:**
- Entering a custom name carries into dialogue/menus and seamlessly starts Day 1 with initial debt active.
**Testing Requirements:** Complete New Game flow through prologue into Day 1 gameplay in Godot 4.7.
**Deliverables:** Prologue & name-entry scenes, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** MEDIUM

---

### GOAL 31 — Home Ownership, Romance & Marriage
**Status:** NOT STARTED
**Feature Condition:** BUILD
**Objective:** Implement post-debt progression: purchasing a house, romance path with eligible Living NPCs, marriage, spouse automatic breakfast, and post-marriage challenges.
**Current Condition:** Not implemented; romanceable NPC roster is `UNDECIDED`.
**Scope:**
- House purchase milestone, romance tier & marriage trigger, spouse living-in behavior + automatic morning breakfast, and 1+ post-marriage household challenge event.
**Out of Scope:** Missing Friend late-game expansion (post-base-game update).
**Dependencies:** GOAL 11, GOAL 20, GOAL 21, GOAL 27.
**Implementation Tasks:**
1. Confirm marriageable NPCs and house purchase price with owner.
2. Implement house ownership transition, marriage event, spouse breakfast override, and post-marriage event hook.
**Acceptance Criteria:**
- Purchasing a house updates housing tier; marrying an eligible NPC moves them in, provides automatic morning breakfast, and enables post-marriage events.
**Testing Requirements:** Verify house purchase, marriage state transition, morning breakfast restore, and save/load persistence in Godot 4.7.
**Deliverables:** Housing ownership, romance/marriage & post-marriage events, feature doc, `CHANGELOG.md`.
**Estimated Complexity:** HIGH

---

### Optional Side Activity — *Jasa Warga* (Neighborhood Service App)
**Status:** IN PROGRESS (Milestones A, B, C, D & E [`E1–E6`] `VERIFIED / COMPLETED`; Milestone F `NOT STARTED`)
**Design Reference:** [`../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)
**Boundary:** Independent of `GOAL 22` Save/Load implementation (keeps runtime state JSON-compatible; no Save/Load hooks included until `GOAL 22`).
- **Milestone A — Core Data & Discovery Engine (`VERIFIED / COMPLETED`):** Data resources (`ServiceRequestData`, `ServiceRegionData`, `ServiceRewardData`, `PhoneTierData`, `ServiceRequestCategory`), injectable RNG & Weather adapter, `ServiceDiscoveryEngine`, `ServiceDiscoveryTrigger`, `NpcManager.get_npc_availability()`, regional caps, visit hysteresis, and `00:00` daily resets (`73/73` tests passed). Documented in [`features/MILESTONE-A-JASA-WARGA-DISCOVERY-ENGINE.md`](../development/features/MILESTONE-A-JASA-WARGA-DISCOVERY-ENGINE.md).
- **Milestone B — Request Lifecycle, Rewards & Shop Hooks (`VERIFIED / COMPLETED`):** Full request lifecycle (`discovered`, `accepted`, `ready_to_claim`, `completed`, `rejected`, `cancelled`, `expired`), completion-location & item-consumption guards, 9-point atomic multi-reward claim/rollback transactions, explicit finite vs. unlimited discount vouchers, deterministic voucher tie-breaking & cleanup, multi-unit pricing, `WarungShopUI` live discount refresh, and item-selling prerequisites with explicit non-sellables (`123/123` tests passed). Documented in [`features/MILESTONE-B-JASA-WARGA-LIFECYCLE-AND-REWARDS.md`](../development/features/MILESTONE-B-JASA-WARGA-LIFECYCLE-AND-REWARDS.md).
- **Milestone C — Phone Shell & `Jasa Warga` UI (`VERIFIED / COMPLETED`):** Bottom-left `PhoneHud` (`P` + badge) + non-blocking top-center discovery toast, centered 3-tab `PhoneAppUI` (`Tersedia`, `Aktif`, `Riwayat`) with no manual completion bypass, modal/pause isolation, and `OS.is_debug_build()` `F9` debug phone preview (`64/64` tests passed). Documented in [`features/MILESTONE-C-PHONE-SHELL-AND-JASA-WARGA-UI.md`](../development/features/MILESTONE-C-PHONE-SHELL-AND-JASA-WARGA-UI.md).
- **Milestone D — NPC & Region Integration (`VERIFIED / COMPLETED`):** Registered starter phone tier (`starter_used`), 2 regions (`starter_street` cap `3`, `kos_courtyard` cap `2`, `0.50` chance, `HYBRID` 30m trigger + 30m regional spacing cooldowns, `REQUIRE_SCHEDULED_IN_REGION_TODAY`), 9 starter requests across Bu Sari/Raka/Syera, strict `GameState.purchase_item()` commit tracking (`PURCHASE_GOODS`), source-independent delivery quests (`apple` / `kopi_hitam`), deterministic single-request `accepted_order` NPC turn-in (`E` and Hotbar drop bypassing/preserving daily gift limit), world/courtyard triggers, and `ServiceObjectiveInteractable` repair/find nodes (`97/97` tests passed; owner manual verification confirmed `2026-12-17`). Documented in [`features/MILESTONE-D-JASA-WARGA-NPC-AND-REGION-INTEGRATION.md`](../development/features/MILESTONE-D-JASA-WARGA-NPC-AND-REGION-INTEGRATION.md).
- **Milestone E — Phone Upgrades & Expansion (`VERIFIED / COMPLETED`):**
  - **Milestone E1 — Phone Upgrade Backend Foundation (`VERIFIED / COMPLETED`):** Registered vs. owned vs. equipped phone tier separation, sequential tier purchase validation & RCH-only atomic rollback (`purchase_phone_tier()`), free `0 RCH` owned-tier switching (`switch_owned_phone_tier()`), `F9` debug preview ownership isolation, strict `max_quality_tier` filtering fix (`0` blocks `>= 1`), negative `max_quality_tier` validation, and `ServiceRegionData.display_name` (`111/111` tests passed; owner-verified). Documented in [`features/MILESTONE-E1-PHONE-UPGRADE-BACKEND.md`](../development/features/MILESTONE-E1-PHONE-UPGRADE-BACKEND.md).
  - **Milestone E2 — Tier Resources & Progression Rules (`VERIFIED / COMPLETED`):** Added `tier1_secondhand.tres` (`250 RCH`, `+0.12`, `+1` cap, q`1`, `SPECIAL_REQUEST`) and `tier2_smartphone.tres` (`750 RCH`, `+0.25`, `+2` cap, q`2`, `SPECIAL_COMMISSION`), progressive `SPECIAL_COMMISSION` enum split, regional hard caps (`starter_street = 5`, `kos_courtyard = 4`), `GameState` boot catalog registration, and 4 tier-gated `q1`/`q2` standard requests (`62/62` tests passed; owner-verified). Documented in [`features/MILESTONE-E2-TIER-RESOURCES-AND-PROGRESSION.md`](../development/features/MILESTONE-E2-TIER-RESOURCES-AND-PROGRESSION.md).
  - **Milestone E3 — Physical Upgrade Counter & Operator NPC (`VERIFIED / COMPLETED`):** Added *Konter Ponsel Kelabu* storefront (`world.tscn` south-central lot `(576, 512)`), static operator NPC *Bang Hendra* (`PhoneOperatorNpc`, `operator_hendra_frames.tres`, `phone_operator_hendra.json`), and centered `PhoneCounterUI` modal (`236×164 px`) enforcing `has_real_service_phone()` isolation, RCH-only sequential purchases, and free `0 RCH` tier switching (`53/53` automated tests passed; manual gameplay verification completed). Documented in [`features/MILESTONE-E3-PHYSICAL-COUNTER-AND-OPERATOR-NPC.md`](../development/features/MILESTONE-E3-PHYSICAL-COUNTER-AND-OPERATOR-NPC.md).
  - **Milestone E4 — Special Request System (`VERIFIED / COMPLETED`):** Added shared `1/day` `SPECIAL_REQUEST` quota bypassing normal regional capacity, strict real-phone Tier 1+ gating (`F9` excluded), lightweight static NPC registry (`bang_hendra`, `pak_danu` without schedule/friendship overhead), dedicated Starter Street static NPC *Pak Danu* (`SpecialOfferDanu`), merged single-graph dialogue priority (`Turn-in > Special Offer > Normal`), 2-day deadlines, category-restricted 7-day discount vouchers, single-use 7-day `ACCESS_VOUCHER` atomic redemption via Bang Hendra for *Lencana Kelabu*, and `3` starter special requests (`91/91` automated tests + owner manual Phases 1–3 gameplay verification passed `2026-12-17`). Documented in [`features/MILESTONE-E4-SPECIAL-REQUEST-SYSTEM.md`](../development/features/MILESTONE-E4-SPECIAL-REQUEST-SYSTEM.md).
  - **Milestone E5 — Special Commissions & Exclusive Catalog Expansion (`VERIFIED / COMPLETED` — `E5-A`, `E5-B`, `E5-C` `VERIFIED / COMPLETED`):**
    - `E5-A` (`VERIFIED / COMPLETED` 2026-12-17): Implemented Tier 2-exclusive `SPECIAL_COMMISSION (6)` quota (`1/day`, independent of `SPECIAL_REQUEST` and regional caps, `3`-day deadlines, `F9`/Tier `0`/Tier `1` blocked, decline suppression/daily reset, `0`-refund cancel, regional discovery + NPC direct offers) and generalized `GameState` data-driven Exclusive Access Offer registry (`Lencana Kelabu` + up to `2` slots, Bang Hendra only, atomic rollback; `56/56` E5-A automated tests passed; owner manual verification confirmed).
    - `E5-B` (`VERIFIED / COMPLETED` 2026-12-17): Generalized `PhoneOperatorNpc` multi-voucher dialogue submenu (`exclusive_voucher_menu` when holding `2+`, 1-click when holding `1`) and `PhoneAppUI` localized exclusive target formatting (`14/14` E5-B tests passed; owner manual verification confirmed). Documented in [`features/MILESTONE-E5-COMMISSION-AND-EXCLUSIVE-EXPANSION.md`](../development/features/MILESTONE-E5-COMMISSION-AND-EXCLUSIVE-EXPANSION.md).
    - `E5-C` (`VERIFIED / COMPLETED` 2026-12-17): Authored `Piagam Kelabu` (`180 RCH`, `GIFT`, `&"vch_piagam_kelabu"`) and `Jam Saku Kelabu` (`260 RCH`, `GIFT`, `&"vch_jam_saku_kelabu"`) items & 16×16 icons registered under Bang Hendra's exclusive catalog, `req_special_syera_kopi_malam.tres` (Tier 1+ `SPECIAL_REQUEST` in Kos Courtyard, `2 Kopi Hitam`), `req_comm_syera_cokelat.tres` (`3 Cokelat` → `220 RCH`, `30%` `Toko Baju Kelabu` `[Pakaian]` 7-day discount, `&"vch_piagam_kelabu"`), and `req_comm_pak_danu_kopi.tres` (`2 Kopi Hitam` → `260 RCH`, `Bunga Mawar x1`, `&"vch_jam_saku_kelabu"`) (`65/65` E5-C automated tests passed; owner manual verification confirmed).
  - **Milestone E6 — Phone UI Progression Polish & Documentation Pass (`VERIFIED / COMPLETED`):** Added compact `InfoStrip` inside `PhoneAppUI` (`264×162 px`, `3` tabs preserved) showing active tier, `[Preview F9]` hardware distinction, active district cap, and live `Khusus`/`Komisi` quotas; styled Standard vs. `SPECIAL_REQUEST` vs. `SPECIAL_COMMISSION` cards cleanly without custom pixel assets; added exact deadline urgency indicators (`Hari Ini` / `Besok` / `Sisa N hr`); added category-prefixed clipped discovery toasts, ready-to-claim badge tint, and `Ponsel* [P]` debug cue on `PhoneHud`; reconciled `NEIGHBORHOOD_SERVICE_APP_DESIGN.md` with finalized `E1–E5` values (`41/41` E6 tests passed; owner manual verification confirmed `2026-12-17`). Documented in [`features/MILESTONE-E6-PHONE-UI-PROGRESSION-POLISH.md`](../development/features/MILESTONE-E6-PHONE-UI-PROGRESSION-POLISH.md).
- **Milestone F (`NOT STARTED`):** Narrative phone hand-off event.

---

## 11. Intentionally Deferred / Backlog Items (`PROPOSED`)

- **Prototype Cleanup Backlog (Approve Before Deleting):** `scenes/static_body_2d.*` (duplicate of `apple_collectable.*`), `scenes/apple_tree.*`, `scenes/apple_collectable.*`, `inventory/items/wood.tres`, orphaned `inventory/items/item sample kayu.png.import`, and `dialogues/json/npc_chats.json` meme test data.
- **Exploratory Investment System (`EXPLORATORY`):** Device-gated investment mechanics to counter inflation—deferred until economy & inflation (GOAL 27) are balanced.
- **Missing Friend Late-Game Story Expansion (`PLANNED` post-base-game):** Explicitly excluded from base game per `PROJECT_CONTEXT.md` §3.4; supported via `save_version` readiness in GOAL 22.
- **Audio Polish & District Ambience (`PLANNED`):** BGM, SFX, and district-specific ambient audio layers can be added as dedicated polish goals once visual districts stabilize.
