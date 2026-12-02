# Negeri Kelabu — Project Baseline Audit

**Document Status:** `CONFIRMED` Inspection Findings + `PROPOSED` Recommendations  
**Audit Date:** 2026-12-02  
**Engine Target:** Godot 4.7 (`GL Compatibility`) / GDScript 2.0  
**Scope:** Read-only static inspection of repository files and Godot MCP status. No runtime execution has been performed yet.

---

## 1. Executive Summary

The Negeri Kelabu repository is currently a **small, early sandbox prototype** demonstrating basic 2D character movement, a wandering NPC with linear JSON dialogue, a 12-slot static inventory grid, and a single foraging tree/collectable loop. None of the core Negeri Kelabu life-simulation systems (calendar/time, sleep cycle, survival needs, economy/debt, job minigames, district transitions, living NPC schedules, or save/load) exist yet.

### Classification Legend
- `KEEP` — Useful and retains value as-is or with minimal adjustment.
- `REFACTOR` — Worth preserving conceptually, but requires structural or technical fixes.
- `REBUILD` — Should be replaced because it conflicts with the target architecture.
- `REMOVE_CANDIDATE` — Potentially obsolete or duplicated content (do **not** delete without approval).
- `REVIEW_REQUIRED` — Needs owner/creative decision before classifying.

---

## 2. Component Assessment

### 2.1 Scenes & Gameplay Scripts

| Component | Current Purpose | Technical Condition | Dependencies | Recommendation | Rationale (`PROPOSED`) |
| --- | --- | --- | --- | --- | --- |
| [`scenes/world.tscn`](../../scenes/world.tscn) | Main scene sandbox (`world`) hosting `NPC1`, `player`, `TileMap`, `apple_tree`. | Uses deprecated `TileMap` (3 layers) with mixed `32x32` and `37x37` atlas sources; no camera bounds, portals, or district metadata. | `NPC1.tscn`, `player.tscn`, `apple_tree.tscn`, `playerinv.tres`, `SIMPLE CITY 32X32.png`, `niru rumah1 v2.png` | `REBUILD` | Replace monolithic `TileMap` sandbox with modular `TileMapLayer`-based district scenes when Stage 3 begins. |
| [`scenes/player.tscn`](../../scenes/player.tscn) & [`scripts/player.gd`](../../scripts/player.gd) | 4-way `CharacterBody2D` movement (`SPEED = 100`) and idle/walk animations (`f/b/l/r`). | Clean minimal movement script, but embeds `Inv_UI` directly under player node, uses `arts/characters/NPC/` sprites scaled `(0.55, 0.52)`, and uses dummy `func player(): pass` marker. | `move_*` input actions, `Inv` class, `inv_ui.tscn`, `arts/characters/NPC/*` | `REFACTOR` | Keep core movement logic; separate HUD/UI out of player, replace dummy `player()` method with group/class check, and fix sprite mapping/scale. |
| [`scenes/NPC1.tscn`](../../scenes/NPC1.tscn) & [`scripts/NPC1.gd`](../../scripts/NPC1.gd) | Random wander NPC (`SPEED = 50`) tethered within 50px of `start_pos` via `Timer`. | Uses `arts/characters/player/` sprites scaled `(0.90, 0.91)`; `dir_string = "down"` fallback mismatches `idle f/b/l/r`; random wander does not match scheduled Living NPCs. | `Timer`, `AnimatedSprite2D`, `npc_dialogue.gd`, `dialogue.tscn` | `REBUILD` | Keep as temporary reference only; build separate reusable `LivingNPC` (scheduled) and `AmbientNPC` (density-capped) scenes. |
| [`scenes/npc_dialogue.gd`](../../scenes/npc_dialogue.gd) | `Area2D` overlap trigger starting NPC dialogue on `ui_accept`. | Tightly coupled to `body.name == "player"` and `get_parent().get_node("dialogue")`; lives inside `scenes/` instead of `scripts/`. | Sibling `dialogue` node, `ui_accept` action | `REFACTOR` | Replace with generic `Interactable` component using collision layers/groups and signals rather than hardcoded sibling/name lookups. |
| [`dialogues/dialogue.tscn`](../../dialogues/dialogue.tscn) & [`dialogues/dialogueNPC.gd`](../../dialogues/dialogueNPC.gd) | `CanvasLayer` dialogue UI that pauses `SceneTree` and iterates JSON lines. | Functional linear dialogue box; lacks null-guard on `JSON.parse_string()`, lacks branching choices (`Interactive Dialogue`), lacks event/relationship hooks. | `dialogue_box.png`, `ui_accept`, JSON file (`npc_chats.json`) | `REFACTOR` | Retain basic `CanvasLayer` pause/advance concept, refactor to support choice buttons, speaker data, and safe JSON validation. |
| [`scenes/apple_tree.tscn`](../../scenes/apple_tree.tscn) & [`scripts/apple_tree.gd`](../../scripts/apple_tree.gd) | Prototype foraging tree spawning falling apples on `E` key every 3s. | Relies on `body.has_method("player")` and spawns uncollectable prop; generic survival-tutorial mechanic not in GDD. | `e` action, `apple_collectable.tscn`, `survivalgame-appletree.png` | `REMOVE_CANDIDATE` | Sandbox tutorial prototype unrelated to Negeri Kelabu's Indonesian town life-sim loop; confirm with owner whether to remove or repurpose. |
| [`scenes/apple_collectable.tscn`](../../scenes/apple_collectable.tscn) & [`scripts/apple_collectable.gd`](../../scripts/apple_collectable.gd) | Plays fall + fade animation, prints `"+1 apples"`, and frees itself. | Does not grant items to `Inv`; purely visual/console stub. | `apple-icon.png`, `AnimationPlayer` | `REMOVE_CANDIDATE` | Tutorial stub with no inventory integration. |
| [`scenes/static_body_2d.tscn`](../../scenes/static_body_2d.tscn) & [`scenes/static_body_2d.gd`](../../scenes/static_body_2d.gd) | Identical duplicate of `apple_collectable` placed inside `scenes/`. | Unused in `world.tscn`; script is byte-identical in behavior to `apple_collectable.gd`. | `apple-icon.png` | `REMOVE_CANDIDATE` | Clear duplicate prototype artifact; safe candidate for removal upon approval. |

---

### 2.2 Inventory System Prototype

| Component | Current Purpose | Technical Condition | Dependencies | Recommendation | Rationale (`PROPOSED`) |
| --- | --- | --- | --- | --- | --- |
| [`inventory/inventory.gd`](../../inventory/inventory.gd) (`Inv`) & [`inventory/inventoy_item.gd`](../../inventory/inventoy_item.gd) (`InvItem`) | `Resource` containers for `Array[InvItem]`, item `name`, and `texture`. | Minimal valid `Resource` pattern, but lacks item IDs, categories, prices, stack counts, and add/remove methods; filename typo `inventoy_item.gd`. | `Texture2D` | `REFACTOR` | Keep the `Resource`-based approach (`KEEP` pattern), rename typo on approval, and extend into `ItemData` + stackable `InventorySlot` logic. |
| [`inventory/inv_ui.gd`](../../inventory/inv_ui.gd), [`inv_ui.tscn`](../../inventory/inv_ui.tscn), [`inv_ui_slot.gd`](../../inventory/inv_ui_slot.gd), [`inv_ui_slot.tscn`](../../inventory/inv_ui_slot.tscn) | 12-slot `Control` grid toggled by `I` key displaying slot textures. | Preloads `res://inventory/playerinv.tres` directly instead of reading `player.inv`; has no stack labels, tooltips, or use/drop/gift actions. | `i` input action, `playerinv.tres`, inventory textures | `REFACTOR` | UI structure (`NinePatchRect` + `GridContainer` slots) is usable as a base; bind dynamically to inventory state and move into HUD `CanvasLayer`. |
| [`inventory/playerinv.tres`](../../inventory/playerinv.tres), [`items/apple.tres`](../../inventory/items/apple.tres), [`items/wood.tres`](../../inventory/items/wood.tres) | Sample player inventory populated with `apple.tres` + unused `wood.tres`. | Prototype test data; `wood.tres` references `arts/object/item sample kayu.png`. | `Inv`, `InvItem`, item textures | `REMOVE_CANDIDATE` | Test resources; keep only if needed during Stage 1 verification, then replace with real Negeri Kelabu items (food, gifts, outfits). |

---

### 2.3 Data, Assets, Configuration & Addons

| Component | Current Purpose | Technical Condition | Dependencies | Recommendation | Rationale (`PROPOSED`) |
| --- | --- | --- | --- | --- | --- |
| [`dialogues/json/npc_chats.json`](../../dialogues/json/npc_chats.json) | Placeholder dialogue lines for `NPC1`. | Contains joke/meme test lines (`"Haiii antek antek asingg"`, `"HIDUPP J0K0W1!!!"`, `"desa kelabu"`). | `dialogue.tscn` | `REMOVE_CANDIDATE` | Replace with authentic Negeri Kelabu town dialogue during Stage 5. |
| `arts/characters/NPC/` (Idle 4-dir, Walk 4-dir, 8-dir rotations) | Chibi top-down sprite frames currently assigned to `player.tscn`. | Crisp individual PNG frames (`frame_000..005.png`); currently misfiled under `NPC/` relative to `player.tscn`. | `player.tscn` | `REVIEW_REQUIRED` | Confirm whether this character art is the intended MC placeholder/base or an NPC sprite, and standardize sprite scale. |
| `arts/characters/player/` (`Unarmed_*_with_shadow.png`) | 64x64 sprite sheets (Idle, Walk, Run, Hurt, Death) currently assigned to `NPC1.tscn`. | Standard RPG/action sheets; misfiled under `player/` relative to `NPC1.tscn`. | `NPC1.tscn` | `REVIEW_REQUIRED` | Confirm whether these sheets are external placeholder packs to replace or keep for prototyping. |
| `arts/environment/SIMPLE CITY 32X32.png` & `niru rumah1 v2.png` | City tileset (32x32) and house sprite (used at 37x37 in `world.tscn`). | `SIMPLE CITY 32X32.png` fits 32x32 grid; `niru rumah1 v2.png` has mismatched 37x37 tile region. | `world.tscn` | `REVIEW_REQUIRED` | Owner must confirm canonical tile dimensions (`32x32` vs `16x16`) and whether `niru rumah1 v2.png` is custom keeper art. |
| `arts/environment/survivalgame-appletree.png`, `apple-icon.png`, `arts/object/item sample kayu.png` | Tutorial foraging & wood sample art. | Generic prototype sprites (`inventory/items/item sample kayu.png.import` is also orphaned in `inventory/items/`). | `apple_tree.tscn`, `apple_collectable.tscn`, `apple.tres`, `wood.tres` | `REMOVE_CANDIDATE` | Unlikely to fit final Indonesian town setting unless repurposed. |
| `arts/dialogue_box.png`, `arts/inventory_art/*` | 9-patch dialogue box and inventory grid/slot pixel art. | Clean functional UI placeholder assets. | `dialogue.tscn`, `inv_ui.tscn`, `inv_ui_slot.tscn` | `KEEP` | Good placeholder/baseline UI sprites until dedicated UI art polish. |
| [`project.godot`](../../project.godot) | Godot 4.7 project config (`GL Compatibility`, `canvas_items` scale `3.5`, nearest filter `0`). | Sound baseline for pixel art; `autoloads=[]`; input map mixes `ui_accept` with raw letter actions `e` and `i`. | Entire project | `KEEP` (with minor `REFACTOR` later) | Keep renderer, stretch mode, and nearest texture filter; refactor input actions to semantic names (`interact`, `inventory`) upon approval. |
| [`addons/godot_mcp/`](../../addons/godot_mcp/plugin.cfg) | Godot MCP editor bridge v0.1.2. | Installed and enabled in `project.godot`. | Godot MCP server | `KEEP` | Essential development integration per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §10. |

---

## 3. Godot Runtime Verification Status

Per `godot_status` queried during this audit:

| Field | Observed Value | Meaning |
| --- | --- | --- |
| `server_version` | `"0.1.2"` | Godot MCP server is active and connected. |
| `project_found` / `project_name` | `true` / `"Negeri Kelabu"` | Project root is detected correctly. |
| `addon_installed` | `true` | `addons/godot_mcp` is present and enabled. |
| `godot` | `null` | **Godot 4.7 executable is not detected** by the MCP server. |
| `editor_connected` / `scene_backend` | `false` / `"unavailable"` | **Live Godot editor bridge is offline.** |
| `runs` | `[]` | **No runtime execution has been performed.** |

**Limitation:** Runtime verification (`godot_run_start` / `godot_run_output`) cannot be executed yet, so **zero** prototype behaviors are marked `VERIFIED`.

**Requirements to Enable Runtime Verification:**
1. Install or locate the **Godot 4.7** executable and configure its path so the Godot MCP server detects it (e.g., `GODOT_PATH` / system `PATH` / MCP server env config).
2. Open the project in the Godot 4.7 editor with the `Godot MCP` plugin active so `editor_connected` becomes `true` and `.godot/godot_mcp/session.json` is generated.
3. Run [`scenes/world.tscn`](../../scenes/world.tscn) via `godot_run_start` (mode `"process"`) and inspect `godot_run_output` (level `"error"`).

---

## 4. Documented Conflicts & Unresolved Decisions Summary

1. **District List Discrepancy:** [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md) §9.2 (*Food & Street Vendor, Industrial, Residential, Slum*) vs. §14.2 (*Industrial & Commercial, Residential, City Park, Slum*).
2. **Failed Sleep Service vs. Health Drain:** `PROJECT_CONTEXT.md` §13.1 lists failed sleep service under Health drain sources, whereas the revised Sleep Cycle rules (§12.2) specify significant Stamina reduction only.
3. **Governance Link in `AGENTS.md`:** [`../../AGENTS.md`](../../AGENTS.md) currently contains only the `godot-mcp` managed block; adding a reference to [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) is still awaiting owner approval.
4. **`UNDECIDED` Baseline Numbers:** Currency name/scale, debt principal & interest, calendar days/month, hospital service fee, exact stamina reduction, one-day cooldown unit, 0-Health/fainting penalties, final attributes, NPC roster, and target platforms.

