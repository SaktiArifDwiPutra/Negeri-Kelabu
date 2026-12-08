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

## 2. Implementation Summary

### A. Original Kos-kosan Pixel-Art Sheets & TileSets
Created three `32×32` cel-shaded pixel-art sheets matching the cleaned MC (`10.0×22.5` world px, `#0e141c` / `#3a1e12` / `#36302a` tinted outlines, muted Padalarang/Cimahi palette, `compress/mode = 0`, `mipmaps/generate = false`):
- **[`kos_architecture_sheet.png`](../../../arts/environment/kos_architecture_sheet.png)** (`384×256`, `12×8`): `4×3` *KOS KELABU* main entrance gate (`gerbang kos`, red-brick/cream pillars, `12` plaque, inward wrought-iron gates, driveway apron), modular compound walls & corners, terracotta *genteng* + corrugated *spandek* roofs, exterior row-house facade (`01..05` doors w/ honey-teak `03`, *roster*, *bovenlicht*, *jalusi* windows, *talang*), shared bathroom PVC doors + *toren* water tower, and *konblok*/*teras*/*keramik* floors.
- **[`kos_courtyard_props_sheet.png`](../../../arts/environment/kos_courtyard_props_sheet.png)** (`256×128`, `8×4`): Parked *motor matic* scooters (side & upright 3/4), *jemuran* clothesline, `19L` *galon* water dispenser & reserve jugs, wooden bench, shoe rack & *sendal jepit* pairs, laundry basket, bucket & *gayung*, *sapu ijuk* + dustpan, potted tropical plants, courtyard lamps, PLN kWh token box, notice board, trash bin, and everyday props.
- **[`kos_mc_room_sheet.png`](../../../arts/environment/kos_mc_room_sheet.png)** (`256×192`, `8×6`): Strictly indoor cutaway walls (`NW/N/NE/W/E/SW/S/SE`), interior north wall features (switch, calendar, shuttered window w/ thin curtain, clothes hook, floating shelf, exit doorway threshold), *ubin keramik* floor & woven *tikar*, *kasur lipat* (vertical `1×2` & horizontal `2×1`) w/ pillow & folded *sarung*, plywood *lemari* wardrobe, small study table & plastic stool, electric fans, backpack, stacked books, electric kettle & mug, duffel bag, mirror, and indoor slippers.
- **TileSets:**
  - [`kos_courtyard_tileset.tres`](../../../resources/tilesets/kos_courtyard_tileset.tres) (`kos_architecture_sheet.png` + `kos_courtyard_props_sheet.png`)
  - [`kos_mc_room_tileset.tres`](../../../resources/tilesets/kos_mc_room_tileset.tres) (`kos_mc_room_sheet.png`)
  - [`starter_city_tileset.tres`](../../../resources/tilesets/starter_city_tileset.tres) (`sources/4` added for `kos_architecture_sheet.png`)

### B. Exterior Gate Frontage ([`scenes/world.tscn`](../../../scenes/world.tscn), [`scripts/world.gd`](../../../scripts/world.gd))
- Replaced the NW standalone cottage block (`x=2..5, y=3..5`) and placeholder `KosSign` Sprite2D with the `4×3` **KOS KELABU** boarding-house entrance gate, adjacent compound walls (`x=1, y=3..5`), and peeking terracotta *genteng* roofs (`x=1..5, y=1..2`).
- Updated `KosEntranceDoor` (`DoorPortal`, `[E] Enter Kos-kosan` at `(128, 172)`) to target `res://scenes/kos_courtyard.tscn` (`KosEntrySpawn`, facing `"b"`), and aligned `StreetKosSpawn` to `(128, 206)`.

### C. Shared Courtyard Scene ([`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn), [`scripts/kos_courtyard.gd`](../../../scripts/kos_courtyard.gd))
- `21×15` tiles (`672×480` px) with `PlayerCamera` bounds `Rect2i(0, 0, 672, 480)`:
  - **Main Gate Entrance (`y=11..13, x=7..10`):** Open iron gate facing street edge (`y=13..14`), `KosEntrySpawn` (`(288, 336)`), and `ExitToStreetDoor` (`(288, 404)` -> `world.tscn` `StreetKosSpawn`).
  - **Boarding-House Row (`y=2..3, x=1..15`):** Exterior doors for neighbor rooms (`01, 02, 04, 05` visual-only with mats, *sendal jepit*, shoe rack, bench, chair, and plants) flanking MC's centered **Room `03`** (`x=8, y=3`), with `McRoomDoor` (`(272, 126)`, `[E] Enter Room 03`) and `McRoomExitSpawn` (`(272, 146)`).
  - **Shared Facilities:** *Konblok* courtyard with resident *motor matic* parking, *jemuran* clothesline, *galon* stand, courtyard lamps, PLN kWh meter, notice board, trash bin, and right-side shared bathroom wing (`x=16..19`) with two PVC stalls, *toren* water tower, outdoor *bak cuci*, buckets/*gayung*, drain grates, and *selokan*.

### D. MC Room Interior Scene ([`scenes/kos_mc_room.tscn`](../../../scenes/kos_mc_room.tscn), [`scripts/kos_mc_room.gd`](../../../scripts/kos_mc_room.gd))
- Compact `9×8` indoor-only room (`288×256` px, dark `#181c22` cutaway frame, camera bounds `Rect2i(-48, -16, 384, 288)`):
  - Zero outdoor roads, cobblestones, or courtyard elements.
  - Modest early-game furnishings: *ubin keramik* floor, woven *tikar*, *kasur lipat* with folded *sarung*, plywood *lemari* wardrobe, small study table with notebook/mug + plastic stool, standing fan, bedside crate lamp, backpack, duffel bag, stacked books, electric kettle & mug, wastebasket, calendar, shuttered window w/ thin curtain, and clothes hooks.
  - `McRoomSpawn` (`(144, 196)`) and `ExitToCourtyardDoor` (`(144, 224)`, `[E] Exit Room 03` -> `kos_courtyard.tscn` `McRoomExitSpawn`).

### E. Reusable `SceneTransition` & `DoorPortal`
- **[`scripts/scene_transition.gd`](../../../scripts/scene_transition.gd) (`SceneTransition` autoload in `project.godot`):** `0.16s` fade out/in, `_is_transitioning` re-entrancy guard, closes `Inv_UI` cleanly, preserves `player.inv` (`playerinv.tres`), resolves `Marker2D` spawn & facing direction, and calls `PlayerCamera.snap_to_target()`.
- **[`scripts/door_portal.gd`](../../../scripts/door_portal.gd) (`class_name DoorPortal extends Interactable`):** Reusable doorway trigger gated by `not SceneTransition.is_transitioning()`.

---

## 3. Runtime Testing Results (`godot_run_start`, `mode: "editor"`)
- **Script Validation (`godot_script_validate`):** Passed (`errors: []`) on `kos_courtyard.gd`, `kos_mc_room.gd`, `world.gd`, `door_portal.gd`, and `scene_transition.gd`.
- **Full 4-Leg Roundtrip Verification (`world.tscn` ↔ `kos_courtyard.tscn` ↔ `kos_mc_room.tscn`):**
  1. `world.tscn` -> `kos_courtyard.tscn`: Approached *KOS KELABU* gate (`[E] Enter Kos-kosan`), opened `Inv_UI`, pressed `interact` twice rapidly -> single transition fired (`_is_transitioning` blocked second press), `Inv_UI` closed (`is_open = false, visible = false`), `player.inv = playerinv.tres`, single `player` in group (`KosCourtyard` children = 9), spawned at `Vector2(288, 336)` facing `"b"`, camera bounds `Rect2i(0, 0, 672, 480)` snapped to `(288, 336)`.
  2. `kos_courtyard.tscn` -> `kos_mc_room.tscn`: Walked across *konblok* and *teras keramik* to Door `03` (`[E] Enter Room 03`), opened `Inv_UI`, triggered transition -> `Inv_UI` closed, `player.inv` preserved, spawned at `Vector2(144, 196)` facing `"b"`, camera bounds `Rect2i(-48, -16, 384, 288)` snapped to `(144, 196)`.
  3. `kos_mc_room.tscn` -> `kos_courtyard.tscn`: Walked south to `ExitToCourtyardDoor` (`[E] Exit Room 03`), returned to `McRoomExitSpawn` `Vector2(272, 146)` facing `"f"`, camera bounds restored to `Rect2i(0, 0, 672, 480)`.
  4. `kos_courtyard.tscn` -> `world.tscn`: Walked south through gate to `ExitToStreetDoor` (`[E] Exit to Street`), returned to `StreetKosSpawn` `Vector2(128, 206)` facing `"f"`, camera bounds restored to `Rect2i(0, 0, 960, 576)`.
- **Console Errors:** `error_count: 0` across all runtime tests.
- **Visual Screenshots Inspected:** Verified street gate frontage, courtyard entry & south compound wall alignment, *teras* corridor & Room `01..05` doors, shared bathroom & laundry area, and indoor MC Room `03` via live screenshots.

---

## 4. Known Limitations
- Neighbor doors (`01, 02, 04, 05`), shared bathroom stalls, mattress, wardrobe, table, and fan remain static environmental elements (sleep, hygiene, rent, and NPC resident schedules are out of scope for GOAL 06).
- Uncommitted legacy prototype files from before the GOAL 06 Revision (`scenes/kos_kosan.tscn`, `scripts/kos_kosan.gd`, `resources/tilesets/kos_kosan_tileset.tres`, `arts/environment/indonesian_kos_sheet.png`) remain unused/untracked on disk per Development Ruleset §3 Level C (never delete files without explicit permission).
