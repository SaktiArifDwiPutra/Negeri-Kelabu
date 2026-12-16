# GOAL-020C — Friendship, Gift & Relationship UI

**Goal ID:** `GOAL 20C`  
**Completion Status:** `VERIFIED / COMPLETED` *(Implemented & owner-approved `2026-12-16`)*  
**Feature Condition:** `BUILD`

---

## 1. Goal Objective

Implement the complete **Friendship, Daily Gifting, Preference Discovery, Dating Unlock Flower, Thread Indicator, and 3-Tab `Inv_UI`** system for named `LivingNPC` characters (`Bu Sari`, `Raka`, `Syera`), while keeping `AmbientNPC` excluded from relationships, `Reputation` strictly separate and unimplemented, `E` dedicated to world interactions, and `F`/Right-Click dedicated to `FOOD` quick-use.

---

## 2. Implemented Features & Files

### A. Characters, Starter Gift Catalog & Wild Pickups
- **`Syera` (`romance_capable = true`, 22yo café waitress/barista):**
  - Exported `40` pixel-art sprites (`arts/characters/living/syera/`), [`resources/npcs/syera_frames.tres`](../../../resources/npcs/syera_frames.tres), [`resources/npcs/profiles/syera.tres`](../../../resources/npcs/profiles/syera.tres), and [`dialogues/json/syera_dialogue.json`](../../../dialogues/json/syera_dialogue.json) (supporting gradual `Stranger`/`Acquaintance` → `Close` → `Friend` → `Bestfriend+` openness via `min_tier`).
  - Added schedule anchors `AnchorSyeraCourtyard` ([`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn)) and `AnchorSyeraSunsetWalk` ([`scenes/world.tscn`](../../../scenes/world.tscn)), and registered `syera.tres` in [`scripts/npc_manager.gd`](../../../scripts/npc_manager.gd).
- **Starter Gift Catalog (`7` Items) & Preferences:**
  - Configured `gift_favorite_ids`, `gift_like_ids`, `gift_dislike_ids`, `gift_hate_ids`, and `flower_rejection_lines` on `NpcProfile` ([`scripts/npc_profile.gd`](../../../scripts/npc_profile.gd)) and [`bu_sari.tres`](../../../resources/npcs/profiles/bu_sari.tres), [`raka.tres`](../../../resources/npcs/profiles/raka.tres), and [`syera.tres`](../../../resources/npcs/profiles/syera.tres).
  - Created `16×16` icons (`arts/items/{cokelat,mainan,kue_stroberi,bunga_mawar}.png`) and [`ItemData`](../../../inventory/item_data.gd) resources (`cokelat.tres` `30 RCH`, `mainan.tres`, `kue_stroberi.tres`, `bunga_mawar.tres` `150 RCH` with `is_dating_unlock_flower = true`), registered in `GameState.ITEM_RESOURCE_PATHS`.
  - Added `cokelat.tres` and `bunga_mawar.tres` to [`scripts/warung_shop.gd`](../../../scripts/warung_shop.gd); placed daily-respawning outdoor pickups (`WildPickupMainan` & `WildPickupKueStroberi` via [`scripts/world_wild_pickup.gd`](../../../scripts/world_wild_pickup.gd)) in [`scenes/world.tscn`](../../../scenes/world.tscn).

### B. Friendship Progression, Daily Interactions & Dating Unlock Flower ([`scripts/game_state.gd`](../../../scripts/game_state.gd))
- **Progression Tiers:** Ordinary `Stranger (25)` → `Acquaintance (50)` → `Close (100)` → `Friend (150)` → `Bestfriend (200)` → `BESTFRIEND_MAX`; Romance-capable `DATING (150)` → `LOVERS (200)` → `LOVERS_MAX` → explicit `propose_marriage()` → `MARRIED (200)` → `SOULMATE (200)` → `SOULMATE_MAX`.
- **Carryover & Demotion:** Surplus points carry over on promotion; downward boundary crossings carry negative deltas and apply an extra `-10` penalty per boundary crossed, clamping at `Stranger 0` and protected floors `Dating 0` / `Married 0`. `*_MAX` tiers ignore positive gains and negative deductions/demotions.
- **Daily Tracking (`00:00` via `GameClock.get_calendar_day_index()`):** `+1` on first daily `LivingNPC` talk (`0` on repeat talks), `1` delivered gift per NPC per day (`+11/day` max normal gain), once-per-milestone unlock ledger (`achieved_milestones`), and verified ordinary gift discovery (`discovered_gifts`).
- **Five Distinct `Dating Unlock Flower` Cases:** `< BESTFRIEND` (`-15` + consume), `BESTFRIEND` pre-MAX (`0` + persistent lock + consume), `BESTFRIEND_MAX` → `DATING (0)` (+ consume), non-romanceable rejection (`0` + consume), and already-locked repeat (`"Aku belum boleh memberikannya sekarang."`, preserving flower & allowance).

### C. Hotbar World Drop Gifting & Thread Indicator
- **[`scripts/interaction_detector.gd`](../../../scripts/interaction_detector.gd), [`scenes/hotbar_hud.tscn`](../../../scenes/hotbar_hud.tscn), [`scripts/hotbar_hud.gd`](../../../scripts/hotbar_hud.gd):** Drag-gated `WorldDropCatcher` reuses `InteractionDetector.is_interactable_in_range()` (no separate radius). Out-of-range drops do nothing silently; in-range `AmbientNPC` triggers `"Aku nggak kenal dia siapa."` without item/allowance loss; quest-protected items and already-gifted-today checks preserve items with exact MC monologues.
- **[`scripts/thread_indicator_widget.gd`](../../../scripts/thread_indicator_widget.gd), [`dialogues/dialogue.tscn`](../../../dialogues/dialogue.tscn), [`dialogues/dialogueNPC.gd`](../../../dialogues/dialogueNPC.gd), [`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd), [`scripts/living_npc.gd`](../../../scripts/living_npc.gd):** Exported `12` pixel-art Thread Indicator sprites (culminating in the Red Thread of Destiny for `Soulmate` & `SOULMATE_MAX`), rendered at bottom-right of `LivingNPC` dialogue bubbles (hidden on `AmbientNPC` and MC monologues, no numerical points displayed).

### D. 3-Tab `Inv_UI` Integration ([`inventory/inv_ui.tscn`](../../../inventory/inv_ui.tscn), [`inventory/inv_ui.gd`](../../../inventory/inv_ui.gd))
- Adapted `Panel` (`308 × 177 px` inside `329.1 × 185.1 px`) with top-left `X` button and tabs **`Inventory`**, **`Pertemanan`**, and **`Hadiah`** (`I` toggles open/close cleanly).
- **`Pertemanan`:** Displays `Bu Sari`, `Raka`, and `Syera` portraits, sharp progress bars/points, current tier names, and Thread Indicators; selecting an NPC carries over directly into `Hadiah` detail view.
- **`Hadiah`:** Main view shows NPC portraits & names only; detail view shows `< Back` (returns to `Hadiah` list) and vertical list of the `6` ordinary starter gifts (`???` vs. verified reaction, excluding `Bunga Mawar`).

---

## 3. Verification Results (`VERIFIED`)

*(Verified after final edits; exact numbers recorded from tool runs.)*

- **LSP Diagnostics (`godot_code_diagnostics`):** Checked 13 scripts (`0` errors, `0` warnings).
- **Project Validation (`godot_project_validate`):** Scanned 1094 files (29 resources, 25 scenes, 54 scripts) — `0` new errors (1 pre-existing `duplicate_uid` on legacy `item sample kayu.png`; 1 running-editor cache `stale_uid` on `dialogue.tscn` -> `uid://dl0vfkfa11rf5` matching `thread_indicator_widget.gd.uid`).
- **Automated Suites (`Godot_v4.7-stable_win64_console.exe --headless`):**
  - `test_goal20c.gd`: **69 passed, 0 failed**
  - Regression suites (`test_goal13` `66/66`, `test_goal14` `51/51`, `test_goal15` `39/39`, `test_goal16` `39/39`, `test_goal17` `1837/1837`, `test_goal18` `41/41`, `test_goal19` `32/32`, `test_goal20a` `31/31`, `test_goal20b` `25/25`, `test_non_stackable`, `test_inventory_full_refinement`): **100% pass (`0` failures)**
- **Live Graphical Godot 4.7 Verification (`test_live_goal20c.gd`):** Passed (`LIVE_GOAL20C_VISUALS_OK`, `EXIT: 0`) and visually verified `Syera` dialogue Red Thread + all 3 `Inv_UI` tabs in live viewport captures.

---

## 4. Known Limitations

- Milestone cutscene scripts, personal storylines, and `LOVERS_MAX -> MARRIED` proposal UI/prompts remain deferred (backend `propose_marriage()` API and once-per-milestone ledger are ready).
- Classic/vintage café building interior/district is not built yet (`Syera` commutes off-scene `09:00–15:00` and walks outdoors `15:00–20:00` at `syera_sunset_walk`).

