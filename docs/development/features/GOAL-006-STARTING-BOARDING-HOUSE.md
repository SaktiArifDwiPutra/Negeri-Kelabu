# GOAL-006 — Starting Boarding House (*Kos-kosan*) & Door Transitions

**Goal ID:** `GOAL 06`  
**Completion Status:** `COMPLETED` / `VERIFIED` (Phase 1 art preview & Phase 2 separated-scene implementation verified in Godot 4.7)  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Create the MC's starting Indonesian urban boarding house (*kos-kosan*) as two separated playable scenes connected by `DoorPortal` + `SceneTransition`:

`world.tscn` (*KOS KELABU* Compound Gate) ↔ `kos_courtyard.tscn` (Shared Boarding-House Courtyard) ↔ `kos_mc_room.tscn` (MC Room 03 Interior)

### Design Context — Planned Housing Progression (Not Implemented in GOAL 06)
1. **Kos-kosan** *(Starting residence — GOAL 06)*: Cheapest option; one small room and shared courtyard/bathroom facilities.
2. **Apartment:** Larger mid-game upgrade with indoor bathroom and multiple small areas.
3. **Kontrakan:** Higher monthly rental resembling a modest complete house.
4. **Owned House:** Late-game milestone after debt repayment and story progression; electricity cost only, expandable through three renovation stages.

---

## 2. Implementation Summary (Redesigned & Finalized)

### A. Original Kos-kosan Pixel-Art Sheets & TileSets
Created three `32×32` cel-shaded pixel-art sheets (`compress/mode = 0`, `mipmaps/generate = false`) aligned with `ART_DIRECTION.md`:
- **[`kos_architecture_sheet.png`](../../../arts/environment/kos_architecture_sheet.png)** (`384×256`, `12×8`): *KOS KELABU* compound boundary gate (`12` & bell pillars, see-through upper bars + green-slate painted steel lower panels, overhead `KOS KELABU` header plaque), N–S terracotta *genteng* wing roofs & *teras* overhangs, seamless East/West corridor room facades (`01..06` w/ warm-wood MC Room `03`, louver windows, *roster* vents), leveled rear compound wall & `2`-stall public WC doors + concrete step apron, outdoor *bak cuci*, aged cheap cement-asphalt variants, raised *teras keramik* ledges, and poured-cement drying bay tiles.
- **[`kos_courtyard_props_sheet.png`](../../../arts/environment/kos_courtyard_props_sheet.png)** (`256×128`, `8×4`): `3×3` organized `6`-rack stacked *jemuran* bay, rusty X-braced angle-iron water tower + elevated blue *toren air*, tight parked scooter, `19L` *galon* stand, *sendal jepit* pairs, plastic stool, buckets + *gayung*, potted plants, broom, PLN box, and drain grate.
- **[`kos_mc_room_sheet.png`](../../../arts/environment/kos_mc_room_sheet.png)** (`256×192`, `8×6`): Cutaway perimeter wall caps, north wall (calendar, window, power outlet), East exit doorway jamb, *ubin keramik* tiles & woven *keset*, *kasur lipat*, upper-wall-aligned slim wardrobe with clear lower gap, floor portable gas stove + pot & kettle/mug mat, and corner backpack + stacked books.
- **TileSets:**
  - [`kos_courtyard_tileset.tres`](../../../resources/tilesets/kos_courtyard_tileset.tres) (`kos_architecture_sheet.png` + `kos_courtyard_props_sheet.png` + `indonesian_ground_32x32.png` + `indonesian_props_sheet.png` for street continuity)
  - [`kos_mc_room_tileset.tres`](../../../resources/tilesets/kos_mc_room_tileset.tres) (`kos_mc_room_sheet.png`)
  - [`starter_city_tileset.tres`](../../../resources/tilesets/starter_city_tileset.tres) (`sources/4` updated with unbroken full-width gate & wing barrier polygons)

### B. Exterior Gate Frontage ([`scenes/world.tscn`](../../../scenes/world.tscn), [`scripts/world.gd`](../../../scripts/world.gd))
- Rebuilt the `x=1..6, y=1..5` kos compound frontage with symmetric N–S wings, compound gate opening visually straight into the outdoor corridor behind the bars (no front house door), and unbroken collisions blocking both flanks and the gate threshold.
- `KosEntranceDoor` (`DoorPortal`, `[E] Enter Kos-kosan` at `(128, 180)`) targets `res://scenes/kos_courtyard.tscn` (`KosEntrySpawn`, facing `"b"`), paired with `StreetKosSpawn` at `(128, 206)`.

### C. Shared Courtyard Scene ([`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn), [`scripts/kos_courtyard.gd`](../../../scripts/kos_courtyard.gd))
- Compact `8×20` tiles (`256×640` px) with `Backdrop` (`#181c22`), Y-sorted `PropsLayer`, and centered `PlayerCamera` bounds `Rect2i(-48, 0, 352, 640)`:
  - **Front Boundary Gate (`y=16..19`):** Closed compound gate barrier (`y=17`) over concrete sill, `KosEntrySpawn` (`(128, 520)`), `ExitToStreetDoor` (`(128, 560)` -> `world.tscn` `StreetKosSpawn`), and street-matched *konblok* sidewalk continuity outside (`y=18..19` matching `world.tscn` `y=6..7`).
  - **Narrow Open-Sky Corridor (`y=7..15`):** Aged cheap cement-asphalt center ground flanked by `20px` raised *teras keramik* ledges and Rooms `01..06` (only MC **Room `03`** interactive via `McRoomDoor` at `(74, 368)` and `McRoomExitSpawn` at `(104, 368)`).
  - **Sunlit Rear Yard (`y=0..6`):** North boundary wall leveled flush with the `2`-stall public toilet (`x=1..2, y=1`), outdoor *bak cuci* & drain grate, rear-right rusty iron *toren air* tower (`x=6, y=1..2`), and organized `6`-rack stacked *jemuran* bay on a poured-cement pad (`x=4..6, y=3..5`).

### D. MC Room Interior Scene ([`scenes/kos_mc_room.tscn`](../../../scenes/kos_mc_room.tscn), [`scripts/kos_mc_room.gd`](../../../scripts/kos_mc_room.gd))
- Compact `5×6` indoor-only room (`160×192` px total / `3×3` inner walkable `96×96` px floor, dark `#181c22` `Backdrop`, centered camera bounds `Rect2i(-85, 3, 330, 186)`):
  - Zero outdoor elements; *kasur lipat*, upper-wall-aligned slim wardrobe with clear lower gap, floor portable gas stove + pot/kettle mat, backpack + stacked books, calendar/window/outlet, and East exit doorway (`McRoomSpawn` at `(104, 144)`, `ExitToCourtyardDoor` at `(130, 144)`, `[E] Exit Room 03`).

### E. Reusable `SceneTransition` & `DoorPortal`
- **[`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd) (`SceneTransition` autoload in `project.godot`):** `0.16s` fade out/in, `_is_transitioning` re-entrancy guard, closes `Inv_UI` cleanly, preserves `player.inv` (`playerinv.tres`), resolves `Marker2D` spawn & facing direction, and calls `PlayerCamera.snap_to_target()`.
- **[`scripts/door_portal.gd`](../../../scripts/door_portal.gd) (`class_name DoorPortal extends Interactable`):** Reusable doorway trigger gated by `not SceneTransition.is_transitioning()`.

---

## 3. Runtime Testing Results (`godot_run_start`, `mode: "editor"`)
- **Script & Project Validation:** `godot_code_diagnostics` clean (`0` errors, `0` warnings) on `kos_courtyard.gd`, `kos_mc_room.gd`, `world.gd`, `door_portal.gd`, and `scene_transition.gd`.
- **Collision & Roundtrip Verification (`world.tscn` ↔ `kos_courtyard.tscn` ↔ `kos_mc_room.tscn`):**
  1. `world.tscn` gate collision stopped MC cleanly at `y = 196.08` (center) and `(192.78, 196.08)` (east flank) until `E` (`[E] Enter Kos-kosan`), transitioning to `kos_courtyard.tscn` at `(128, 520)`.
  2. Courtyard traversal & `kos_mc_room.tscn` transition via `McRoomDoor` (`[E] Enter Room 03`, `(81.08, 368.70)`) spawned MC at `(104, 144)` inside the `5×6` room, returning via `ExitToCourtyardDoor` to `(104, 368)` (`last_direction = "r"`) and exiting via `ExitToStreetDoor` to `world.tscn` `(128, 206)` (`last_direction = "f"`).
  3. Final visual checks confirmed no corridor fiber canopy, upper-aligned wardrobe gap, leveled north WC wall, rusty iron water tower, and street-matched sidewalk continuity outside the gate.
- **Console Errors:** `error_count: 0`, `warning_count: 0` across all runtime tests.

---

## 4. Known Limitations
- Neighbor doors (`01, 02, 04, 05`), shared bathroom stalls, mattress, wardrobe, table, and fan remain static environmental elements (sleep, hygiene, rent, and NPC resident schedules are out of scope for GOAL 06).
- Uncommitted legacy prototype files from before the GOAL 06 Revision (`scenes/kos_kosan.tscn`, `scripts/kos_kosan.gd`, `resources/tilesets/kos_kosan_tileset.tres`, `arts/environment/indonesian_kos_sheet.png`) remain unused/untracked on disk per Development Ruleset §3 Level C (never delete files without explicit permission).
