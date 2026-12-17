# Negeri Kelabu — Neighborhood Service App & Quest Discovery System (`Jasa Warga`)

**Document Status:** `IMPLEMENTED THROUGH MILESTONE E6 (VERIFIED / COMPLETED; MILESTONE F NEXT)` *(Reconciled in Milestone E6 `2026-12-17`; Milestone F, Weather System, and GOAL 22 remain deferred)*  
**Working App Title:** `Jasa Warga` *(Implemented in Milestones A–E6)*  
**Target Engine:** Godot 4.7 | **Language:** GDScript 2.0 | **Renderer:** Compatibility  
**Governance:** Follows [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md), [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md), and [`../technical/GAME_ARCHITECTURE.md`](../technical/GAME_ARCHITECTURE.md). Does **not** modify GOAL 13, GOAL 21, Save/Load, or existing gameplay systems.

> [!NOTE]
> Sections `12–13` below preserve the original design baseline (`TBD` items for Weather System, `GOAL 22`, and **Milestone F** narrative hand-off specifics remain deferred). Finalized `E1–E5` gameplay parameters are summarized in the Reconciliation Snapshot below.

---

## Implemented Baseline Reconciliation (Milestones A–E5, 2026-12-17)

| System Area | Finalized / Implemented Behavior |
|---|---|
| **Phone Tiers (`E1–E2`)** | `starter_used` (*Ponsel Lama*, `Tier 0`, `0 RCH`, standard q`0`), `tier1_secondhand` (*Ponsel Layak*, `Tier 1`, `250 RCH`, `+0.12` chance, `+1` cap, q`1`, `SPECIAL_REQUEST`), `tier2_smartphone` (*Ponsel Pintar*, `Tier 2`, `750 RCH`, `+0.25` chance, `+2` cap, q`2`, `SPECIAL_REQUEST` + `SPECIAL_COMMISSION`). Sequential purchase at Konter Ponsel (`RCH` only, no vouchers); `0 RCH` free switching between owned tiers. |
| **Regions & Discovery (`D`, `E2`)** | `starter_street` (`res://scenes/world.tscn`, base `3`, hard cap `5`, `0.50` chance, `30m` trigger cd) and `kos_courtyard` (`res://scenes/kos_courtyard.tscn`, base `2`, hard cap `4`, `0.50` chance, `30m` trigger cd); `HYBRID` cooldown (`30m` regional spacing after discovery success); `REQUIRE_SCHEDULED_IN_REGION_TODAY`. |
| **Quotas, Deadlines & Offers (`E4–E5`)** | `SPECIAL_REQUEST (5)`: shared `1/day` quota (`2`-day deadline, real Tier 1+ only, bypasses regional cap); `SPECIAL_COMMISSION (6)`: independent `1/day` quota (`3`-day deadline, real Tier 2+ only, bypasses regional cap). Same-day decline suppression with next-day recovery; `0`-quota refund on cancel. |
| **Physical Counter & Exclusives (`E3–E5`)** | Static NPCs `Bang Hendra` (`PhoneOperatorHendra`, sole upgrade & Access Voucher vendor) and `Pak Danu` (`SpecialOfferDanu`). Single-use `7`-day Access Vouchers for `Lencana Kelabu` (`120 RCH`), `Piagam Kelabu` (`180 RCH`), and `Jam Saku Kelabu` (`260 RCH`). Category-restricted `7`-day shop discounts (`Warung Kelabu`, `Toko Baju Kelabu`). |
| **UI & Debug Preview (`C`, `E6`)** | `P` shortcut + `62×20 px` `PhoneHud`; `264×162 px` `PhoneAppUI` (`Tersedia`, `Aktif`, `Riwayat`) + `InfoStrip`; `OS.is_debug_build()` `F9` debug preview strictly isolated from real ownership and `SPECIAL_REQUEST`/`SPECIAL_COMMISSION` unlocks. |
| **Still Deferred (`TBD`)** | **Milestone F** (helpful NPC identity/biography & narrative phone hand-off event), **Weather System**, and **GOAL 22 Save/Load serialization** (runtime state remains JSON-primitive compatible). |

---

## 1. System Overview & Design Goals

### 1.1 Concept
The MC arrives in Negeri Kelabu with minimal possessions. Through a future narrative interaction, a helpful NPC *(identity, biography, and family story `TBD`)* gives the MC a used, outdated mobile phone. That phone unlocks **`Jasa Warga`**, a local neighborhood service application where residents post everyday assistance requests—purchasing specific goods, repairing objects, finding missing belongings, delivering items, or helping with personal errands.

### 1.2 Design Goals
1. **Recurring Alternative Income:** Provide a grounded, repeatable side-income and resource loop alongside regular employment (`WaiterJob`, future jobs) and planned side activities (such as fishing in GOAL 29).
2. **Exploration-Driven Discovery:** Requests are **never** pushed automatically while idle; players discover opportunities by exploring town regions and passing discovery trigger points under qualifying environmental and NPC conditions.
3. **Controlled, Anti-Farm Discovery:** Each qualifying trigger visit performs at most one probability check, obeys cooldowns and daily regional caps (maximum ceilings, not guaranteed counts), and blocks edge-jitter rerolling.
4. **Optional Phone Progression:** The initial outdated phone remains genuinely usable from day one; optional phone upgrades expand opportunities and categories without making discovery guaranteed or making the starter phone frustrating.
5. **Data-Driven Extensibility:** Categories, requests, rewards, regions, and phone tiers live in Godot `Resource` data definitions so future content scales cleanly without core-code rewrites.
6. **Clean Boundary Discipline:** Respects existing `GameClock`, `NpcManager`, `GameState`, and `SceneTransition` contracts, remains **independent of `GOAL 22` Save/Load**, and isolates unbuilt dependencies (`Weather`, shop discounts, multi-item reward transactions) behind clear prerequisite interfaces.

---

## 2. Core Gameplay Loop

```mermaid
flowchart LR
    A["Unlock Starter Phone\n(Future Narrative Event)"] --> B["Explore Town Regions\n& Enter Trigger Points"]
    B --> C{"Qualifying Visit?\n(NPC, Time, Weather,\nCooldown, Region Cap)"}
    C -- "Not Qualifying /\nCheck Fails" --> D["No Discovery\n(Locked Until Qualifying Re-Visit)"]
    C -- "Success" --> E["Request Discovered\n(Consumes Region Daily Cap;\nPersists in Jasa Warga App)"]
    E --> F["Open Phone / Jasa Warga\nInspect Details"]
    F --> G["Accept or Reject"]
    G --> H["Fulfill Objective\n(Buy / Repair / Find / Deliver)"]
    H --> I["Claim Rewards Atomically\n(Money / Discount / Items / Food)"]
    I --> J["Use, Store, or Sell Rewards\n& Optional Phone Upgrade"]
```

1. **Phone Unlock:** A future narrative interaction gives the MC an outdated starter phone (`has_phone = true`, `phone_tier_id = &"starter_used"`).
2. **Exploration & Trigger Evaluation:** Crossing a `ServiceDiscoveryTrigger` checks environmental, NPC, cooldown, and regional cap eligibility, performing at most **one** probability check per qualifying visit.
3. **Discovery & Cap Consumption:** A successful discovery records the request in `Jasa Warga` and consumes `1` unit of that region's daily discovery capacity immediately upon discovery (never upon completion).
4. **Selection & Completion:** The player inspects discovered requests inside `Jasa Warga`, accepts or rejects them, completes objectives in the world, and claims rewards safely (usable, storable, or sellable once shop selling exists).

---

## 3. Quest Discovery Rules

All nine rules below are preserved invariants:

1. **One Check Per Qualifying Visit:** Each trigger point gets **only one** probability check per qualifying visit.
2. **No In-Place Rerolling:** Failed checks must **not** reroll while the player stays in the same visit (including micro-stepping on the trigger collider boundary).
3. **Qualifying Re-Visit & Cooldown:** Another check requires leaving and making a qualifying new visit that complies with cooldown rules (`TBD`).
4. **Live & Valid NPC Availability:** A request can only be generated when its requesting NPC is registered, scheduled/present as required, able to interact, and free of conflicting locks (see Section 5.4).
5. **Lifecycle Persistence:** Discovered requests remain available in `Jasa Warga` across scene changes until completed, rejected, cancelled, or expired.
6. **Cap Consumed on Discovery:** Daily regional capacity (`0..max_cap`) is consumed **when discovered**, never on completion, and acts as an upper ceiling—not a guaranteed number of requests.
7. **Same-Day Per-NPC Uniqueness:** An NPC cannot generate identical requests (`request_id`) repeatedly within the same calendar day (`GameClock.get_calendar_day_index()`).
8. **Deterministic, Testable Evaluation:** Probability evaluation uses an injectable RNG interface so automated tests can deterministically run seeded sequences without making normal gameplay predictable.
9. **Contextual Pools:** Eligible pools vary by region, trigger point, time of day, weather (for weather-gated requests when a Weather System exists), NPC availability, and phone tier.

---

## 4. Request Lifecycle

```mermaid
stateDiagram-v2
    [*] --> DISCOVERED: Discovery check succeeds\n(consumes region daily cap)
    DISCOVERED --> ACCEPTED: Player accepts in app
    DISCOVERED --> REJECTED: Player rejects in app
    DISCOVERED --> EXPIRED: Discovery deadline passes
    ACCEPTED --> READY_TO_CLAIM: Objective satisfied
    ACCEPTED --> CANCELLED: Player cancels in app
    ACCEPTED --> EXPIRED: Acceptance deadline passes
    READY_TO_CLAIM --> COMPLETED: All rewards granted atomically\n(wallet + inventory pre-check passed)
    COMPLETED --> [*]
    REJECTED --> [*]
    CANCELLED --> [*]
    EXPIRED --> [*]
```

| State | Purpose | Consumed Cap Refunded? | Blocks Same-Day Duplicate? |
|---|---|---|---|
| `DISCOVERED` | Available in app (`Tersedia`) for review. | N/A (consumed on discovery) | Yes |
| `ACCEPTED` | Active in app (`Aktif`), objective tracked. | No | Yes |
| `READY_TO_CLAIM` | Objective done; rewards waiting (retains state if Backpack + Hotbar are full). | No | Yes |
| `COMPLETED` | Rewards claimed cleanly; archived (`Riwayat`). | No | Yes (same day) |
| `REJECTED` | Declined before accepting. | No | Yes (same day) |
| `CANCELLED` | Abandoned after accepting. | No | Yes (same day) |
| `EXPIRED` | Deadline passed without completion. | No | Yes (same day) |

---

## 5. Scalable Data-Driven Architecture & Prerequisite Contracts

### 5.1 Request Categories (`ServiceRequestCategory`)
- `PURCHASE_GOODS` — Buy and deliver specific items.
- `REPAIR_OBJECT` — Repair neighborhood items or fixtures.
- `FIND_MISSING` — Locate misplaced belongings in a target region.
- `DELIVER_ITEM` — Transport an item/package to a designated NPC or anchor.
- `PERSONAL_ERRAND` — Everyday personal assistance.
- `SPECIAL_REQUEST` — Higher-tier or conditional requests unlocked via optional phone tiers or future milestones.

### 5.2 Data Templates (`Resource` Assets & Scene Trigger)

| Component | Responsibility | Core Exported Schema |
|---|---|---|
| **`ServiceRequestData`** | Authoring template for a request | `request_id`, `title`, `description`, `category`, `requester_npc_id`, `min_phone_tier`, `allowed_regions`, `allowed_trigger_tags`, `time_window`, `weather_requirement` (`ANY` vs. specific condition), `request_scope` (`LOCATION_BOUND` vs. `CROSS_SCENE_NPC_LINKED`), `completion_location_mode` (`DESIGNATED_LOCATION` vs. `ANY_NPC_SCENE`), `objective_spec`, `expiration_days` *(TBD)*, `rewards: Array[ServiceRewardData]` |
| **`ServiceRegionData`** | Regional capacity & pool config | `region_id`, `scene_path`, `base_daily_capacity` *(TBD)*, `base_discovery_chance` *(TBD)*, `trigger_cooldown_minutes` *(TBD)*, `request_pool: Array[ServiceRequestData]` |
| **`ServiceDiscoveryTrigger`** | Scene `Area2D` exploration node | `trigger_id`, `region_id`, `trigger_tags`, `local_chance_multiplier` *(TBD)*, `cooldown_override_minutes` *(TBD)* |
| **`ServiceRewardData`** | Composable reward entry | `reward_type` (`MONEY`, `ITEM`, `FOOD`, `SHOP_DISCOUNT`, `OTHER`), `amount` *(TBD)*, `item_id`, `discount_target_shop_id`, `discount_percent` *(TBD)*, `discount_uses` *(TBD)*, `discount_valid_days` *(TBD)* |
| **`PhoneTierData`** | Optional hardware upgrade | `tier_id`, `tier_level`, `display_name`, `buy_price` *(TBD)*, `chance_modifier` *(TBD)*, `bonus_daily_capacity` *(TBD)*, `unlocked_categories`, `max_quality_tier` *(TBD)* |

### 5.3 Runtime Data Structure (JSON-Compatible Primitives)
**`Jasa Warga` does not require `GOAL 22` to be implemented first.** However, **no `GOAL 22` Save/Load implementation, serializer/deserializer code, or Save/Load infrastructure hooks are authorized inside `Jasa Warga` milestones**. Instead, persistent runtime state uses plain JSON-compatible primitives (`String`, `int`, `float`, `bool`, `Array`, `Dictionary`) so future `GOAL 22` Save/Load can serialize it cleanly without structural rewrites:

```gdscript
# Conceptual runtime schema (documentation only; IDs stored as String/StringName-safe primitives)
{
  "schema_version": 1,
  "has_phone": false,
  "equipped_phone_tier_id": "",
  "owned_phone_tier_ids": [],
  "last_reset_day_index": 1,
  "region_daily_discovered_counts": {},      # { "<region_id>": int }
  "npc_daily_generated_ids": {},             # { "<npc_id>": ["<request_id>", ...] }
  "trigger_visit_states": {},                # { "<trigger_key>": { "cooldown_until_day": int, "cooldown_until_minute": int } }
  "requests": [],                            # Array of plain request Dictionaries (instance_id, request_id, state, npc_id, region_id, day indices, progress dict)
  "active_shop_discounts": [],               # Array of voucher Dictionaries (voucher_id, shop_id, percent, remaining_uses, expires_day_index, source_request_id)
}
```

### 5.4 Centralized NPC Availability Validation Rules
Being registered in `NpcManager` is **not sufficient** to qualify as an available request giver. All availability evaluation runs through one centralized validator and distinguishes explicitly between **Location-Bound** and **Cross-Scene / NPC-Linked** requests via `ServiceRequestData`:

#### Request Location Modes (`RequestScope` — exact per-request assignment `TBD`)
1. **Location-Bound Requests** *(e.g., repairing a neighborhood fixture, finding a misplaced object in a specific district, or assisting at a fixed place)*:
   - The requester must satisfy exact region and scene requirements (`state["current_scene_path"] == region.scene_path`).
   - When the discovery condition requires physical presence, the requester must be actively present in that scene (`not current_scene_path.is_empty()` and `schedule_state != UNAVAILABLE_FALLBACK`, rejecting off-scene states such as `Syera`'s `09:00–14:59` café shift and optionally rejecting `MOVING_TO_EXIT`).
   - An off-scene NPC **cannot** generate a location-bound request in an unrelated scene.
   - Completion must respect the request's physical location/anchor requirements.
2. **Cross-Scene / NPC-Linked Requests** *(e.g., purchasing a specific item for an NPC or delivering an item to an NPC)*:
   - Identified persistently by `requester_npc_id` so accepted progress carries across the NPC's normal scene transitions (e.g., `world.tscn` ↔ `kos_courtyard.tscn`).
   - Discovery eligibility must still be grounded in a valid registered `NpcProfile`, an active schedule entry (`active_entry != null`), actual NPC context, and a plausible authored connection to the discovery region (`region_id in allowed_regions`).
   - An off-scene NPC (`current_scene_path == ""`) **must never spontaneously generate requests in an unrelated region**; having a future scheduled slot later in the day does **not** automatically qualify every request (`TBD` whether cross-scene discovery requires current/recent regional presence vs. strictly region-linked triggers).
   - Each request template must explicitly define its completion mode: `ANY_NPC_SCENE` (deliver wherever that NPC currently resides) vs. `DESIGNATED_LOCATION` (turn in / resolve only at a specified scene/anchor).

#### Five Mandatory Validation Gates (Centralized Validator)
Every candidate request referencing `requester_npc_id` is checked against all five layers:
1. **Registration & Valid Identity:** Non-empty `requester_npc_id` registered in `NpcManager` with a valid `NpcProfile`.
2. **Schedule & Availability State:** Valid `active_entry` and free of future story/illness/employment unavailability flags; off-scene states (`current_scene_path == ""`) immediately disqualify location-bound requests and any cross-scene request lacking explicit grounded region eligibility.
3. **Region / Scene Presence:** Verified against `RequestScope` (`state["current_scene_path"] == region.scene_path` and `schedule_state != UNAVAILABLE_FALLBACK` when local presence is required).
4. **Interaction Readiness:** Live `LivingNPC` actor present/reachable (`living_npcs` group / `NpcSceneHost`) with active interaction capability (no suppressed/disabled `DialogueInteractable`), plus valid completion target.
5. **Lock & Busy Guards:** No conflicting global or actor locks (`get_tree().paused`, `GameState.is_modal_open()`, `SceneTransition.is_transitioning()`, `GameState.is_waiter_minigame_active()`, active `LivingNPC._dialogue.d_active`, or future cutscene/NPC-busy locks).

> **Missing Prerequisite Hooks Identified in Existing NPC Code ([`npc_manager.gd`](../../scripts/npc_manager.gd), [`living_npc.gd`](../../scripts/living_npc.gd)):**
> - `NpcManager` currently tracks schedule dictionaries (`_states`), **not** live `LivingNPC` node references or per-NPC busy/dialogue locks (`LivingNPC._dialogue.d_active` is local to each spawned actor, and no `is_npc_available_for_service()` or `get_live_npc()` helper exists yet).
> - **Milestone A / D prerequisite:** Verify and add clean centralized query helpers in `NpcManager` (bridging `_states` and spawned `living_npcs` busy flags) without inventing unverified APIs or altering existing GOAL 18 schedules.

### 5.5 Weather System Adapter (Pending Future Weather System)
Currently, **no Weather System exists** anywhere in Negeri Kelabu (`scripts/` or `project.godot`). To avoid fake weather state while keeping templates future-ready:

- Define a lightweight `WeatherAdapter` query contract:
  - `is_weather_system_available() -> bool` *(returns `false` while no Weather System exists)*.
  - `get_weather_state() -> Dictionary` *(returns `{"available": false, "condition": null}` when unimplemented, or `{ "available": true, "condition": WeatherCondition }` once built)*.
- **Critical Rule:** Never treat a hardcoded `"CLEAR"` fallback as real weather data!
  - Requests with **`weather_requirement = WeatherRequirement.ANY`** (no weather condition) work normally today.
  - Requests specifying **any concrete weather condition** (`CLEAR`, `RAINY`, etc.) remain **disabled / ineligible (`false`)** until a real Weather System exists (`is_weather_system_available() == true`).
- Implementing a full Weather System is explicitly out of scope for `Jasa Warga` and documented strictly as a future dependency.

---

## 6. Codebase Audit: Dependencies & Prerequisite Gaps

Verified against current repository files (`scripts/game_clock.gd`, `scripts/game_state.gd`, `scripts/npc_manager.gd`, `scripts/living_npc.gd`, `scripts/warung_shop_ui.gd`, `scripts/scene_transition.gd`, `inventory/item_data.gd`, `docs/design/UI_UX_GUIDELINES.md`, `project.godot`):

| System | Existing Verified Foundation | Required Future Hook / Gap |
|---|---|---|
| **Clock & Calendar** | `GameClock.get_calendar_day_index()`, `date_changed`, `day_phase_changed`, `get_day_phase()`, `get_hour()`, `get_minute()`, `is_indoor()` | Complete. `00:00` reset keys cleanly off `get_calendar_day_index()`. |
| **Living NPCs** | `NpcManager.get_npc_state()`, `ScheduleState` (`AT_DESTINATION`, `MOVING_LOCAL`, `MOVING_TO_EXIT`, `UNAVAILABLE_FALLBACK`), `LivingNPC` | Missing centralized NPC availability/busy query (`is_npc_available_for_service()`, live `LivingNPC` actor busy/dialogue lookup). |
| **Weather** | None in codebase | Future dependency. Concrete weather-gated requests stay disabled until real Weather exists. |
| **Inventory & Wallet** | `earn()`, `spend()`, `can_add_item()` *(single item only)*, `add_item()` (Hotbar-first + Backpack), `remove_item()`, `get_item_count()`, `ItemData.is_story_or_quest_protected` | Missing **multi-item bundle capacity simulator**, **rollback/transaction primitives** (current `earn()`/`add_item()` mutate immediately without rollback), and `sell_price` / `sell_item()` support. |
| **Shops & Discounts** | `WarungShopInteractable` + `WarungShopUI` (`purchase_item(item, 1)`) | Missing price-modifier / discount voucher lookup (`get_effective_item_price()`). |
| **Scene Transitions & Modals** | `SceneTransition.is_transitioning()`, `GameState.is_modal_open()`, `close_all_modals()`, `is_waiter_minigame_active()` | Phone UI needs registration alongside existing modals (`Inv_UI`, `Shop`, `Clinic`, `Job`, `Wardrobe`). |
| **Save / Load (GOAL 22)** | Not implemented yet | **Not a prerequisite.** `Jasa Warga` can be developed before or after GOAL 22; runtime uses JSON-safe primitives (§5.3) for later GOAL 22 serialization without adding Save/Load hooks here. |

---

## 7. Phone Progression & Reward Structure

### 7.1 Phone Progression
- **Initial Phone (`starter_used`):** Received from the helpful NPC *(narrative details `TBD`)*; fully functional for discovering and completing core requests without frustration.
- **Optional Upgrades (`PhoneTierData`):** Purchasable optionally in future hardware/phone progression. Upgrades may increase discovery chance modifier, unlock eligible regional cap bonuses, and open advanced request categories—subject to strict hard caps so probability **never reaches `1.0`** (`HARD_PROBABILITY_CAP < 1.0`, exact values `TBD`) and upgrading never becomes mandatory.

### 7.2 Reward Structure & Atomic Transaction Contract
- Composable `ServiceRewardData` supports **Money** (`RCH`), **Items** (`ItemData`), **Food** (`ItemData`), **Shopping Discounts**, and extensible **Other** rewards.
- Items and food granted belong cleanly to the player (usable via Hotbar/Backpack, giftable per GOAL 20C rules, storable, and sellable once a future shop-sell mechanic exists).
- **Verified Gap in Existing `GameState` ([`scripts/game_state.gd`](../../scripts/game_state.gd)):** Existing `can_add_item(item, qty)` checks only **one** item type at a time, and `add_item()` / `earn()` mutate state and emit signals immediately with **no rollback or transaction primitives**. Therefore, **Milestone B prerequisites** must provide a multi-item bundle capacity simulator and transactional rollback helper rather than calling raw `earn()`/`add_item()` sequentially without protection.

#### Mandatory 9-Point Reward Transaction Contract
1. **Pre-Validate Every Component:** Validate money amount validity, all item/food rewards, all discount vouchers, and request eligibility (`state == READY_TO_CLAIM`) before any mutation.
2. **Wallet Safety Check:** Verify the wallet can safely receive the money reward (e.g., non-negative amount, valid cap/bounds without overflow).
3. **Combined Multi-Item Bundle Fit Check:** Simulate inserting **every** item and food reward sequentially—accounting for stack merging (`max_stack`), non-stackable `1`-slot items, and combined **Hotbar + Backpack** capacity—confirming the entire bundle fits simultaneously.
4. **Voucher Validation:** Verify target `shop_id`, valid discount rate/uses/expiry, and voucher ledger capacity before mutation.
5. **Execute Transaction Only After Passing Steps 1–4:** Never start granting rewards if any pre-check fails.
6. **Zero Partial Side Effects on Execution Failure:** If any reward component fails unexpectedly mid-execution (e.g., invalid runtime item resolution or unexpected remainder `> 0` from `add_item()`), the transaction **must not** leave partial money, partial items, or stray vouchers behind.
7. **Snapshot & Rollback Strategy:** Capture a pre-claim snapshot (pre-claim wallet `_money`, shallow/slot copies of `_hotbar_slots` and `_inventory_slots`, pre-claim `active_shop_discounts`), defer or guard signal emissions cleanly, and restore the exact pre-claim snapshot if any component fails during execution.
8. **Commit `COMPLETED` Last:** Transition the request from `READY_TO_CLAIM` to `COMPLETED` **only after** every reward component has been granted and verified cleanly.
9. **Failure Preservation:** On any validation or execution failure, keep the request in `READY_TO_CLAIM`, leave wallet, inventory, and voucher state completely unchanged, and show clear feedback (e.g., `"Backpack Full!"`).

---

## 8. Technical Clarifications & Design Trade-Offs

This section resolves technical risks explicitly while preserving undecided policy choices as **`TBD`** with trade-offs:

1. **Edge-Jitter-Free Trigger Visit Identification:**
   - Walking along a `TileMapLayer` seam can fire rapid `body_entered` / `body_exited` events across consecutive physics frames.
   - **Design:** Track visit membership in a **Scene-Session Visit Set + Exit Hysteresis** rather than raw `body_entered`:
     - Entering a trigger records `"in_trigger"` and evaluates **once** if not already checked in the current qualifying visit.
     - Rapid micro-exits/re-entries do **not** clear the lock; resetting requires either leaving the trigger by a spatial hysteresis/minimum time gap **plus** satisfying cooldown (or explicitly leaving and re-entering the scene—exact visit reset condition `TBD`, see #2).
2. **Cooldown Scope — Global vs. Regional vs. Trigger-Specific (`TBD`):**
   - *Option 1 — Trigger-Specific Cooldown:* Each `trigger_id` tracks its own timer (`e.g., 30–60 in-game mins`). Exploring distinct parts of one town street can check distinct triggers independently while regional daily cap prevents over-generation. **Pro:** Rewards covering more ground. **Con:** Walking directly from Trigger A to nearby Trigger B in the same street might feel bursty without regional spacing.
   - *Option 2 — Regional Cooldown:* Any check (or successful discovery) in `region_id` puts all triggers in that region on cooldown. **Pro:** Prevents multi-trigger bursts on one street. **Con:** Failing Trigger A could needlessly block Trigger B across the district.
   - *Option 3 — Hybrid (Recommended Proposal, `TBD`):* Per-trigger cooldown after **failed** checks (`e.g., cooldown on that spot`) + short **regional spacing cooldown** after a **successful** discovery, governed overall by the shared `region_daily_discovered_counts`.
3. **Shared Regional Daily Capacity Across Multiple Triggers:**
   - Capacity (`region_daily_discovered_counts[region_id]`) is always keyed by **`region_id`**, never by `trigger_id`. If a region has `N` triggers and capacity `2`, every successful discovery increments the single shared counter for `region_id`. Once `count >= effective_region_cap`, all triggers in that region stop rolling for the rest of the calendar day.
4. **NPC Becomes Unavailable After Discovery (`DISCOVERED` or `ACCEPTED`):**
   - *Before Acceptance (`DISCOVERED`):* Keep it visible until expiration—or choose between (a) allowing acceptance once the NPC returns vs. (b) auto-hiding while off-map (`TBD`). Wait-friendly status cues (*"Sedang tidak di lokasi"*) avoid frustrating players whose NPC simply walked into their normal workday shift (`09:00–15:00`).
   - *Temporary Shift Absence vs. Permanent Story Lock:* Normal daily off-scene shifts must **not** auto-fail an already discovered/accepted request; only missing a hard deadline (`EXPIRED`) or an explicit future permanent story lock cancels it.
5. **Accepted Request Validity Across NPC Scene Transitions (`Location-Bound` vs. `Cross-Scene`, `TBD`):**
   - **Location-Bound Requests:** Bound to their designated scene/fixture/anchor; completion must respect those explicit location rules (`DESIGNATED_LOCATION`) rather than resolving in an unrelated scene.
   - **Cross-Scene / NPC-Linked Requests:** Track completion against persistent `requester_npc_id` when configured as `ANY_NPC_SCENE` (e.g., if Raka moves from `world.tscn` to `kos_courtyard.tscn`, delivery remains valid before expiration) or enforce `DESIGNATED_LOCATION` if that specific errand requires a specific spot. Per-category completion defaults remain **`TBD`**.
6. **Expired Requests & Daily Discovery Capacity:**
   - **Rule preserved:** Daily capacity is consumed **when discovered**, never refunded on `EXPIRED`, `REJECTED`, or `CANCELLED`. Allowing expiry or rejection to refund regional capacity would reintroduce reroll farming (discover → reject unwanted → immediately reroll the same day).
7. **Atomic Reward Claiming When Inventory Is Full (and Multi-Component Failure):**
   - Because `GameState` currently lacks multi-item bundle checks and rollback primitives (§7.2), Milestone B will pair a non-mutating **multi-item bundle capacity simulator** (`can_add_item_bundle()`) with a **pre-claim snapshot rollback transaction** (`wallet + Hotbar + Backpack + vouchers`). On full inventory or any unexpected mid-claim failure, zero partial rewards remain, state stays `READY_TO_CLAIM`, and UI prompts `"Backpack Full!"`.
8. **Representing Discount Rewards Before the Shop Discount System Exists:**
   - Store earned vouchers as structured dictionaries inside `active_shop_discounts` (`voucher_id`, `shop_id`, `discount_percent`, `remaining_uses`, `expires_day_index`, `applied_by_engine: bool = false`).
   - Until **Milestone B / shop integration** wires `GameState.get_effective_item_price()` and `WarungShopUI` pricing hooks, either (a) hold `SHOP_DISCOUNT` templates inactive until the shop hook lands, or (b) issue the voucher into `active_shop_discounts` cleanly (`TBD` per Milestone B prerequisite gating). Never bypass or hack `WarungShopUI` out-of-band.
9. **Testing Deterministic RNG Without Making Real Gameplay Predictable:**
   - Discovery evaluation accepts an injected callable / `ServiceRngProvider` object (`roll_float() -> float`):
     - **Live Gameplay:** Uses an unseeded/time-entropy `RandomNumberGenerator.randomize()` instance so real runs stay organic and non-predictable across playthroughs.
     - **Automated Tests:** Injects a deterministic `RandomNumberGenerator` with an explicit fixed `seed` (or scripted return array `[0.12, 0.89, ...]`), testing boundary cases (`roll <= chance`, `roll > chance`, cap exhaustion, cooldowns) with 100% repeatability.

---

## 9. Edge Cases

| Edge Case | Required Safe Behavior |
|---|---|
| **Entering trigger while Dialogue, Modal, `WaiterMinigame`, or `SceneTransition` is active** | Suppress discovery check entirely; never show toasts mid-cutscene or pause-locked state. |
| **Sleep / Faint crosses `00:00` midnight** | Lazy `get_calendar_day_index()` guard + `GameClock.date_changed` clears daily region caps and expires overdue requests cleanly once per day. |
| **Full inventory at reward claim** | Keep `READY_TO_CLAIM`; emit `"Backpack Full!"`; zero partial money/discount/item mutations. |
| **Carrying pre-owned items matching a `PURCHASE_GOODS` request** | Objective evaluator checks `GameState.get_item_count()` safely *(or enforces purchase-after-accept flag if desired, `TBD`)*. |
| **Trigger boundary edge micro-stepping** | Scene-session visit flag + spatial hysteresis prevents re-evaluating until a qualifying exit + cooldown complete. |

---

## 10. Proposed UI Flow

Fits Negeri Kelabu's `329.1 × 185.1 px` viewport (`default_texture_filter = 0`) and existing `GameState` modal architecture:

1. **Phone Access:** Hidden while `has_phone == false`. Shows a compact HUD badge when unread requests exist; shortcut key (`TBD`) or HUD icon opens the Phone modal cleanly while blocked during transitions, dialogues, `WaiterMinigame`, and other modals.
2. **Phone Shell → `Jasa Warga` Modal (`CanvasLayer`, `layer = 3`, `PROCESS_MODE_ALWAYS`, `~260 × 168 px`):**
   - Top header with close (`X` / `Escape`) and equipped Phone Tier indicator.
   - **Tab 1 — `Tersedia` (Discovered):** Requests awaiting Accept (`Terima`) or Reject (`Tolak`), showing requester portrait/name, category, expiry time, and reward preview.
   - **Tab 2 — `Aktif` (Accepted / Ready):** Live progress, NPC availability/location hint, `Klaim` button when `READY_TO_CLAIM`, or `Batal` confirmation.
   - **Tab 3 — `Riwayat / Diskon` (History & Vouchers):** Recently completed requests and active Shopping Discount vouchers.

---

## 11. Testing Requirements

1. **Deterministic Headless Automated Suite (`--headless`):**
   - Seeded/scripted RNG provider verifying single-check-per-visit, edge-jitter resistance, cooldown blocks, and qualifying re-visits.
   - Shared regional cap accounting across multiple triggers and zero cap refunds on `REJECTED` / `CANCELLED` / `EXPIRED`.
   - Same-day per-NPC uniqueness and `00:00` day rollover resets across normal play, sleep, and multi-day jumps.
   - 5-step NPC availability checks (location-bound vs. cross-scene, off-scene `Syera`, `UNAVAILABLE_FALLBACK`, modal/dialogue locks) and Weather adapter gating (`WeatherRequirement != ANY` disabled when no Weather System exists).
   - Full lifecycle state machine + atomic multi-reward bundle pre-check & rollback tests (full Hotbar + Backpack, wallet, vouchers) + JSON-primitive schema structure verification (confirming GOAL 22 compatibility without implementing Save/Load or GOAL 22 hooks).
2. **Live Graphical Verification & Regressions (`Godot 4.7`):**
   - Verify triggers inside live districts, modal non-overlap (`Inv_UI`, `HotbarHud`, `WarungShopUI`, `dialogueNPC`), end-to-end completion/reward claim, `0` errors/warnings, and full `GOAL 13–21` regression passes.

---

## 12. Deferred Decisions & Unresolved Questions (`TBD`)

All items below remain explicitly **`TBD`** until owner confirmation:

1. **Helpful NPC Narrative:** Name, role, biography, family story, and exact event for giving the starter used phone (`TBD`).
2. **Final App Naming & UI Shortcut:** Confirm `Jasa Warga` title and preferred keybind / HUD trigger (`TBD`).
3. **Cooldown & Visit Scope:** Trigger-specific vs. regional vs. hybrid cooldown rules, exact cooldown duration (in-game minutes), and scene-reentry vs. spatial-exit requirements (`TBD`).
4. **Discovery Balance Data:** `base_daily_capacity`, `base_discovery_chance`, `trigger_cooldown_minutes`, and `HARD_PROBABILITY_CAP < 1.0` per region (`TBD`).
5. **Phone Progression Table:** Exact phone tier count, names, shop source, `buy_price`, `chance_modifier`, `bonus_daily_capacity`, and category unlocks (`TBD`).
6. **Reward & Discount Economics:** Money payouts, item/food tables, shopping discount percentages/uses/expiry, and prerequisite timing of shop `Sell` functionality (`TBD`).
7. **Expiration, Post-Discovery & Off-Scene Rules:** Exact expiration timelines (`hours`/`days`), max active requests per NPC/player, location-bound vs. cross-scene NPC completion defaults per category, and exact cross-scene discovery policy while an NPC is off-scene vs. grounded in the region (`TBD`).
8. **Weather System Schedule:** Timeline for building the separate Weather System so weather-dependent requests can activate (`TBD`).

---

## 13. Recommended Implementation Milestones *(Proposal — Preserving `TBD` Decisions)*

**Boundary Note:** `Jasa Warga` development is **independent of `GOAL 22` implementation** and **may proceed without waiting for `GOAL 22`** (and remains strictly isolated from `GOAL 13` and `GOAL 21`). While its runtime state stays compatible with future JSON serialization (§5.3), actual Save/Load serialization and deserialization remain deferred to `GOAL 22`, and **no `GOAL 22` hooks or Save/Load modifications are authorized inside `Jasa Warga` milestones**.

### Milestone A — Core Data & Discovery Engine
- Resource/data definitions (`ServiceRequestData`, `ServiceRegionData`, `ServiceRewardData`, `PhoneTierData`, `ServiceDiscoveryTrigger`).
- Centralized discovery evaluation with regional daily capacity and trigger visit/cooldown tracking.
- Probability evaluation via injectable RNG provider.
- Daily `00:00` reset integration (`GameClock.get_calendar_day_index()`).
- Centralized NPC availability validation (distinguishing location-bound vs. cross-scene requests, plus prerequisite `NpcManager` availability/busy helper) and Weather adapter (`WeatherRequirement != ANY` disabled until Weather exists).
- Automated backend headless tests covering determinism, caps, cooldowns, uniqueness, and availability.

### Milestone B — Request Lifecycle & Reward Backend
- Lifecycle transitions (`DISCOVERED`, `ACCEPTED`, `READY_TO_CLAIM`, `COMPLETED`, `REJECTED`, `CANCELLED`, `EXPIRED`).
- Request and objective validation.
- Transactional atomic reward claiming (pre-validating wallet, multi-item bundle fit across Hotbar + Backpack, and vouchers; snapshot rollback on any partial failure; `READY_TO_CLAIM` preserved until full success).
- Inventory-full handling and wallet integration.
- Discount voucher storage and prerequisite shop-discount / item-selling hooks.

### Milestone C — Phone Shell & `Jasa Warga` UI
- Compact Phone modal shell and application navigation within `329.1 × 185.1 px`.
- Available (`Tersedia`), Active (`Aktif`), and History/Voucher (`Riwayat`) views + non-blocking discovery toast.
- Integration with `GameState` modal ownership (`is_modal_open`, `close_all_modals`, `WaiterMinigame` blocking).

### Milestone D — NPC, Region & Starter Request Integration
- Actual `ServiceDiscoveryTrigger` placement across `world.tscn` / `kos_courtyard.tscn` (and future districts).
- NPC-specific request pools for `Bu Sari`, `Raka`, and `Syera` respecting schedules & off-scene periods.
- Starter requests (`Purchase`, `Repair`, `Find`, `Deliver`, `Errand`), environmental/schedule filtering, and scene-transition persistence verification.

### Milestone E — Phone Progression & Expansion
- Purchasable optional `PhoneTierData` hardware tiers (`buy_price` / bonuses `TBD`).
- Bounded discovery probability & eligible region capacity modifiers (`HARD_PROBABILITY_CAP < 1.0`).
- Advanced `SPECIAL_REQUEST` categories, Weather-activated pools (once Weather exists), and additional districts (`GOAL 23`).

### Milestone F — Narrative Hand-off & Polish
- Helpful NPC character design, biography, and initial used-phone hand-off narrative event.
- Onboarding / player tutorial cues and final UI & gameplay polish.
