# GOAL-004 — Starter Town World Blockout

**Goal ID:** `GOAL 04`  
**Completion Status:** `VERIFIED / COMPLETED`  
**Feature Condition:** `REBUILD`

---

## 1. Goal Objective

Replace the deprecated empty `TileMap` sandbox in `scenes/world.tscn` with a cohesive `30×18` (`960×576` px) Godot 4.7 `TileMapLayer` starter neighborhood blockout, refine collision footprints to match exact physical objects (Phase A), and establish an authentic Indonesian developing-town environment art direction matched to the preserved `0.5×` Main Character (Phase B).

---

## 2. Phase A — Collision Footprint Fixes (Implemented & Tested)

All collision polygons in [`resources/tilesets/starter_city_tileset.tres`](../../../resources/tilesets/starter_city_tileset.tres) were measured pixel-by-pixel against `arts/environment/SIMPLE CITY 32X32.png` (separating opaque solid `#` pixels from translucent `s` shadows and empty `.` pixels) and updated via `godot_tileset_edit`:

| Object / Tile(s) | Previous Polygon | Corrected Polygon (Phase A) | Before → After Behavior |
| --- | --- | --- | --- |
| **Yellow & Grey Cars** `(8,5)/(9,5)`, `(8,8)/(9,8)` | `[-15,-8]..[15,13]` on both tiles | L: `[-4,-6]..[16,12]`; R: `[-16,-6]..[5,12]` | Eliminated `10–11px` invisible air gaps on front/rear bumpers and excluded ground shadow below wheels. |
| **Leafy & Pine Trees** `(0..1,4)`, `(2..3,4)` | `28×16` base box covering shadows | Leafy: `[11,-4]..[16,4]` / `[-16,-4]..[-11,4]`; Pine: `[12,-3]..[16,6]` / `[-16,-3]..[-12,6]` | Shrinks collision to the actual `8–10px` trunk; shadows are now walkable. |
| **Trash Bin** `(0,9)` | `[-8,-6]..[8,12]` (centered) | `[-15,-3]..[-2,12]` (left-aligned) | Eliminated `8px` air wall on right half and matched left-aligned bin base. |
| **Wooden Fences** `(1,7)`, `(3,7)` | `[-16,-6]..[16,14]` | `(1,7)`: `[-4,-6]..[16,14]`; `(3,7)`: `[-16,-6]..[4,14]` | Removed `12px` invisible overhang on outer fence ends. |
| **Metal Rail** `(6,11)` | `[-6,-16]..[6,16]` (`12×32`) | `[-4,-8]..[1,-8]..[1,16]..[-4,16]` (`5×24`) | Matched actual narrow vertical metal bar. |
| **Transformer *Gardu*** `(12..13, 7..8)` | `[-15,-12]..[15,14]` on all 4 tiles | Top: `[-12,-2]..[16,16]` / `[-16,-2]..[12,16]`; Bottom: `[-12,-16]..[16,7]` / `[-16,-16]..[12,7]` | Removed `7px` empty space below bottom edge and `3px` side overhang. |
| **Power Pole Base** `(12,6)` | `[-5,-4]..[5,14]` | `[-3,-2]..[3,11]` | Narrowed to `6px` pole shaft; wide ground shadow is now walkable. |
| **Bench Front** `(13,9)` | `[-14,-4]..[14,12]` | `[-13,-4]..[13,11]` | Trimmed `1px` side/bottom shadow margin. |
| **Bush** `(0,5)` | `[-11,-6]..[11,12]` | `[-11,-5]..[11,8]` | Excluded bottom `4px` translucent shadow. |
| **Hedges** `(4,5)`, `(5,3)` | `[-14,-12]..[14,14]` | `(4,5)`: `[-12,-16]..[12,16]`; `(5,3)`: `[-16,-13]..[16,14]` | Matched actual `24×32` vertical and `32×27` horizontal hedge widths. |
| **Buildings** (`Clinic`, `Kontrakan`, `Warung`, `Toko`, `Ruko`) | Collision on `2–4` upper rows | Ground-level footprints only (`[15..24, 6..7]` for 2–3 story; `[15..23, 10]` for 1-story); cleared upper rows (`y=4,5,9`) | MC walks naturally behind upper floors/roofs while stopping at actual ground-floor walls. |

### Phase A Runtime Test Results (`godot_run_start`, `mode: "editor"`)
- **Error Output (`godot_run_output`):** `error_count: 0`, `warning_count: 0`.
- **Yellow Car:** MC stopped at `x = 390.92` flush against rear bumper (vs. `379` air gap before).
- **Trash Bin:** MC walked through empty right half of tile and stopped at `x = 371.08` flush against bin.
- **Pine Tree:** MC walked across shadow and stopped at `x = 790.92` against trunk under canopy.
- **Power Pole:** MC walked cleanly across bottom shadow at `y = 255 -> 256.08` without snagging.
- **Building Upper Roof:** MC walked behind *Warung* roof/awning (`y = 165 -> 186.92`) and stopped cleanly at ground wall `y = 192`.
- **Remaining Collision Notes:** `apple_tree.tscn` currently has no trunk physics collider (`pickable_area` only); secondary hedge corner tiles (`(4,3), (6,3), (7,3), (4,4), (5,4), (7,4), (4,6), (5,6), (7,6)`) and side bench `(12,9)` still use the earlier `[-14,-12]..[14,14]` / `[-14,-4]..[14,12]` bounds until Phase B/C replaces generic suburban hedges with Indonesian *pagar*/walls.

---

## 3. Phase B — Art Direction & Indonesian Environment (`APPROVED` & Integrated)

### A. Visual Alignment to the Preserved `0.5×` MC
- **Target World Scale:** Keep MC untouched at `0.5×` (`10.5×22.5` world px). Environment props, doorways, vehicles, and furniture must scale relative to a **`~22–24` px character**:
  - Doorways: `~14–16` px wide × `24–26` px tall (not oversized `32px` store doors).
  - *Motor matic* / motorcycles: `~18–22` px long × `12–14` px tall.
  - Plastic stools / *galon* / plant pots / trash bins: `8–12` px wide.
- **Linework & Shading:** Use bold dark charcoal/umber pixel outlines (`~25–35%` dark contour weight, no thin muted grey lines) and subtle 2–3 tone cel-shading matching MC's sprite contrast.
- **Palette Direction:** Warm-muted developing West Java tones—weathered cement grey, sun-faded cream/ochre/sage plaster, dusty terracotta *genteng*, corrugated zinc grey, dark wet asphalt, damp *got* concrete, and natural olive-toned tropical foliage (eliminating neon grass/hedges).

### B. Padalarang / Cimahi / Bandung Barat Environmental Identity
1. **Housing (*Kontrakan Petakan* & Ordinary Plastered Houses):** Tightly packed row-style *kontrakan* with cement-plastered brick walls, small shaded front *teras*, metal/polycarbonate *kanopi*, low concrete boundary walls with wrought-iron gates (*pagar besi*), and mixed *genteng* / corrugated *spandek* roofs.
2. **House-Attached *Warung*:** *Warung kelontong* and *warung makan* built directly into a house front—waist-high counter, glass snack *etalase*, hanging *spanduk* banner, stacked 3 kg gas canisters / *galon*, and plastic stools.
3. **Streets, *Gang*, & Infrastructure:** Narrower asphalt neighborhood road + concrete/paving-block *gang* alleys (`1.5–2` tiles wide), open concrete drainage gutters (*got*) along street edges, utility poles (*tiang listrik*) with subtle overhead cables, street lamps, and striped *portal gang* / *RT-RW* signage.
4. **Everyday Life Props:** Parked *motor matic* scooters, *gerobak* food cart, *pot tanaman* (potted plants along terraces), water *toren* / *ember*, and *jemuran* (laundry drying racks).

### C. Phase B Assets Created for Review (Not Yet Integrated into `world.tscn`)
Three bespoke `32×32`-aligned pixel-art sheets matching MC's `0.5×` scale, bold `#1a1b24` outlines, and warm-muted West Java palette have been generated under `arts/environment/` for owner review prior to Phase C integration:
- [`arts/environment/indonesian_ground_32x32.png`](../../../arts/environment/indonesian_ground_32x32.png) (`256×128`, `8×4` tiles): weathered asphalt, *got* drainage trenches & grates, *konblok* *paving block* *gang* alleys, *rabat beton*, concrete slabs, *teras* tiles, muted olive grass, *tanah*, and black-white *kanstin* curbs.
- [`arts/environment/indonesian_buildings_sheet.png`](../../../arts/environment/indonesian_buildings_sheet.png) (`384×256`, `12×8` tiles): *kontrakan petakan* (`4×3`), house-attached *warung kelontong* (`3×3` with *etalase*, *galon*, 3 kg LPG), ochre plastered house with *pagar besi* (`3×3`), teal *warteg* (`3×3`), 2-story *ruko*/clinic (`4×4` with *toren* & AC), modular *pagar besi*, *portal gang*, *jemuran*, water *toren* stand, and *RT/RW* notice board.
- [`arts/environment/indonesian_props_sheet.png`](../../../arts/environment/indonesian_props_sheet.png) (`256×128`, `8×4` tiles): *motor matic* scooters, *gerobak* food cart, compact MPV, Cimahi-style green *angkot* minibus, *galon*, *pot tanaman*, bench, *tong sampah ban*, *RT/RW* sign, *bensin eceran* rack, leafy tree, banana tree (*pohon pisang*), *tiang listrik*, overhead cables, bush, and street lamp.

---

## 4. Phase C — Indonesian Neighborhood Integration & Verification (`TESTING`)

### A. TileSet & Texture Import Setup
- Imported `indonesian_ground_32x32.png` (`256×128`), `indonesian_buildings_sheet.png` (`384×256`), and `indonesian_props_sheet.png` (`256×128`) with `mipmaps/generate = false` (nearest-pixel crisp rendering preserved).
- Rebuilt [`resources/tilesets/starter_city_tileset.tres`](../../../resources/tilesets/starter_city_tileset.tres) (`32×32`, `physics_layer_0` layer `1`, mask `0`) replacing `SIMPLE CITY 32X32.png` (`source 0` removed) with:
  - `source 1`: `indonesian_ground_32x32.png` (`32` tiles)
  - `source 2`: `indonesian_buildings_sheet.png` (`65` tiles, ground-floor building footprints + *pagar besi*/*tembok bata* + passable *portal gang* center `[8,4]`, upper roofs/floors collision-free with layered `y_sort_origin`)
  - `source 3`: `indonesian_props_sheet.png` (`30` tiles, wheel/chassis-matched *motor matic*/*gerobak*/*angkot*/MPV collisions, trunk-only tree collisions, post-base *tiang listrik*/lamp collisions, shadow-free props)

### B. Neighborhood Layout (`scenes/world.tscn`, `30×18` tiles = `960×576` px)
- **`GroundLayer` (`540` cells) & `DetailLayer` (`19` cells):** *Teras* slabs, 2-tile *konblok* *gang* alley, concrete sidewalks with bottom/top *got* curbs and aligned *got* grates/manhole cover, 3-row asphalt road with symmetrical crosswalks, northeast green grass + *tanah* yard, and grass strips.
- **`StructureLayer` (`196` cells, `y_sort_enabled = true`):**
  - *Kontrakan petakan* (`x=2..5, y=3..5`) with *jemuran*, *toren*, *motor matic*, *pot tanaman*, and *galon*
  - Passable *portal gang* (`x=6..8, y=6`) & *RT/RW* sign/notice board opening into the *konblok* back alley
  - *Warung kelontong* (`x=10..12, y=3..5`) with bench, *bensin eceran*, *galon*/LPG, *gerobak*, and tire bin
  - Ochre plastered house (`x=14..16, y=3..5`) and 2-story *Ruko*/Clinic (`x=18..21, y=2..5`)
  - South *warteg* (`x=3..5, y=13..15`), Cimahi *angkot* (`x=10..11, y=12`), compact MPV (`x=24..25, y=10`), *tiang listrik*, street lamps, leafy & *pohon pisang* trees, and brick/*pagar besi* perimeter walls.
- **Entities & Camera:** `player` at `(144, 240)` (`0.5×` untouched), `NPC1` at `(400, 272)`, `apple_tree` in the northeast green yard at `(816, 144)`, and [`scripts/world.gd`](../../../scripts/world.gd) clamping `PlayerCamera` to `Rect2i(0, 0, 960, 576)`.
- **Unmodified Files Preserved:** `project.godot`, `scenes/player.tscn`, `scripts/player.gd`, `scripts/player_camera.gd`, `scripts/NPC1.gd`, `scripts/apple_tree.gd`, and all existing PNGs (`SIMPLE CITY 32X32.png`, `niru rumah1 v2.png`).

### C. Phase C Runtime Verification (`godot_run_start`, `mode: "editor"`)
- **Validation & Output:** `godot_script_validate` on `scripts/world.gd` passed (`valid: true, errors: []`); `godot_run_output` (`level: "error"`) reported `error_count: 0`, `warning_count: 0`.
- **Visual Inspection:** Reviewed runtime screenshots across spawn/*kontrakan*, *konblok* alley/*toren*, *warung*/*gerobak*/ochre house, *ruko*/klinik/northeast yard, south *warteg*/*angkot*, compact MPV, symmetrical east crosswalk + *got* grate, and roof/tree Y-sorting.
- **Collisions & Y-Sorting:** Verified clean walk-through at *portal gang* `(7,6)` (`y = 240 -> 150`); flush stops at *kontrakan* wall (`x = 197.08`), *motor matic* (`x = 127.08`), *angkot* (`x = 324.92`), *tiang listrik* (`x = 295.92`), and leafy tree trunk (`y = 66.92` after walking behind canopy); and natural Y-sort behind *kontrakan* terracotta roof (`(141.41, 106.67)`) and tree canopy (`(768, 52)`).
- **Camera & Interactions:** Verified `PlayerCamera` bounds (`Rect2i(0, 0, 960, 576)`), `apple_tree` pickup (`state: "apples" -> "no apples"` on `"e"`), `Inv_UI` toggle (`is_open: true` on `"i"`), and `NPC1` autonomous wander + dialogue (`NinePatchRect.visible: true` on `"ui_accept"`).

---

## 5. Follow-up Revision — MC Sprite Cleanup, Prop Style Alignment & Remaining Collisions (`TESTING`)

### A. Main Character Sprite Cleanup (`arts/characters/NPC/animations/`)
- Cleaned all `40` `92×92` MC animation frames (`Idle` + `Walk` across `south`, `north`, `east`, `west`), keeping the established `0.5×` scale, silhouette, and palette identity (`scenes/player.tscn` untouched):
  - Consolidated `8,732` noisy diffusion RGB values into a crisp `22`-color cel-shaded pixel-art palette with clean tinted dark outlines (`#0e141c` cool ink, `#3a1e12` warm skin ink).
  - Removed stray 1-pixel noise speckles (white nose pixel, speckled shirt/hair patches), removed stray 1-pixel fuzz bristles around hair edges, and mirrored cleaned `east` frames to `west` for consistent left/right walk symmetry.

### B. Prop Sheet Visual Upgrade (`arts/environment/indonesian_props_sheet.png`)
- Redrew `indonesian_props_sheet.png` (`256×128`, `8×4` tiles) in detailed 3/4 top-down cel-shaded pixel art matching the MC's outline weight, tonal depth, and specular highlights while preserving exact tile coordinates:
  - **Vehicles & Bikes:** Sculpted 3/4 top-down red/blue/front *motor matic* scooters (`[0..2,0]`), 3/4 top-down silver compact MPV (`[5..6,0]`), Cimahi turquoise-and-yellow *angkot* (`[5..6,1]`) with sloped windshield/roof/sliding door seam, and glass-display *gerobak* (`[3..4,0]`).
  - **Flowers, Everyday Props & Foliage:** Terracotta *pot tanaman* with layered foliage & blooming pink/gold flowers (`[1,1]`), translucent *galon* & 3 kg LPG (`[7,0]`, `[0,1]`), slatted teak bench (`[2,1]`), stacked tire bin (`[3,1]`), *RT/RW* sign (`[4,1]`), golden *bensin eceran* bottle rack (`[7,1]`), scalloped leafy tree (`[0..1,2..3]`), *pohon pisang* with banana bunch (`[2..3,2..3]`), flowering bush (`[6,2]`), *tiang listrik* (`[4,2..3]`), and street lamp (`[7,2..3]`).

### C. Remaining Collision Fixes (`starter_city_tileset.tres`, `apple_tree.tscn`, `NPC1.tscn`)
- **`source 2` (*Portal Gang*, Buildings & Walls):** Added missing collision polygon on `[9,4]` *portal gang* right post (`[5,-8]..[12,13]`); widened vertical perimeter wall `[10,3]` (`[-4,-16]..[4,16]`); tightened 1-story middle wall rows (`[-16,-2]..[16,16]`), *warung* bottom edge (`y=13`), and 2-story Clinic rows (`3..6,5` `[-16,4]..[16,16]`, `3/6,6` `y=13`).
- **`source 3` (Upgraded Props):** Updated every prop polygon and `y_sort_origin` to match the upgraded sprites pixel-for-pixel (flower pot `[-5,1]..[5,9]`, tree trunks down to `y=8`, poles down to `y=10`, vehicles `[-6,-2]..[16,11]`).
- **[`scenes/apple_tree.tscn`](../../../scenes/apple_tree.tscn):** Added `TrunkCollision` (`StaticBody2D`, `collision_layer = 1`, `collision_mask = 0`) + `CollisionShape2D` (`RectangleShape2D(10, 7)` at `(0, 12)`).
- **[`scenes/NPC1.tscn`](../../../scenes/NPC1.tscn):** Updated `NPC1` `collision_mask` from `2` to `3` (world + player) so the NPC collides with walls and props instead of walking through them.

### D. Runtime Re-Verification (`godot_run_start`, `mode: "editor"`)
- **Script Validation:** `godot_script_validate` passed (`errors: []`) for `scripts/world.gd`, `scripts/apple_tree.gd`, `scripts/NPC1.gd`, and `scripts/player.gd`.
- **Runtime Console (`godot_run_output`):** `error_count: 0`, `warning_count: 0`.
- **Visual & Collision Tests:** Verified *portal gang* right post stop (`x = 289.08`), flower pot stop (`x = 165.92`), *angkot* stop (`x = 324.92`), `apple_tree` trunk stop (`y = 164.58`), `apple_tree` `"e"` pickup (`state: "no apples"`), `Inv_UI` `"i"` toggle (`is_open: true`), `NPC1` tire-bin obstacle avoidance, and clean south sidewalk curb `(12,13)` via screenshots.
