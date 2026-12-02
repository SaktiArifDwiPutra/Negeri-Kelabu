# Negeri Kelabu — Game Architecture

**Document Status:** Architectural Proposal (`PLANNED`) vs. Inspected Prototype Baseline  
**Engine:** Godot 4.7 | **Language:** GDScript 2.0 | **Renderer:** `GL Compatibility`  
**Governance:** Any new autoloads, managers, or architecture changes require proposal and approval per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §3 & §6.

---

## 1. Currently Implemented Architecture (Inspected)

Static inspection of [`../../project.godot`](../../project.godot) and all `.tscn` / `.gd` / `.tres` files confirms the current repository is an **early sandbox prototype** with no formal system architecture yet:

- **Autoloads:** None (`autoloads = []`).
- **Main Scene:** [`scenes/world.tscn`](../../scenes/world.tscn) (`Node2D` containing `NPC1`, `player`, `TileMap`, `apple_tree`).
- **Directory Layout:**
  - `scenes/` — `world.tscn`, `player.tscn`, `NPC1.tscn`, `apple_tree.tscn`, `apple_collectable.tscn`, `static_body_2d.tscn` (+ `npc_dialogue.gd`, `static_body_2d.gd`).
  - `scripts/` — `player.gd`, `NPC1.gd`, `apple_tree.gd`, `apple_collectable.gd`.
  - `dialogues/` — `dialogue.tscn`, `dialogueNPC.gd`, `json/npc_chats.json`.
  - `inventory/` — `inventory.gd`, `inventoy_item.gd`, `inv_ui.gd`, `inv_ui.tscn`, `inv_ui_slot.gd`, `inv_ui_slot.tscn`, `playerinv.tres`, `items/*.tres`.
  - `arts/` — Sprite and tileset assets.
- **Current Coupling & Technical Debt Observed:**
  - Node-path & name coupling: `scenes/npc_dialogue.gd` checks `body.name == "player"` and fetches `get_parent().get_node("dialogue")`.
  - Duck-typed tag method: `scripts/apple_tree.gd` checks `body.has_method("player")` instead of collision layers, groups, or typed class checks.
  - Disconnected UI/Data: `inventory/inv_ui.gd` preloads `res://inventory/playerinv.tres` directly instead of binding to `player.inv`; `apple_collectable.gd` prints `"+1 apples"` without modifying `Inv`.
  - Mixed scene/script placement: `npc_dialogue.gd` and `static_body_2d.gd` live inside `scenes/` alongside `.tscn` files; `static_body_2d.*` duplicates `apple_collectable.*`.
  - Legacy `TileMap` node: `world.tscn` uses Godot's deprecated `TileMap` node rather than `TileMapLayer` nodes.

---

## 2. Proposed Godot 4.7 Architecture (`PLANNED` — Requires Approval)

The target architecture prioritizes **modularity, data-driven content, clear ownership, and save/load readiness** without overengineering.

### 2.1 High-Level System Boundaries

```text
Game Root / Scene Flow
├── Core State & Services (Minimal Autoloads — approval required per autoload)
│   ├── GameClock        (Time, day phase, calendar, sleep cycle state)
│   ├── GameState        (Player stats, money, debt, story/world flags, save/load)
│   └── EventBus / Signals (Cross-system decoupled notifications, kept lean)
├── World & Districts (Modular district scenes + DistrictData resources)
│   ├── District Scene   (TileMapLayer ground/walls/props, portals, NPC anchors, interactables)
│   └── Interior Scenes  (Kontrakan/House, Hospital, Factory, Restaurant, Shops)
├── Entities
│   ├── Player           (Movement, interaction detector, outfit visuals, local controller)
│   ├── LivingNPC        (Schedule follower, dialogue/gift/relationship target)
│   └── AmbientNPC       (Lightweight path/idle walker, density-managed)
├── Gameplay Modules
│   ├── InventorySystem  (Inv / ItemData resources, stacks, categories, equip/eat/gift)
│   ├── SurvivalSystem   (Health, Stamina, Hunger, breakfast & doctor hooks)
│   ├── JobMinigameHost  (Launches/terminates self-contained job minigame scenes)
│   └── EconomySystem    (Wallet, shop pricing, debt installments, event-driven inflation)
└── UI Layer (Dedicated CanvasLayer HUD, DialogueBox, Inventory, Roster, Menus)
```

### 2.2 Scene Organization (`PLANNED`)
- **World / Districts:** Each district is an independent `.tscn` loaded via a scene transition/region manager rather than one monolithic map, enabling modular updates (GDD §13 / `WORLD_DESIGN.md`).
- **HUD Separation:** Place HUD, Inventory UI, and Dialogue UI inside dedicated `CanvasLayer` roots managed by UI scenes—not parented directly inside `player.tscn` world transforms.
- **Job Minigames:** Each profession minigame lives in its own isolated scene/module implementing a shared contract (start shift config → emit completion result with performance score/outcome → return control and advance clock).

### 2.3 Data-Driven Configuration (`PLANNED`)
Use Godot `Resource` subclasses (`.tres`) for structured, editor-friendly data and JSON (or `Resource` tables) for dialogue/narrative scripts:
- `ItemData` (`Resource`): `id`, `display_name`, `category` (food, gift, clothing, key_item, material), `icon`, `base_price`, `hunger_restore`, `stamina_restore`, `stackable`.
- `DistrictData` (`Resource`): `district_id`, `scene_path`, `connected_districts`, `unlock_flag`, `ambient_cap`, `buildings`.
- `NpcProfile` (`Resource`): `npc_id`, `display_name`, `is_romanceable`, `gift_preferences` (like/neutral/dislike), `schedule_entries`.
- `JobData` (`Resource`): `job_id`, `minigame_scene`, `shift_start`, `shift_end`, `required_outfit_id`, `base_pay`, `is_illegal`.

### 2.4 Signals & Event Communication (`PLANNED`)
- **Local interactions** use direct node signals (`Area2D`, `Interactable` component emitting `interacted(actor)`).
- **Global broadcasts** (e.g., `time_ticked`, `day_phase_changed`, `day_started`, `month_ended`, `world_flag_changed`, `inflation_event_triggered`) flow through typed signals on the relevant core service or a minimal `EventBus` so unrelated systems (UI, NPCs, Shops, Debt) stay decoupled.

### 2.5 NPC Scheduling (`PLANNED`)
- Living NPCs query `(day_phase / time, day_type, world_flags)` against their `NpcProfile` schedule entries to resolve target district, position/anchor, and active behavior.
- If an NPC is in a non-loaded district, their simulated position/availability updates via lightweight data state rather than keeping every district scene loaded in memory.

### 2.6 Event Triggers & Semi-Dynamic World (`PLANNED`)
- A centralized condition evaluator checks triggers on key boundaries (`day_started`, `month_ended`, `interaction`, `relationship_tier_changed`, `job_shift_ended`):
  - **Scheduled Time Triggers:** Calendar date matches (debt due date, family letters, scheduled inflation, factory closure date).
  - **Player Triggers:** Milestone completion, job choices, relationship thresholds, illegal-work exposure.
- Trigger outcomes mutate explicit `world_flags` / `price_modifiers` / `npc_state` dictionaries—ensuring deterministic, inspectable world changes with zero unguided randomness.

### 2.7 Save/Load Compatibility (`PLANNED`)
Design all persistent state around serializable data structures from the start so save/load does not require retrofitting scenes:
- **Save Payload Scope:**
  - Player identity (`mc_name`, equipped outfit, housing tier, current district & spawn/coords).
  - Survival stats (`health`, `stamina`, `hunger`, `sleep_cycle_mode`).
  - Calendar & time (`day`, `month`, `year`, `hour`, `minute`).
  - Economy & debt (`cash`, `debt_remaining`, `grace_used`, `price_modifiers`).
  - Inventory & storage (`player_inventory`, `fridge_stock`, owned outfits/furniture).
  - NPCs (`relationship_points`, `relationship_tier`, `gifted_today`, `npc_life_flags`).
  - World & narrative (`unlocked_districts`, `world_flags`, `job_history`, `criminal_record`, `completed_events`).
- Store a `save_version` integer in every save file to support future migration cleanly.

### 2.8 Expandability (`PLANNED`)
- New districts register via `DistrictData` + scene path without editing existing district geometry.
- New jobs plug into the Job Minigame Host via `JobData` + self-contained minigame scene.
- Future story updates (such as the late-game Missing Friend expansion) read existing `world_flags` and `save_version` migrations without rewriting base-game systems.

