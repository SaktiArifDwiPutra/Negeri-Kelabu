# Changelog

All notable changes to **Negeri Kelabu** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).  
Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §8, historical entries must never be fabricated or silently rewritten.

---

## [Unreleased]

### Changed (Post-20B — Hotbar-First Item Intake — `VERIFIED`)
- **2026-12-15:** Updated default item intake routing in [`scripts/game_state.gd`](../../scripts/game_state.gd) (`add_item()`, `can_add_item()`, feeding `try_collect_world_item()`, `collect_item()`, and `purchase_item()`) to merge/fill the `6`-slot **Hotbar** first and overflow remaining quantities into the `12`-slot **Backpack** only after the Hotbar is full (`add_item_to_container()` and `can_add_item_to_container()` remain strictly single-container).
- **Equipment Compatibility:** Added `equip_from_container()`, updated `equip_from_backpack()` split swaps to check `can_add_item_to_container(ContainerType.BACKPACK, ...)` instead of combined Hotbar+Backpack capacity, and expanded `_find_outfit_location()` / `has_outfit_item()` / `get_owned_outfits()` / `equip_outfit()` across Equipment, Backpack, and Hotbar so outfits purchased into the Hotbar remain accessible from `WardrobeUI` while keeping `Inv_UI` `Equip` and `FOOD`-only Hotbar quick-use rules unchanged.
- **Verification:** Verified `0` LSP errors/warnings on modified/dependent scripts, `31/31` GOAL 20A assertions, `25/25` GOAL 20B assertions, `test_inventory_full_refinement.gd`, `test_non_stackable.gd`, GOAL 13–19 regression suites (`test_goal13`–`test_goal19`), and graphical live Godot 4.7 verification.

### Added / Changed (GOAL 20B — Persistent Hotbar HUD, Quick Transfers & Quick-Use Controls — `VERIFIED / COMPLETED`)
- **2026-12-15:** Implemented persistent bottom `HotbarHud`, synced `Inv_UI` Backpack↔Hotbar transfers, and `FOOD`-only quick-use controls (`VERIFIED / COMPLETED`).
- **Persistent Hotbar HUD & Selection Controls ([`scenes/hotbar_hud.tscn`](../../scenes/hotbar_hud.tscn), [`scripts/hotbar_hud.gd`](../../scripts/hotbar_hud.gd), [`scripts/game_state.gd`](../../scripts/game_state.gd), [`project.godot`](../../project.godot)):** Mounted `6`-slot `HotbarHud` (`layer = 2`, `"gameplay_hud"`) with `hotbar_1`..`hotbar_6` (`1–6`), scroll-wheel cycling, `quick_use` (`F`) + Right-Click `FOOD`-only consumption (leaving `E` strictly for world interactions), and automatic hiding during modals, Dialogue, transitions, and `WaiterMinigame`.
- **Adaptive `Inv_UI` Hotbar Strip & Bidirectional Transfers ([`inventory/inv_ui.tscn`](../../inventory/inv_ui.tscn), [`inventory/inv_ui.gd`](../../inventory/inv_ui.gd), [`inventory/inv_ui_slot.tscn`](../../inventory/inv_ui_slot.tscn), [`inventory/inv_ui_slot.gd`](../../inventory/inv_ui_slot.gd)):** Added synced `6`-slot `HotbarCard`, `To Hotbar` / `To Backpack` action button, `Shift + Left-Click` quick transfer, Backpack↔Hotbar/Backpack↔Backpack/Hotbar↔Hotbar drag-and-drop via `GameState.transfer_slot()`, full-container rejection toasts, and dynamic non-overlapping `PickupToast` placement.
- **Verification & Documentation:** Verified `0` LSP/script errors, `25/25` GOAL 20B suite assertions, GOAL 13–20A regression suites, and clean live Godot 4.7 runtime verification (`0` errors, `0` warnings); documented in [`features/GOAL-020B-HOTBAR-HUD-AND-TRANSFERS.md`](features/GOAL-020B-HOTBAR-HUD-AND-TRANSFERS.md) (`VERIFIED / COMPLETED`, approved `2026-12-15`).

### Added / Changed (GOAL 20A — Separate Hotbar Storage Refactor — `VERIFIED / COMPLETED`)
- **2026-12-15:** Verified separate `12`-slot Backpack and `6`-slot Hotbar storage architecture in `GameState` (`VERIFIED / COMPLETED`).
- **Separate Hotbar Storage & Container APIs ([`scripts/game_state.gd`](../../scripts/game_state.gd)):** Introduced independent `HOTBAR_SIZE = 6` (`ContainerType.HOTBAR`) storage alongside `INVENTORY_SIZE = 12` (`ContainerType.BACKPACK`), unified shared container helpers (`_merge_and_fill_slots`, `_deduct_from_slots`, `_count_in_slots`), `hotbar_changed` / `container_changed` signals, `add_item_to_container()`, `remove_item_from_slot()`, `consume_food_in_container()`, and atomic `transfer_slot()` (moves, cap-10 merges, full-stack swaps, and safe full-container/partial-split rejections).
- **Backward Compatibility & Ownership Aggregation:** Preserved Backpack-default pickups (`try_collect_world_item`) and shop purchases (`purchase_item`), Equipment ↔ Backpack separation (`equip_from_backpack`, `unequip_slot`, `has_outfit_item`, `get_owned_outfits`), and existing `consume_food_at_slot()` while updating `has_item()`, `get_item_count()`, and `remove_item()` to cover both Backpack and Hotbar.
- **Verification & Documentation:** Verified `0` LSP/script errors, `29/29` GOAL 20A assertions (`test_goal20a.gd`), and GOAL 10–19 regression suites; documented in [`features/GOAL-020A-SEPARATE-HOTBAR-STORAGE.md`](features/GOAL-020A-SEPARATE-HOTBAR-STORAGE.md) (`VERIFIED / COMPLETED`, approved `2026-12-15`).

### Added / Changed (GOAL 19 — Semi-Interactive Dialogue System — `VERIFIED / COMPLETED`)
- **2026-12-15:** Implemented Semi-Interactive Dialogue System supporting Automatic chains, Interactive choices, context-aware conversations for `Bu Sari` and `Raka`, and clean Indonesian `npc_chats.json` (`VERIFIED / COMPLETED`).
- **Semi-Interactive Dialogue UI & Schema ([`dialogues/dialogueNPC.gd`](../../dialogues/dialogueNPC.gd), [`dialogues/dialogue.tscn`](../../dialogues/dialogue.tscn)):** Added `ChoiceContainer` (`VBoxContainer`), `start_conversation()` supporting Automatic `next` chaining and Interactive choice branches, `choice_selected` / `conversation_completed` signals, strict choice input/background-click safety, JSON & graph validation, and safe `_owns_tree_pause` ownership integrated with `GameState` modals and `SceneTransition`.
- **Clean Indonesian Dialogue & Context Selection ([`npc_chats.json`](../../dialogues/json/npc_chats.json), [`bu_sari_dialogue.json`](../../dialogues/json/bu_sari_dialogue.json), [`raka_dialogue.json`](../../dialogues/json/raka_dialogue.json)):** Replaced prototype meme strings with grounded Indonesian town dialogue; added location- and phase-aware (`scene_path`, `anchor_id`, `day_phase`) Automatic and Interactive conversations for `Bu Sari` and `Raka` wired via `NpcProfile.dialogue_file`, `NpcScheduleEntry.dialogue_node_id`, `LivingNPC.get_dialogue_request()`, and `npc_dialogue.gd`.
- **Verification & Documentation:** Verified `0` LSP/script errors, `28/28` GOAL 19 Phase 1 + `32/32` Phase 2 assertions, GOAL 13–18 regressions (`test_goal13`–`test_goal18`), and clean live Godot 4.7 runtime verification (`0` errors, `0` warnings); added [`features/GOAL-019-SEMI-INTERACTIVE-DIALOGUE.md`](features/GOAL-019-SEMI-INTERACTIVE-DIALOGUE.md) and updated `DEVELOPMENT_ROADMAP.md` (`VERIFIED / COMPLETED`, approved `2026-12-15`).

### Added / Changed (GOAL 18 — Living NPC Foundation & Daily Schedules — `VERIFIED / COMPLETED`)
- **2026-12-15:** Implemented Living NPC foundation with persistent identities and clock-driven daily schedules across districts:
  - **Living NPC Sprites & Resources:** Added `80` pixel-art animation frames for `Bu Sari` and `Raka` (`arts/characters/living/`) with SpriteFrames ([`resources/npcs/bu_sari_frames.tres`](../../resources/npcs/bu_sari_frames.tres), [`resources/npcs/raka_frames.tres`](../../resources/npcs/raka_frames.tres)) and data-driven profiles ([`resources/npcs/profiles/bu_sari.tres`](../../resources/npcs/profiles/bu_sari.tres), [`resources/npcs/profiles/raka.tres`](../../resources/npcs/profiles/raka.tres)).
  - **Schedule & Persistence Architecture:** Added [`NpcScheduleEntry`](../../scripts/npc_schedule_entry.gd), [`NpcProfile`](../../scripts/npc_profile.gd), [`NpcAnchor`](../../scripts/npc_anchor.gd), [`NpcSceneHost`](../../scripts/npc_scene_host.gd), [`LivingNPC`](../../scripts/living_npc.gd) ([`scenes/living_npc.tscn`](../../scenes/living_npc.tscn)), and the [`NpcManager`](../../scripts/npc_manager.gd) autoload ([`project.godot`](../../project.godot)) integrated with `GameClock`, `SceneTransition`, pause handling, blocked-travel `UNAVAILABLE_FALLBACK` recovery, and `Interactable` / `dialogueNPC` UI.
  - **District Anchors & Starter Schedules:** Added `NpcSceneHost` and `NpcAnchor` markers to [`scenes/world.tscn`](../../scenes/world.tscn) and [`scenes/kos_courtyard.tscn`](../../scenes/kos_courtyard.tscn) so `Bu Sari` and `Raka` commute between Kos Kelabu and neighborhood street/workplace locations by time of day while coexisting with `AmbientNPC`.
  - **Verification & Documentation:** Verified `0` LSP/script errors, `41/41` GOAL 18 suite assertions, `49/49` GOAL 18 deep audit checks, full GOAL 13–17 regression suites, and clean live Godot 4.7 runtime verification (`0` errors, `0` warnings); documented in [`features/GOAL-018-LIVING-NPC-FOUNDATION.md`](features/GOAL-018-LIVING-NPC-FOUNDATION.md) (`VERIFIED / COMPLETED`).

### Added / Changed (GOAL 17 — Ambient NPC System — `VERIFIED / COMPLETED`)
- **2026-12-14:** Replaced prototype `NPC1` placement in starter street with lightweight, density-capped unnamed Ambient NPCs:
  - Generated 3 original MC-proportioned (`92×92`, `0.5` world scale) Indonesian town variants (`arts/characters/ambient/variant_01..03/`, `resources/npcs/ambient_variant_01..03.tres`): male ochre batik (`variant_01`), neighborhood mother in loose hijab & floral *daster* (`variant_02`), and youth in cap & olive vest (`variant_03`).
  - Built [`scenes/ambient_npc.tscn`](../../scenes/ambient_npc.tscn) / [`scripts/ambient_npc.gd`](../../scripts/ambient_npc.gd) (`MoveMode.WANDER` / `STAND`, `collision_mask = 19` for NPC-to-NPC/player/wall collision with `test_move()` probing and prompt idle pauses, full-sprite-footprint clamping inside `roam_bounds` & `excluded_zones`, normalized `"idle/walk f/b/l/r"` animations without the `"idle down"` fallback bug, `face_toward()`, pause/modal guards, and deduplicated non-repeating `1–2`-line `"Warga"` conversations from [`dialogues/json/ambient_npc_chats.json`](../../dialogues/json/ambient_npc_chats.json)).
  - Extended [`dialogues/dialogueNPC.gd`](../../dialogues/dialogueNPC.gd) (`start_lines()`, `dialogue_finished`), [`scenes/npc_dialogue.gd`](../../scenes/npc_dialogue.gd), and [`dialogues/dialogue.tscn`](../../dialogues/dialogue.tscn) (single-line `Warga` speaker name box layout) while preserving legacy `NPC1` behavior and files untouched on disk.
  - Added [`scripts/ambient_npc_spawner.gd`](../../scripts/ambient_npc_spawner.gd) and [`scripts/ambient_npc_spawn_point.gd`](../../scripts/ambient_npc_spawn_point.gd) to [`scenes/world.tscn`](../../scenes/world.tscn) (`max_npcs = 3`: 2 wandering passersby + 1 standing loiterer, keeping building doors, shops, and player spawn areas clear).
  - Documented in [`features/GOAL-017-AMBIENT-NPC-SYSTEM.md`](features/GOAL-017-AMBIENT-NPC-SYSTEM.md) (`VERIFIED / COMPLETED`).

### Added / Changed (Inventory & Equipment Revamp — Phases 2A–2C — `VERIFIED / COMPLETED`)
- **2026-12-14:** Completed corrective revamp fixing Backpack input/selection bugs, separating equipped clothing from Backpack capacity, redesigning `InvUI`, and synchronizing `WardrobeUI` (superseding GOAL 16's original stay-in-Backpack behavior):
  - **Phase 2A (Input & Selection):** Removed Left Mouse Button from `ui_accept` in `project.godot` while preserving explicit LMB + keyboard `ui_accept` advancement and input consumption in `dialogues/dialogueNPC.gd`; refactored `inventory/inv_ui.gd` and `inv_ui_slot.gd/.tscn` so all 12 slots select cleanly via mouse or `WASD`/Arrow grid navigation, `Tab` cycles button focus, `Enter`/`Space` triggers only focused actionable buttons, non-action clicks clear button focus without triggering `Eat`/`Equip`, `InteractionDetector` clears prompts on `NOTIFICATION_PAUSED`, and `GameState.is_waiter_minigame_active()` blocks Inventory during `WaiterMinigameScene`.
  - **Phase 2B (Equipment Backend & Wardrobe Sync):** Added `ItemData.EquipSlot` (`HEAD`, `BODY`, `LEGS`, `FOOTWEAR`), tagged `waiter_uniform.tres` and `dark_jacket.tres` as `BODY`, added `GameState._equipment_slots` with `BODY` functional (`equip_from_backpack`, `unequip_slot`, atomic `12/12` full-Backpack swaps, `backpack_full` unequip protection, `equipment_changed`), updated `has_outfit_item()`/`get_owned_outfits()` to check both Equipment and Backpack, and synced `scripts/wardrobe_ui.gd`.
  - **Phase 2C (Redesigned Layout, Character Preview, Drag-and-Drop & HUD Visibility):** Rebuilt `inventory/inv_ui.tscn/.gd`, `inv_ui_slot.tscn/.gd`, and `inventory/equip_slot_ui.tscn/.gd` into a `296×156` Harvest Moon–inspired split UI featuring a live `1:1` pixel-art Character Preview (`AnimatedSprite2D`), single `Pakaian` (`BODY`) slot, `22×22` `4×3` Backpack grid, unobstructed bottom `PickupToast`, Backpack↔`Pakaian` drag-and-drop, and automatic `ClockHud` / `SurvivalHud` hide/restore via `GameClock.get_hud()` and `GameState.get_survival_hud()`.
  - Documented in [`features/REVAMP-INVENTORY-AND-EQUIPMENT.md`](features/REVAMP-INVENTORY-AND-EQUIPMENT.md) (`VERIFIED / COMPLETED`).

### Added / Changed (GOAL 16 — Clothing & Costume Shop — `VERIFIED / COMPLETED`)
- **2026-12-14:** Implemented purchasable outfits, `Player` sprite variant swapping, Backpack/Wardrobe equipping, **Toko Baju Kelabu**, and Restaurant Waiter uniform gating:
  - Generated 4-direction `Idle`/`Walk` pixel-art sprite sets (`arts/characters/outfits/{waiter_uniform,dark_jacket}/`), `16×16` icons (`arts/items/{waiter_uniform,dark_jacket}.png`), `ItemData.outfit_id` (`inventory/item_data.gd`), and non-stackable `Category.CLOTHING` resources (`waiter_uniform.tres` `45 RCH`, `dark_jacket.tres` `60 RCH`).
  - Added central outfit API in `scripts/game_state.gd` (`get_equipped_outfit`, `has_outfit_item`, `get_owned_outfits`, `equip_outfit`, `unequip_outfit`, `equip_clothing_at_slot`, `outfit_changed`), dynamic `SpriteFrames` swapping + cross-scene persistence in `scripts/player.gd`, and `Equip`/`Unequip` action support in `inventory/inv_ui.gd`.
  - Added `ClothingShopInteractable` (**Toko Baju Kelabu**) at `(496, 194)` in `scenes/world.tscn` reusing `WarungShopUI`, `WardrobeInteractable` (`scripts/wardrobe_interactable.gd`) + `scenes/wardrobe_ui.tscn` / `scripts/wardrobe_ui.gd` in `scenes/kos_mc_room.tscn`, and wired `resources/jobs/waiter_job.tres` (`required_outfit_id = &"waiter_uniform"`).
  - Documented in [`features/GOAL-016-CLOTHING-AND-COSTUME-SHOP.md`](features/GOAL-016-CLOTHING-AND-COSTUME-SHOP.md) (`TESTING`).

### Added / Changed (GOAL 15 — First Job Minigame: Restaurant Waiter — `VERIFIED` / `COMPLETED`)
- **2026-12-14:** Implemented playable real-time **Restaurant Waiter** minigame inside *Restoran Kelabu* and wired it to `waiter_job.tres`:
  - Created custom `32×32` restaurant pixel-art sheet (`arts/environment/restaurant_interior_sheet.png`), `resources/tilesets/restaurant_interior_tileset.tres`, and `scenes/waiter_minigame.tscn` (`TimeMode.INDOOR`) with 4 numbered tables (`scripts/waiter_table.gd`), `KitchenPassStation` & `TrashBinStation` (`scripts/waiter_station.gd`), `WaiterHud`, and `SummaryHud`.
  - Implemented 4-step waiter loop (`scripts/waiter_minigame.gd`): customer arrivals (*Nasi Goreng*, *Mie Goreng*, *Soto Ayam*, *Es Teh*), `28s` green/yellow/red patience meters, order queue & `2.8s` kitchen cooking, `1`-dish carry limit, non-destructive wrong-table warning, trash bin disposal, walkout penalties, `90s` shift timer, pause-locked summary, and performance mapping to all 5 GOAL 14 outcomes (`75/45/25/10/<10%`) via `GameState.complete_shift()`.
  - Updated `resources/jobs/waiter_job.tres` (`minigame_scene = "res://scenes/waiter_minigame.tscn"`) while keeping `job_shift_stub.tscn/.gd` untouched.
  - Documented in [`features/GOAL-015-WAITER-MINIGAME.md`](features/GOAL-015-WAITER-MINIGAME.md) (`TESTING`).

### Added / Changed (GOAL 14 — Job Application & Shift Trigger Framework — `VERIFIED` / `COMPLETED`)
- **2026-12-11:** Implemented data-driven job application, shift validation, and five-outcome shift evaluator:
  - Added `JobData` resource (`scripts/job_data.gd`) and `resources/jobs/waiter_job.tres` (`08:00–17:00` scheduled shift, `08:00–09:00` punctuality check-in window, `40 RCH`, `20 STM`, `max_warnings = 3`, outfit/reputation compatibility hooks).
  - Extended `GameState` (`scripts/game_state.gd`) with employment records, permanent firing, global 1-shift-per-calendar-day limit, pre-shift validation (`can_start_shift`), duplicate-start/duplicate-completion guards (`start_shift`, `complete_shift`), and five outcomes (`FULL_PAY`, `REDUCED_PAY`, `NO_PAY`, `WARNING`, `FIRED`), plus `GameClock.advance_to_time()` (`scripts/game_clock.gd`) handling daytime and cross-midnight shift completions cleanly.
  - Added `WorkplaceInteractable` (`scripts/workplace_interactable.gd`) and `WaiterWorkplaceSpawn` to the empty teal storefront in `scenes/world.tscn`, centered `scenes/job_application_ui.tscn` / `scripts/job_application_ui.gd` (`JobApplicationHud`), and `TimeMode.INDOOR` test stub `scenes/job_shift_stub.tscn` / `scripts/job_shift_stub.gd`.
  - Documented in [`features/GOAL-014-JOB-APPLICATION-AND-SHIFT-FRAMEWORK.md`](features/GOAL-014-JOB-APPLICATION-AND-SHIFT-FRAMEWORK.md) (`TESTING`).

### Added / Changed (GOAL 13 — Clinic Doctor Healing & Reusable Debt Ledger — `VERIFIED` / `COMPLETED`)
- **2026-12-11:** Implemented neighborhood clinic interior, doctor healing service, `HEALTH_FAINT` emergency clinic recovery, and reusable `GameState` Debt Ledger foundation:
  - Created custom `32×32` clinic interior sheet (`arts/environment/clinic_interior_sheet.png`), doctor sprite (`arts/characters/doctor/doctor_idle.png`), `resources/tilesets/clinic_interior_tileset.tres`, and `scenes/clinic_interior.tscn` (`TimeMode.INDOOR`) with reception, doctor NPC (`[E] Clinic Doctor`), exam bed (`ClinicRecoverySpawn`), waiting seats, medicine shelf, and street exit (`ExitToStreetDoor`), wired to `ClinicEntranceDoor` / `StreetClinicSpawn` in `scenes/world.tscn`.
  - Redirected `RecoveryReason.HEALTH_FAINT` in `scripts/game_state.gd` to `clinic_interior.tscn` (`07:00`, `30` HP, `50` Stamina, `25 RCH` emergency fee) using `GameClock.preview_next_morning_day_index()` in `scripts/scene_transition.gd` to preserve `transition_sleep()` call order while assigning exact wake-up `created_day_index` and `5`-day grace period.
  - Implemented reusable Debt Ledger in `scripts/game_state.gd` (`add_debt`, strict non-clamping `pay_debt` / `pay_debt_by_source`, safe-copy queries `get_debts` / `get_overdue_debts` / `get_debt_record*`, live overdue evaluation, single active merged record per source preserving original due date), plus manual `calculate_clinic_heal_cost()` / `heal_at_clinic()`.
  - Built centered `scenes/clinic_doctor_ui.tscn` / `scripts/clinic_doctor_ui.gd` (`ClinicDoctorHud`) with HP/cost readout, Treat button, medical debt status/due date, UI-clamped `mini(debt, wallet)` Pay Debt button, and mutual modal/pause guards across `InvUI`, `WarungShopUI`, `NPC1` dialogue, and `SceneTransition`.
  - Documented in [`features/GOAL-013-Clinic-Healing-and-Debt-Ledger.md`](features/GOAL-013-Clinic-Healing-and-Debt-Ledger.md) (`TESTING`).

### Added / Changed (GOAL 12 — Currency Wallet & Starter *Warung* Shop — `VERIFIED` / `COMPLETED`)
- **2026-12-11:** Implemented **Receh (`RCH`)** currency wallet, HUD cash display, and starter neighborhood *Warung Kelabu* Buy shop:
  - Added wallet state (`STARTING_MONEY = 150`, `can_afford`, `spend`, `earn`, `set_money`, `reset_wallet` for new game only), non-mutating `can_add_item()`, atomic `purchase_item()`, and modal/shop orchestration to `scripts/game_state.gd`.
  - Added `WalletPanel` (`"150 RCH"`) beneath the top-right clock in `scenes/clock_hud.tscn` / `scripts/clock_hud.gd` synced via `GameState.money_changed`.
  - Added `buy_price` to `inventory/item_data.gd`, priced `apple.tres` (`15 RCH`), and created four `16×16` pixel-art food/drink icons (`arts/items/`) + `ItemData` resources (`air_mineral.tres` `15`, `kopi_hitam.tres` `20`, `mie_instan.tres` `25`, `nasi_bungkus.tres` `35 RCH`).
  - Added `WarungShopInteractable` (`scripts/warung_shop.gd`, `[E] Buy Warung`) to the *Warung Kelontong* storefront in `scenes/world.tscn` opening centered `scenes/warung_shop_ui.tscn` / `scripts/warung_shop_ui.gd` (`WarungShopHud` `CanvasLayer`, `1` item per Buy click, overlap/pause guards with `InvUI`, `NPC1` dialogue, and `SceneTransition`).
  - Documented in [`features/GOAL-012-CURRENCY-AND-WARUNG-SHOP.md`](features/GOAL-012-CURRENCY-AND-WARUNG-SHOP.md) (`TESTING`).

### Added / Changed (GOAL 11 — Food Consumption — `VERIFIED` / `COMPLETED`)
- **2026-12-11:** Added eating from the backpack. `ItemData` gained `hunger_restore`, `stamina_restore`, and `can_consume()`; the apple is configured at +15 Hunger / +5 Stamina. `GameState.consume_food_at_slot()` removes one unit and applies the restore, or blocks with "Already Full!" when nothing would be restored. `InvUI` has an `Eat` button plus `E`/`Enter` hotkey for selected food. Fridge and automatic breakfast are deferred to the Kontrakan goal by owner decision. Documented in [`features/GOAL-011-FOOD-CONSUMPTION.md`](features/GOAL-011-FOOD-CONSUMPTION.md).

### Added / Changed (GOAL 10 — Backpack Inventory & Item Stacking — `VERIFIED` / `COMPLETED`)
- **2026-12-11:** Refactored prototype backpack inventory onto `GameState`, `ItemData`, and centered HUD `CanvasLayer` UI:
  - Created `ItemData` resource (`inventory/item_data.gd`) supporting `id`, `display_name`, `icon`, `category` (`FOOD`, `GIFT`, `CLOTHING`, `KEY`, `MATERIAL`), `stackable`, `max_stack = 10`, and `description`, migrating `inventory/items/apple.tres` and `inventory/items/wood.tres`.
  - Extended `GameState` (`scripts/game_state.gd`) with `12`-slot backpack storage (`max_stack = 10` stack merging, separate `qty = 1` slot isolation for non-stackable items), `add_item()`, `collect_item()`, atomic `remove_item()`, `has_item()`, `get_item_count()`, `clear_inventory()`, and `pickup_feedback` signals.
  - Detached `Inv_UI` from `scenes/player.tscn` (cleaning legacy `inv` references in `player.gd`, `scene_transition.gd`, `world.tscn`, `kos_courtyard.tscn`, `kos_mc_room.tscn`), renamed input action `"i"` to `"inventory"` in `project.godot`, and rebuilt `inventory/inv_ui.tscn/.gd` + `inventory/inv_ui_slot.tscn/.gd` as a centered `4×3` HUD (`InventoryHud` `CanvasLayer`, `layer = 3`) with `I`/`Escape` pause-safe toggle, slot selection name/description display, auto-fitted icons, stack count badges, and bottom-center `PickupToast` notifications.
  - Wired `scripts/apple_collectable.gd` to `GameState.collect_item(&"apple", 1)` with Citampi-style `"Backpack Full!"` warning and world item removal (`queue_free()`); left legacy `inventoy_item.gd`, `inventory.gd`, and `playerinv.tres` untouched on disk.
  - Documented in [`features/GOAL-010-BACKPACK-INVENTORY.md`](features/GOAL-010-BACKPACK-INVENTORY.md) (`TESTING`).

### Added / Changed (GOAL 09 — Health, Stamina & Hunger Survival System — `VERIFIED` / `COMPLETED`)
- **2026-12-11:** Implemented `GameState` survival autoload, independent indoor/outdoor survival timer, stamina-shortage Health conversion, modular sleep/faint recovery profiles, and top-left `SurvivalHud`:
  - Created `scripts/game_state.gd` and registered `GameState` autoload in `project.godot` tracking `health`, `stamina`, and `hunger` (`0–100`, initial `100`), emitting `health_changed`, `stamina_changed`, `hunger_changed`, `stats_changed`, and `health_depleted`.
  - Implemented independent `_survival_accumulator` (`7.0s` / `10` survival min, `PROCESS_MODE_PAUSABLE`) draining Hunger `-1` per `10` min both indoors and outdoors while pausing on dialogue, tree pause, and `"scene_transition"`; drains Health `-2` per `10` min while Hunger is `0`; converts Stamina shortages (`amount - remaining`) `1:1` into Health damage.
  - Added modular `RecoveryProfile`s and configurable `SLEEP_HUNGER_DRAIN_MULTIPLIER = 0.25` across actual sleep duration for `NORMAL_SLEEP` (`06:00`, `100` STM, `+20` HP), `LATE_FAINT` (`23:00` → `07:00`, `50` STM, `-10` HP w/ `30` emergency floor), and `HEALTH_FAINT` (`0` HP → `07:00`, `30` HP, `50` STM, temporarily returning to `kos_mc_room.tscn`).
  - Created persistent top-left pixel-art HUD (`scenes/survival_hud.tscn`, `scripts/survival_hud.gd`) displaying red `HP`, green `STM`, amber `HNG` bars, numeric readouts, and `0!` warning highlights.
  - Integrated `"scene_transition"` pause locking, sleep duration math, and guarded recovery triggers in `scripts/scene_transition.gd` and `scripts/sleep_bed.gd`.
  - Documented in [`features/GOAL-009-HEALTH-STAMINA-HUNGER.md`](features/GOAL-009-HEALTH-STAMINA-HUNGER.md) (`TESTING`).

### Added / Changed (GOAL 08 — Calendar & Normal Sleep Cycle — `VERIFIED` / `COMPLETED`)
- **2026-12-10:** Implemented persistent calendar tracking, HUD date display, manual room bed sleep (`[E] Sleep`), and outdoor `23:00` fainting recovery:
  - Extended `GameClock` (`scripts/game_clock.gd`) with `30` days/month × `12` months/year calendar tracking (`Jan–Des`, `"1 Jan, Thn 1"`), `date_changed` and `faint_triggered` signals, `00:00` rollover (`day_wrapped`), duplicate-safe `advance_to_next_morning()`, and outdoor-only `23:00` faint gating (`night_cycle_unlocked = false`; indoor scenes immune).
  - Updated top-right `ClockHud` (`scenes/clock_hud.tscn`, `scripts/clock_hud.gd`) with `DateLabel` above `TimeLabel` and adjusted panel margins (`76×36` px).
  - Added `SceneTransition.transition_sleep()` (`scripts/scene_transition.gd`) sharing re-entrancy locking, `Inv_UI` close/preservation, `Marker2D` placement, and camera snapping for both in-room manual sleep (`06:00` wake-up) and outdoor `23:00` fainting (`07:00` wake-up at `kos_mc_room.tscn` `McRoomSpawn`).
  - Added `SleepBed` (`scripts/sleep_bed.gd`, `[E] Sleep`) over the *kasur lipat* in `scenes/kos_mc_room.tscn`, available anytime before `23:00`.
  - Documented in [`features/GOAL-008-CALENDAR-AND-SLEEP-CYCLE.md`](features/GOAL-008-CALENDAR-AND-SLEEP-CYCLE.md) (`TESTING`).

### Added / Changed (GOAL 07 — In-Game Clock & Day-Phase System — `VERIFIED` / `COMPLETED`)
- **2026-12-08:** Implemented persistent in-game clock, five Indonesian day phases, reusable indoor/outdoor time control, top-right HUD, and outdoor atmospheric tinting:
  - Added approved `GameClock` autoload (`scripts/game_clock.gd`, registered in `project.godot`) starting at `06:00` and advancing `10` in-game minutes every `7.0` real seconds across five day phases: `Pagi` (`05:00–10:59`), `Siang` (`11:00–14:59`), `Sore` (`15:00–18:59`), `Malam` (`19:00–22:59`), and `Tengah Malam` / Midnight (`23:00–04:59`).
  - Added `time_changed`, `day_phase_changed`, `time_mode_changed`, and `day_wrapped` (strictly triggered at `00:00` wrap; `05:00` triggers `Pagi` phase only without calendar rollover), `PROCESS_MODE_PAUSABLE` dialogue freezing, `"scene_transition"` pause locking in `scripts/scene_transition.gd`, and reusable `GameClock.TimeMode` (`OUTDOOR` / `INDOOR`) evaluated per scene via `apply_scene_time_mode()` (`world.gd` and `kos_courtyard.gd` `OUTDOOR`; `kos_mc_room.gd` `INDOOR`).
  - Created compact top-right pixel HUD (`scenes/clock_hud.tscn`, `scripts/clock_hud.gd`) hosted on `GameClock` (`CanvasLayer` `layer = 2`, `PROCESS_MODE_ALWAYS`).
  - Added `DayPhaseLighting` (`scripts/day_phase_lighting.gd`, `CanvasModulate`) for all five phases to outdoor scenes `scenes/world.tscn` and `scenes/kos_courtyard.tscn` while keeping `scenes/kos_mc_room.tscn` un-tinted indoors.
  - Documented in [`features/GOAL-007-IN-GAME-CLOCK.md`](features/GOAL-007-IN-GAME-CLOCK.md) (`TESTING`).

### Added / Changed (GOAL 06 — Starting Boarding House (*Kos-kosan*) & Door Transitions — `VERIFIED` / `COMPLETED`)
- **2026-12-08 (GOAL 06 Boarding House Redesign — Compound Gate, Narrow Corridor & Compact Room):**
  - Redesigned `arts/environment/kos_architecture_sheet.png`, `kos_courtyard_props_sheet.png`, and `kos_mc_room_sheet.png` and updated `starter_city_tileset.tres`, `kos_courtyard_tileset.tres` (`sources 0..3`), and `kos_mc_room_tileset.tres` with unbroken gate/wing barrier polygons and narrow `12px` wall collisions along `20px` *teras* ledges.
  - Rebuilt the *KOS KELABU* entrance in `scenes/world.tscn` (`x=1..6, y=1..5`) as a street-to-compound boundary gate between two parallel N–S wings opening visually straight into the outdoor corridor (`KosEntranceDoor` at `(128, 180)`, zero front house door, symmetric left/right perimeter closure preventing walk-around bypass).
  - Rebuilt `scenes/kos_courtyard.tscn` + `scripts/kos_courtyard.gd` (`8×20` tiles, `256×640`, camera bounds `Rect2i(-48, 0, 352, 640)`, dark `Backdrop`, Y-sorted `PropsLayer`): tight open-sky corridor with aged cheap cement-asphalt ground, raised *teras keramik* ledges, Rooms `01..06` (interactive Room `03` via `McRoomDoor` at `(74, 368)`), rear-left `2`-stall public WC leveled flush with the north wall + *bak cuci*, rear-right rusty X-braced iron *toren air* tower, organized `6`-rack stacked *jemuran* bay on a concrete drying pad, and street-matched `konblok` sidewalk continuity outside the gate (`ExitToStreetDoor` at `(128, 560)`).
  - Rebuilt `scenes/kos_mc_room.tscn` + `scripts/kos_mc_room.gd` (`5×6` tiles, `160×192`, `3×3` walkable `96×96` floor, centered camera bounds `Rect2i(-85, 3, 330, 186)`): *kasur lipat*, upper-wall-aligned slim wardrobe with clear lower gap, floor portable gas stove + pot/kettle mat, corner backpack + stacked books, calendar/window/outlet, and East exit doorway (`ExitToCourtyardDoor` at `(130, 144)`).
  - Verified gate collision blocking, full `world.tscn` ↔ `kos_courtyard.tscn` ↔ `kos_mc_room.tscn` roundtrip transitions, live screenshots, `godot_code_diagnostics`, and `0` runtime errors in Godot 4.7.
- **2026-12-08 (GOAL 06 Revision — Two-Scene Architecture & Original Art Set):**
  - Created three original `32×32` pixel-art sheets matching the cleaned MC style and Padalarang/Cimahi palette (`compress/mode = 0`, `mipmaps/generate = false`): `arts/environment/kos_architecture_sheet.png` (`384×256`), `arts/environment/kos_courtyard_props_sheet.png` (`256×128`), and `arts/environment/kos_mc_room_sheet.png` (`256×192`).
  - Built `resources/tilesets/kos_courtyard_tileset.tres` and `resources/tilesets/kos_mc_room_tileset.tres` with footprint-matched collisions and `y_sort_origin`, and added `kos_architecture_sheet.png` (`sources/4`) to `resources/tilesets/starter_city_tileset.tres`.
  - Replaced the placeholder exterior frontage in `scenes/world.tscn` with the `4×3` *KOS KELABU* compound gate, perimeter compound walls, and peeking terracotta roofs, wiring `KosEntranceDoor` (`[E] Enter Kos-kosan`) and `StreetKosSpawn` (`(128, 206)`) to `scenes/kos_courtyard.tscn`.
  - Built `scenes/kos_courtyard.tscn` + `scripts/kos_courtyard.gd` (`21×15` tiles, `672×480`): compound gate, *konblok* yard, covered *teras keramik*, exterior doors `01..05` (`03` MC room interactive via `McRoomDoor`), shared bathroom wing + *toren*, scooters, *galon* stand, *jemuran*, bench, shoe rack, resident sandals, plants, lamps, and PLN/notice details.
  - Built `scenes/kos_mc_room.tscn` + `scripts/kos_mc_room.gd` (`9×8` tiles, `288×256`): strictly indoor cutaway room (`ubin keramik`, woven *tikar*, *kasur lipat*, plywood wardrobe, study table, plastic stool, standing fan, bedside lamp, backpack, duffel bag, books, kettle/mug, calendar, shuttered window, clothes hooks) with `ExitToCourtyardDoor` (`[E] Exit Room 03`).
  - Preserved `SceneTransition` autoload (`scripts/scene_transition.gd`, registered in `project.godot`) and `DoorPortal` (`scripts/door_portal.gd`) with `0.16s` fade, re-entrant lock, `Inv_UI` closing, `playerinv.tres` persistence, `Marker2D` spawn/facing resolution, and `PlayerCamera.snap_to_target()`.
  - Verified full 4-leg roundtrip (`world.tscn` ↔ `kos_courtyard.tscn` ↔ `kos_mc_room.tscn`), script validation, single `player` instance, and 0 runtime errors in Godot 4.7; updated `docs/development/features/GOAL-006-STARTING-BOARDING-HOUSE.md` and `docs/project/DEVELOPMENT_ROADMAP.md`.

### Added / Changed (GOAL 05 — Object Interaction System — `VERIFIED` / `COMPLETED`)
- **2026-12-02:** Implemented unified `Interactable` + `InteractionDetector` system:
  - Added `interact` input action (`E` only) in `project.godot`, keeping `ui_accept` dedicated to dialogue progression and UI.
  - Created `scripts/interactable.gd` (`Interactable` on physics layer `32`) and `scripts/interaction_detector.gd` with closest-target selection, `interaction_priority` equal-distance tie-breaking, `4px` anti-jitter hysteresis, and floating world-space `[E]` prompt (`scenes/player.tscn` `InteractionPrompt`).
  - Refactored `NPC1` (`scenes/NPC1.tscn`, `scenes/npc_dialogue.gd`) onto `Interactable` (`[E] Talk`, gated against active dialogue) and `apple_tree` (`scenes/apple_tree.tscn`, `scripts/apple_tree.gd`) onto `Interactable` (`[E] Pick Apple`, gated on `state == "apples"`).
  - Verified all single, overlapping, hysteresis, priority, dialogue, and apple pickup cases in Godot 4.7 with 0 runtime errors; documented in [`features/GOAL-005-OBJECT-INTERACTION-SYSTEM.md`](features/GOAL-005-OBJECT-INTERACTION-SYSTEM.md).

### Added / Changed (GOAL 04 — Starter Town World Blockout — `VERIFIED` / `COMPLETED`)
- **2026-12-02 (MC East/West Direction Fix):** Fixed swapped `east`/`west` frames under `arts/characters/NPC/animations/{Idle,Walk}/` so `east` faces right (`idle r`/`walk r`) and `west` faces left (`idle l`/`walk l`), verified visually in Godot 4.7 with 0 errors.
- **2026-12-02 (MC Cleanup, Prop Style Alignment & Remaining Collisions):** Cleaned all 40 MC animation frames (`arts/characters/NPC/animations/`, `8,732` noisy colors -> `22`-color crisp cel-shaded palette, removed speckles/fuzz, unified `east`/`west` symmetry); redrew `arts/environment/indonesian_props_sheet.png` in 3/4 top-down cel-shaded style matching the MC (motorbikes, blooming flower pot, *angkot*, MPV, *gerobak*, *bensin eceran*, trees, poles, benches); fixed remaining collisions (`[9,4]` *portal gang* right post, tightened building/wall footprints & upgraded `source 3` prop bounds in `starter_city_tileset.tres`, added `TrunkCollision` `StaticBody2D` to `scenes/apple_tree.tscn`, set `collision_mask = 3` on `scenes/NPC1.tscn`); verified 0 script/runtime errors in Godot 4.7.
- **2026-12-02 (Phase C Indonesian Art Integration & World Rebuild):** Rebuilt `resources/tilesets/starter_city_tileset.tres` (`source 1..3`) with the approved Indonesian `32×32` ground, building, and prop sheets (`mipmaps/generate = false`) and exact pixel-matched collisions/`y_sort_origin`; rebuilt `scenes/world.tscn` (`GroundLayer`, `DetailLayer`, `StructureLayer`, `30×18` tiles) featuring *kontrakan petakan*, *portal gang*, *konblok* alley, *warung kelontong*, ochre house, 2-story clinic, *warteg*, *angkot*, *motor matic*, *gerobak*, *got* drainage, northeast `apple_tree` yard, and `NPC1`/`player` placement; verified collisions, Y-sorting, `PlayerCamera` bounds, `apple_tree`, `Inv_UI`, `NPC1`, and 0 runtime errors in Godot 4.7.
- **2026-12-02 (Phase A Collision Refinement):** Refined `physics_layer_0` polygons in `resources/tilesets/starter_city_tileset.tres` to match exact visible object footprints (car chassis/wheels, tree trunks only, left-aligned trash bin, wooden fence ends, metal rail, *gardu* panels, pole shaft without shadow, bench/bush, and ground-level building walls while clearing upper floor/roof barriers). Verified all collision fixes in Godot 4.7 with 0 errors.
- **2026-12-02:** Replaced legacy `TileMap` sandbox in `scenes/world.tscn` with a `30×18` (`960×576` px) Godot 4.7 `TileMapLayer` starter-town blockout:
  - Created `resources/tilesets/starter_city_tileset.tres` (`32×32`, `SIMPLE CITY 32X32.png`) with footprint-accurate `physics_layer_0` collisions and per-tile `y_sort_origin` depth sorting.
  - Created `scripts/world.gd` (`class_name StarterWorld`) applying `PlayerCamera` bounds (`Rect2i(0, 0, 960, 576)`).
  - Built starter neighborhood (`GroundLayer`, `DetailLayer`, `StructureLayer`) featuring *kontrakan* exterior, *warung* / *toko* / *ruko* strip, 3-story commercial/clinic building, utility poles, *gardu*, road/crosswalks, cobblestone lane, perimeter hedges/fences, and northeast green yard for `apple_tree`, plus safe `player` and `NPC1` placement.
  - Added [`features/GOAL-004-STARTER-TOWN-BLOCKOUT.md`](features/GOAL-004-STARTER-TOWN-BLOCKOUT.md).

### Added (GOAL 03 — Camera Follow & Pixel-Snap System — `VERIFIED` / `COMPLETED`)
- **2026-12-02:** Implemented physics-synchronized MC camera follow with integer world-pixel snapping and configurable bounds:
  - Created `scripts/player_camera.gd` (`class_name PlayerCamera`) with exponential smoothing, settle threshold, `.round()` pixel snapping, and `set_bounds(Rect2i)` / `clear_bounds()`.
  - Added `Camera2D` child node (`process_callback = Physics`) to `scenes/player.tscn` while keeping `project.godot` untouched.
  - Added [`features/GOAL-003-CAMERA-FOLLOW-SYSTEM.md`](features/GOAL-003-CAMERA-FOLLOW-SYSTEM.md).

### Changed (GOAL 02 — MC Movement & Boundary Collision System — `VERIFIED` / `COMPLETED`)
- **2026-12-02:** Refactored MC movement, collision, and group detection:
  - Added `"player"` group, `motion_mode = 1` (`MOTION_MODE_FLOATING`), and `collision_mask = 17` (Layer 1 World + Layer 5 NPCs) in `scenes/player.tscn`.
  - Refactored `scripts/player.gd` with `class_name Player`, typed GDScript 2.0, `@export var move_speed: float = 100.0`, jitter-free diagonal facing logic, and removed `func player(): pass`.
  - Updated `scripts/apple_tree.gd` player detection to `body.is_in_group("player")`.
  - Added [`features/GOAL-002-MC-MOVEMENT-SYSTEM.md`](features/GOAL-002-MC-MOVEMENT-SYSTEM.md).

### Changed (GOAL 01 — MC Character Visual & Scene Refinement — `VERIFIED` / `COMPLETED`)
- **2026-12-02:** Refined `scenes/player.tscn` via Godot MCP editor tools:
  - Updated `AnimatedSprite2D.scale` from `Vector2(0.54958695, 0.5157208)` to uniform `Vector2(0.5, 0.5)`.
  - Standardized `idle b` animation speed from `5.0` to `6.0` to match `idle f/l/r` and `walk f/b/l/r`.
  - Verified `CollisionShape2D` alignment at MC's feet and preserved `Inv_UI` and empty `run` animations untouched.
  - Added [`features/GOAL-001-MC-CHARACTER-REFINEMENT.md`](features/GOAL-001-MC-CHARACTER-REFINEMENT.md).

### Documentation
- **2026-12-02:** Initialized structured documentation hierarchy under `docs/` from [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md), [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md), and a read-only inspection of the repository:
  - [`../project/PROJECT_OVERVIEW.md`](../project/PROJECT_OVERVIEW.md)
  - [`../project/GAME_DESIGN_DOCUMENT.md`](../project/GAME_DESIGN_DOCUMENT.md)
  - [`../project/GAME_FEATURES.md`](../project/GAME_FEATURES.md)
  - [`../project/DEVELOPMENT_ROADMAP.md`](../project/DEVELOPMENT_ROADMAP.md)
  - [`../design/ART_DIRECTION.md`](../design/ART_DIRECTION.md)
  - [`../design/WORLD_DESIGN.md`](../design/WORLD_DESIGN.md)
  - [`../design/UI_UX_GUIDELINES.md`](../design/UI_UX_GUIDELINES.md)
  - [`../technical/GAME_ARCHITECTURE.md`](../technical/GAME_ARCHITECTURE.md)
  - [`../technical/CODING_STANDARDS.md`](../technical/CODING_STANDARDS.md)
  - Created `docs/development/features/` directory for future per-feature technical docs.

### Existing Repository Baseline (Observed at Governance Setup — Unversioned Pre-Changelog State)
- Existing prototype files inspected (not newly implemented in this entry):
  - `project.godot` (Godot 4.7, `gl_compatibility`, `godot_mcp` plugin enabled, no autoloads).
  - `scenes/world.tscn` (main scene with `TileMap`, `player`, `NPC1`, `apple_tree`).
  - `scripts/player.gd`, `scripts/NPC1.gd`, `scripts/apple_tree.gd`, `scripts/apple_collectable.gd`.
  - `dialogues/dialogue.tscn`, `dialogues/dialogueNPC.gd`, `scenes/npc_dialogue.gd`, `dialogues/json/npc_chats.json`.
  - `inventory/` (`inventory.gd`, `inventoy_item.gd`, `inv_ui.gd`, `inv_ui.tscn`, `inv_ui_slot.gd`, `inv_ui_slot.tscn`, `playerinv.tres`, `items/apple.tres`, `items/wood.tres`).
  - Duplicate prototype scene/script `scenes/static_body_2d.tscn` & `scenes/static_body_2d.gd`.

