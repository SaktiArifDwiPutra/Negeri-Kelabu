# Negeri Kelabu — Game Architecture

**Document Status:** Inspected Baseline + `PROPOSED` Target Architecture  
**Engine:** Godot 4.7 | **Language:** GDScript 2.0 | **Renderer:** `GL Compatibility`  
**Governance:** Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §3 & §6, everything in Sections 2–6 is **`PROPOSED`**, not `CONFIRMED` or authorized for implementation until explicitly approved by the project owner.

---

## 1. Existing Prototype Architecture (Inspected)

Static inspection confirms the repository is an early sandbox with no formal architecture yet (detailed component audit in [`PROJECT_BASELINE_AUDIT.md`](PROJECT_BASELINE_AUDIT.md)):

- **Autoloads:** None (`autoloads = []`).
- **Main Scene:** [`scenes/world.tscn`](../../scenes/world.tscn) (`Node2D` containing `NPC1`, `player`, `TileMap`, `apple_tree`).
- **Observed Coupling & Technical Debt:**
  - Hardcoded node/name lookups (`body.name == "player"`, `get_parent().get_node("dialogue")`, `body.has_method("player")`).
  - `inventory/inv_ui.gd` preloads `res://inventory/playerinv.tres` instead of binding to runtime player state; `apple_collectable.gd` does not add items to inventory.
  - Scripts mixed in `scenes/` (`npc_dialogue.gd`, `static_body_2d.gd`) and duplicate `static_body_2d.*` files.
  - Legacy `TileMap` node instead of Godot 4 `TileMapLayer` nodes.

---

## 2. Proposed Project Structure (`PROPOSED`)

```text
res://
├── autoloads/                  # Minimal global singletons (approval required per script)
├── scenes/
│   ├── main/                   # Root bootstrap / scene-transition host & menus
│   ├── player/                 # Player scene + local interaction/visual helpers
│   ├── npcs/                   # LivingNPC & AmbientNPC base scenes
│   ├── minigames/              # Isolated job minigame scenes (chef, waiter, etc.)
│   └── props/                  # Reusable interactable world props (beds, doors, stalls)
├── world/
│   ├── districts/              # Modular district .tscn scenes (TileMapLayer + portals + anchors)
│   └── interiors/              # Building interior .tscn scenes (kontrakan, hospital, workplaces)
├── scripts/
│   ├── core/                   # Plain data classes (clock logic, economy math, trigger evaluator)
│   ├── components/             # Reusable node components (Interactable, ScheduleAgent)
│   ├── systems/                # Scene-local system controllers (JobRunner, ShopController)
│   └── entities/               # Entity behavior scripts (player.gd, living_npc.gd)
├── resources/                  # Custom Resource scripts & .tres data definitions
│   ├── items/                  # ItemData (.tres) for food, gifts, outfits, key items
│   ├── npcs/                   # NpcProfile (.tres) rosters, preferences, schedules
│   ├── jobs/                   # JobData (.tres) shift hours, outfit reqs, pay, minigame ref
│   ├── districts/              # DistrictData (.tres) connections, unlock flags, caps
│   └── events/                 # World/Family/Debt event definitions
├── dialogues/
│   ├── data/                   # Externalized JSON dialogue tables
│   └── ui/                     # Dialogue UI scenes & controller
├── ui/
│   ├── hud/                    # Main HUD CanvasLayer (clock, survival bars, cash, prompts)
│   ├── inventory/              # Inventory & outfit UI
│   ├── menus/                  # Title, pause, save/load, phone/roster/debt status screens
│   └── theme/                  # Pixel-art Theme resources and fonts
├── arts/                       # Sprites, tilesets, UI art, portraits (kept organized by domain)
├── audio/                      # BGM, ambient district loops, UI/gameplay SFX
├── addons/                     # Installed plugins (godot_mcp)
└── docs/                       # Governance, design, technical specs, and dev logs
```

**Directory Responsibility Principle:** Keep `.tscn` files cleanly separated from data `.tres` definitions (`resources/`) and pure logic (`scripts/`), while grouping self-contained UI (`ui/`) and modular districts (`world/`) so additions never require restructuring existing folders.

---

## 3. Proposed Core Architecture & System Boundaries (`PROPOSED`)

### 3.1 System Responsibilities

| Domain | Responsibility | Boundary / Ownership Rule |
| --- | --- | --- |
| **Game State** | Holds authoritative runtime session state (`mc_name`, `world_flags`, `story_stage`, `unlocked_districts`, `active_district_id`) and coordinates state resets/loads. | Does **not** contain UI or scene-specific rendering logic. |
| **Time & Calendar** | Tracks `year`, `month`, `day`, `hour`, `minute`, `day_phase`, and `sleep_cycle_mode` (Normal vs. Night Cycle, hospital cooldown state). Emits tick/phase/day/month signals. | Does **not** directly modify survival stats or debt balances; listeners react to its boundary signals. |
| **Player Data & Survival** | `Player` scene handles movement, collision, outfit visuals, and `Interactable` detection. Survival state tracks `Health`, `Stamina`, `Hunger`, fainting thresholds (`23:00` / `05:00`), and morning breakfast hooks. | Movement/input stays in `Player`; numeric survival state lives in serializable player data so scenes can reload freely. |
| **Inventory & Items** | Manages slot array, item stacking, categories (`food`, `gift`, `clothing`, `key_item`, `material`), and `fridge_stock` storage. | Exposes clean `add_item()`, `remove_item()`, `has_item()` APIs; UI observes signals rather than owning data. |
| **Economy & Transactions** | Manages fictional currency wallet, shop price lookup (applying event-driven `price_modifiers`), `Main Debt` installments/interest/grace tracking, and rent. | Price changes happen **only** via explicit inflation/event triggers, never random daily drift. |
| **NPC Data & Schedules** | `LivingNPC` queries `NpcProfile` schedules by `(day_phase, time, world_flags)` to choose district, anchor, and dialogue set. `AmbientNPC` spawns up to `DistrictData.ambient_cap` with 2–3 generic lines. | Permanent NPC life changes (moves, jobs, marriage) mutate persistent `npc_state` **only** via event triggers. |
| **Dialogue & Relationships** | `DialogueRunner` displays both automatic and interactive choice lines from JSON, forwarding choice outcomes to `EventBus`/flags. `RelationshipManager` tracks tiers, `1 gift/day` limit, and gift preferences. | Dialogue UI displays text/choices only; condition checks and state mutations live in dialogue/event controllers. |
| **Jobs & Minigames** | `JobRunner` validates shift entry (time window, required outfit, firing status), loads the isolated minigame scene, captures score/outcome, advances clock to shift end, and applies pay/warnings/firing. | Minigame scenes know **nothing** about global debt/NPCs—they emit a single `shift_completed(result)` payload. |
| **World Events & Consequences** | Evaluates scheduled calendar triggers (debt due dates, family letters, scheduled inflation) and player triggers (job tenure, illegal-work flags, milestones) to mutate `world_flags` and unlockables. | Deterministic rule evaluation; *"world surprises the player, never the developer."* |
| **District Transitions** | `DistrictLoader` (under `Main` root scene) swaps active district/interior `.tscn` via portal IDs, places `Player` at the target spawn `Marker2D`, and spawns scheduled NPCs for that district. | Districts are self-contained scenes; they never preload or directly reference sibling districts. |
| **Save & Load** | Serializes/deserializes a single versioned snapshot dictionary from core state containers to `user://saves/`. | Reads/writes state data only; triggers a clean district reload upon load. |

---

## 4. Data-Driven Design (`PROPOSED`)

Avoid overengineering by matching each data format to its editing workflow:

| System | Recommended Format | Rationale |
| --- | --- | --- |
| Items, Outfits, Food | Custom `Resource` (`ItemData` `.tres`) | Inspector-friendly for icons, prices, restore values, and job-tag references. |
| Living NPC Profiles & Schedules | Custom `Resource` (`NpcProfile` `.tres`) | Keeps portrait/sprite refs, gift preferences, and schedule blocks cleanly typed. |
| Jobs & Districts | Custom `Resource` (`JobData`, `DistrictData` `.tres`) | Links `PackedScene` paths/UIDs safely so renaming scenes doesn't break string paths. |
| Dialogue & Narrative Scripts | `JSON` (`dialogues/data/*.json`) | Fast to author, diff, and localize large volumes of automatic & branching Indonesian/English dialogue. |
| World/Family/Inflation Event Tables | `JSON` or `Resource` (start simple with `Resource`/GDScript data table) | Keeps trigger conditions and outcomes inspectable without building a custom node-graph tool. |
| Save Files | `JSON` (or binary `ConfigFile` / `FileAccess`) in `user://` | Human-inspectable during development with explicit `save_version` migration support. |

---

## 5. Autoload Strategy (`PROPOSED`)

Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §6, autoloads must stay **strictly minimal** and require explicit approval before creation.

### Proposed Minimal Autoloads (3 Total)
1. **`GameClock`** — Must persist seamlessly across district transitions, interiors, and job minigames so time, day phases, sleep deadlines (`23:00` / `05:00`), and hospital cooldowns stay continuous.
2. **`GameState`** — Holds the single source of truth for persistent runtime data (player survival/outfit, inventory, economy/debt, NPC relationships/flags, world flags) and handles save/load snapshots across scene swaps.
3. **`EventBus`** — Lightweight typed signal hub **strictly for cross-cutting broadcasts** (`day_started`, `day_phase_changed`, `world_flag_changed`, `inflation_triggered`, `dialogue_requested`) so decoupled systems do not traverse node trees.

### Kept Scene-Local (NOT Autoloads)
- **`Main` / `DistrictLoader` & `HUD`:** Owned by the active root `Main.tscn` gameplay scene (so Title Screen / Main Menu doesn't carry gameplay HUD or world nodes).
- **`Player`, `LivingNPC`, `AmbientNPC`:** Local to loaded district/interior scenes.
- **`DialogueUI`, `InvUI`, `ShopUI`:** Local `CanvasLayer` UI panels managed under `Main.tscn`'s UI root.
- **`JobMinigame` scenes:** Instantiated on demand during shifts and freed immediately after shift evaluation.

---

## 6. Proposed Save Architecture (`PROPOSED`)

All persistent gameplay state should map cleanly into one versioned save dictionary so future updates (like the Missing Friend expansion) remain backwards-compatible:

```json
{
  "save_version": 1,
  "saved_at_iso": "2026-12-02T13:20:00",
  "calendar": {
    "year": 1,
    "month": 1,
    "day": 1,
    "hour": 8,
    "minute": 0,
    "sleep_cycle_mode": "normal",
    "hospital_service_cooldown": 0
  },
  "player": {
    "mc_name": "",
    "current_district_id": "residential",
    "spawn_marker": "from_start",
    "equipped_outfit_id": "casual_default",
    "owned_outfit_ids": ["casual_default"],
    "housing_tier": "kontrakan_basic",
    "owned_furniture_ids": [],
    "health": 100,
    "stamina": 100,
    "hunger": 100,
    "attributes": {}
  },
  "inventory": {
    "backpack_slots": [],
    "fridge_slots": []
  },
  "economy": {
    "currency": 0,
    "debt_remaining": 0,
    "debt_grace_used": false,
    "price_modifiers": {}
  },
  "npcs": {
    "relationships": {},
    "gifted_today": [],
    "npc_life_states": {}
  },
  "career": {
    "active_job_id": "",
    "job_tenure_days": {},
    "warnings": {},
    "criminal_record": false
  },
  "world": {
    "unlocked_districts": [],
    "world_flags": {},
    "completed_events": []
  }
}
```

---

## 7. Core System Dependency Analysis (`PROPOSED`)

```mermaid
flowchart TD
    GS["GameState & Save Schema"] --> TC["Time & Calendar (+ Sleep Cycle)"]
    GS --> PC["Player Controller & Interaction"]
    PC --> DS["District Transitions & World"]
    TC --> SV["Survival Needs (HP / Stamina / Hunger)"]
    GS --> INV["Inventory & Items"]
    INV --> SV
    PC --> DLG["Dialogue System"]
    TC --> NPC["Living NPC Schedules"]
    DS --> NPC
    INV --> REL["Relationships & Gifting"]
    DLG --> REL
    NPC --> REL
    TC --> ECO["Economy, Shops & Debt"]
    INV --> ECO
    TC --> JOB["Jobs & Minigame Runner"]
    SV --> JOB
    INV --> JOB
    ECO --> JOB
    TC --> EVT["World Events & Persistent Consequences"]
    REL --> EVT
    JOB --> EVT
    ECO --> EVT
    GS --> SL["Save / Load Serialization"]
    EVT --> SL
```

### Why This Implementation Order Matters
1. **Game State + Time & Calendar first:** Almost every life-sim system (survival drain, shop hours, NPC schedules, monthly debt installments, sleep cycle cutoffs, event triggers) subscribes to clock/calendar boundaries and writes into `GameState`.
2. **Player Controller + Interaction + District Transitions next:** Establishes a testable, navigable world with unified interaction before layering UI and NPCs on top.
3. **Inventory + Survival Needs before Jobs:** Work shifts consume stamina/time, require outfits (`Inventory`), and reward cash needed to buy food (`Hunger`) and medical care (`Health`).
4. **Dialogue + NPC Schedules before Relationships:** Living NPCs need schedules to appear in the right district and a semi-interactive dialogue box before gifting/relationship progression can work.
5. **Economy + Job Minigames before World Events:** Debt installments, shops, and active jobs form the core daily survival loop; delayed consequences (layoffs, inflation, family letters) layer on top once the base loop is playable.
6. **Save/Load Serialization wired progressively from the start:** Defining the `GameState` schema early ensures each new system stores serializable state instead of requiring painful scene refactors later.
