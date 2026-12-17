# Jasa Warga — Milestone E6: Phone UI Progression Polish & Documentation Pass

**Status:** `VERIFIED / COMPLETED` *(Implemented & manually verified by owner `2026-12-17`)*  
**Date:** 2026-12-17  
**System:** Optional Side Activity — *Jasa Warga* (Milestone E6 of Milestone E)  
**Design Reference:** [`../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md)  
**Previous Milestone:** [`MILESTONE-E5-COMMISSION-AND-EXCLUSIVE-EXPANSION.md`](MILESTONE-E5-COMMISSION-AND-EXCLUSIVE-EXPANSION.md) (`VERIFIED / COMPLETED`)

> **Review Convention:** In this specification, **Documented Requirements / Existing System Facts** reflect approved owner direction and verified code from Milestones `A–D` and `E1–E5`, whereas **Proposed Recommendations** require explicit owner confirmation before implementation begins.

---

## 1. Objective and Rationale

### Documented Context & Intent
Across [DEVELOPMENT_ROADMAP.md](../../project/DEVELOPMENT_ROADMAP.md) (`L836`) and [MILESTONE-E5-COMMISSION-AND-EXCLUSIVE-EXPANSION.md](MILESTONE-E5-COMMISSION-AND-EXCLUSIVE-EXPANSION.md) (`L20`), **Milestone E6** is defined at high level as:
> **Phone UI progression polish & documentation pass.**

Through Milestones `E1–E5`, *Jasa Warga* gained sequential phone hardware tiers (`Tier 0`–`Tier 2`), `F9` debug preview ownership isolation, daily `SPECIAL_REQUEST (5)` and `SPECIAL_COMMISSION (6)` quotas, `2`-day and `3`-day deadlines, and Bang Hendra's `3`-slot exclusive catalog. Currently, however, the provisional Phone UI ([`phone_app_ui.gd`](../../../scripts/phone_app_ui.gd) and [`phone_hud.gd`](../../../scripts/phone_hud.gd)) only renders a `[Tier]` header string (`[Ponsel]` / `[Ponsel Pintar]`), uniform request card styling across categories, absolute expiry day numbers (`Batas Hari %d`), and generic discovery toasts.

### E6 Objective
1. **Minimal Usability & Progression Clarity:** Surface accurate phone ownership/tier status, `F9` debug preview distinction, real-phone daily quota availability, request category differentiation, and deadline urgency directly within the existing provisional `3`-tab Phone UI and Phone HUD.
2. **Documentation Reconciliation Pass:** Synchronize [`NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md) and Milestone `E` documentation with the verified `E1–E5` system without altering historical implementation records or inventing unimplemented mechanics.
3. **Preserve Provisional Direction:** Keep styling restrained—use palette contrast, existing NinePatch frames, badges, and concise labels rather than custom icons or full UI redesigns.

---

## 2. Scope and Explicit Exclusions

### Approved E6 Focus Areas (Owner Direction)
1. **Phone Progression Information:** Compact progression/status strip inside `PhoneAppUI` showing equipped phone tier, real-hardware vs. `F9` debug preview status, and relevant daily quota information strictly aligned with actual ownership and tier capabilities—preserving the `3` tabs (`Tersedia`, `Aktif`, `Riwayat`) with no `4th` tab.
2. **Request Card Visual Distinction:** Restrained visual differentiation between standard requests (`0..4`), `SPECIAL_REQUEST (5)` (*Khusus*), and `SPECIAL_COMMISSION (6)` (*Komisi Khusus*) using badge colors, subtle panel borders/tints, and existing styling conventions without custom pixel icons.
3. **Expiry Indicators:** Concise remaining-day deadline indicators derived from exact `expires_day_index` and `GameState.get_current_day_index()` (no approximation).
4. **Phone HUD Feedback:** Minimal clarity polish for `PhoneHud` discovery notifications, unread badges, and `F9` debug preview distinction while preserving existing visibility rules and modal pause isolation.
5. **Documentation Pass:** Reconcile *Jasa Warga* design/feature documentation with `E1–E5` implementations and maintain clean milestone traceability without altering verified historical records.

### Explicitly Out of Scope
- Full Phone UI visual redesign or pixel-art reskinning.
- Custom pixel icon production for tabs, tiers, or categories.
- New gameplay mechanics, request categories, quotas, reward types, or commission rules.
- Changes to phone purchase/switching rules or Konter Ponsel (`PhoneCounterUI`) economy.
- Weather System or Weather-gated request activation.
- GOAL `22` Save/Load serialization hooks.
- Player onboarding sequences, tutorials, or helpful-NPC phone hand-off event (**Milestone F**).

---

## 3. Expected Player-Facing Behavior

| Player State | Header / Hardware Status | Progression & Quota Strip Behavior *(Proposed)* | Card & HUD Behavior *(Proposed)* |
|---|---|---|---|
| **No real phone + `F9` preview OFF** | Hidden | Phone HUD hidden; `P` does nothing (`Ponsel` unavailable until Milestone F / real unlock). | Unread badge & toasts hidden. |
| **No real phone + `F9` preview ON (`OS.is_debug_build()`)** | `[Ponsel Lama • Preview F9]` | Shows debug notice (`Mode Preview F9 — Khusus/Komisi terkunci`); displays **0/0** or explicitly `Terkunci (Preview F9)` rather than implying real Tier 1/2 access; displays normal region cap if registered (`Jalan Kelabu 0/3`, etc.). | Special/Commission quotas never shown as available; HUD shows unobtrusive `Preview` cue (`Ponsel [P]*` or tint) so testers recognize F9 mode immediately. |
| **Real Tier `0` (`starter_used`)** | `[Ponsel Lama]` | Displays active region daily discovery cap (`0/3` or `0/2` when in a registered region) and concise capability status (`Standar • Kualitas Lv.0`). Special Request / Commission marked locked (`Khusus: Tier 1+` or omitted as locked). | Standard cards use baseline neutral card style; requests expiring today/tomorrow show restrained warning accent. |
| **Real Tier `1` (`tier1_secondhand`)** | `[Ponsel Layak]` | Displays region daily cap (`0/4` / `0/3`), `Khusus: 1/1` (or `0/1` after accept/discover), and Commission tier lock (`Komisi: Tier 2`) or concise tier summary. | `SPECIAL_REQUEST (5)` cards show distinct badge color & subtle highlight border; `SPECIAL_REQUEST` toast uses category-aware prefix (`Khusus: ...`). |
| **Real Tier `2` (`tier2_smartphone`)** | `[Ponsel Pintar]` | Displays region daily cap (`0/5` / `0/4`), `Khusus: 1/1` (`0/1`), and `Komisi: 1/1` (`0/1`), reflecting live `GameState` remaining quotas in real time. | `SPECIAL_COMMISSION (6)` cards show top-tier accent badge & subtle border distinct from `SPECIAL_REQUEST (5)` and Standard (`0..4`). |
| **Owned higher tier switched to `Tier 0` (`switch_owned_phone_tier`)** | `[Ponsel Lama]` *(or active equipped tier)* | Reads **currently equipped tier** (`get_equipped_phone_tier()`), matching actual active discovery/special-offer capability rather than highest owned tier. | Matches equipped tier behavior identically (`Tier 0` blocks special quotas while equipped). |

---

## 4. Existing Scripts, Scenes, Resources, and APIs Involved

### Existing UI & Scene Architecture (Observed)
- **[`scenes/phone_app_ui.tscn`](../../../scenes/phone_app_ui.tscn):**
  - `PhoneAppRoot/Panel` (`NinePatchRect`): `264×162 px` centered via `anchor = 0.5`, `offset (-132, -81)` to `(132, 81)`.
  - `HeaderRow` (`y = 5..19`, left/right margin `8`): `TitleLabel` (`"Jasa Warga"`, `font_size = 7`), `TierLabel` (`"[Ponsel]"`, `font_size = 5`), `CloseButton` (`14×12`, `font_size = 6`).
  - `TabRow` (`y = 21..35`, left/right margin `8`): `TersediaBtn`, `AktifBtn`, `RiwayatBtn` (`font_size = 6`, `toggle_mode = true`).
  - `ScrollContainer` (`offset_left = 8`, `offset_top = 38`, `offset_right = -8`, `offset_bottom = -20`): contains `ContentVBox` (`separation = 4`).
  - `StatusBar` (`offset_top = -18`, `offset_bottom = -5`): `StatusLabel` (`font_size = 5`, `clip_text = true`).
- **[`scripts/phone_app_ui.gd`](../../../scripts/phone_app_ui.gd):**
  - Existing `_refresh_header()`, `_refresh_tabs()`, `_create_request_card()`, `_format_state_or_category()`, `_get_state_color()`, `_format_request_meta()`, `_resolve_exclusive_target_name()`, and `_category_name()`.
  - Connects to `service_state_changed`, `service_discounts_changed`, `service_access_vouchers_changed`, `inventory_changed`, `hotbar_changed`, `money_changed` while open.
- **[`scenes/phone_hud.tscn`](../../../scenes/phone_hud.tscn) & [`scripts/phone_hud.gd`](../../../scripts/phone_hud.gd):**
  - `PhonePanel`: `62×20 px` at bottom-left (`6..68`, `-26..-6`), `PhoneButton` (`font_size = 6`, `"Ponsel [P]"`).
  - `BadgeRect` (`12×9 px`) + `BadgeLabel` (`font_size = 5`) showing `discovered + ready_to_claim` count (`<= 99`).
  - `DiscoveryToast` (`120×20 px` top-center, `font_size = 6`, `3.2 s` `ToastTimer`, `"Info Jasa: %s"`).

### Authoritative Backend APIs Available for Reuse
- **`GameState` ([`scripts/game_state.gd`](../../../scripts/game_state.gd)):**
  - `has_service_phone()` vs. `has_real_service_phone()`
  - `is_debug_phone_preview_enabled()`
  - `get_owned_phone_tier_ids()` / `get_registered_phone_tiers()`
  - `get_service_engine()`
  - `get_daily_special_requests_remaining()`
  - `get_daily_special_commissions_remaining()`
  - `get_service_region_daily_count(region_id)`
  - `get_current_day_index()`
- **`ServiceDiscoveryEngine` ([`scripts/service_app/service_discovery_engine.gd`](../../../scripts/service_app/service_discovery_engine.gd)):**
  - `get_equipped_phone_tier() -> PhoneTierData`
  - `get_region(region_id)` / `get_region_daily_count(region_id)` / `get_region_effective_cap(region_id)`
  - `MAX_DAILY_SPECIAL_REQUESTS` (`1`), `MAX_DAILY_SPECIAL_COMMISSIONS` (`1`), `COMMISSION_MIN_PHONE_TIER_LEVEL` (`2`)
  - `is_special_quota_available()`, `is_commission_quota_available()`, `is_debug_phone_preview_active()`
- **`PhoneTierData` ([`scripts/service_app/phone_tier_data.gd`](../../../scripts/service_app/phone_tier_data.gd)):**
  - `tier_id`, `tier_level`, `display_name`, `discovery_chance_modifier`, `bonus_daily_capacity`, `max_quality_tier`, `allows_category(cat)`.
- **Minor Read-Only API Gap Identified:**
  - `_regions` in `ServiceDiscoveryEngine` does not currently expose a public `get_registered_regions()` or `find_region_by_scene_path(scene_path: String) -> ServiceRegionData` helper. Adding a small read-only `get_region_by_scene_path()` (and optionally `get_registered_regions()`) avoids duplicating region/scene matching logic in UI scripts.

---

## 5. Proposed UI Changes *(Recommendations Pending Owner Approval)*

> All visual and copy details below are **technical recommendations** designed around existing Godot styling primitives (`StyleBoxFlat`, `Label`, existing fonts) with zero custom image assets.

### A. Compact Progression & Quota Strip (`PhoneAppUI`)
- **Placement Recommendation:** Add one compact `InfoStrip` (`height = 11 px`) directly below `TabRow` (`y = 36..47`), shifting `ScrollContainer` `offset_top` from `38` to `49`.
- **Proposed Single-Line Format (`font_size = 5`, `clip_text = true`):**
  - **Debug Preview (`is_debug_phone_preview_enabled() and not has_real_service_phone()`):**  
    - Header `TierLabel`: `[%s • F9]` (`WARNING_TEXT_COLOR` or distinct debug tint)  
    - `InfoStrip`: `Preview F9 • Wilayah: <Nama> (<used>/<cap>) • Khusus/Komisi terkunci` *(or `Preview F9 • Khusus & Komisi butuh ponsel asli` when outside a registered region)*
  - **Real Tier `0`:**  
    - `InfoStrip`: `Tier 0 • Wilayah (<Nama>): <used>/<cap> • Khusus/Komisi: Terkunci`
  - **Real Tier `1`:**  
    - `InfoStrip`: `Tier 1 • <Region> <used>/<cap> • Khusus: <rem>/1 • Komisi: Tier 2`
  - **Real Tier `2`:**  
    - `InfoStrip`: `Tier 2 • <Region> <used>/<cap> • Khusus: <rem>/1 • Komisi: <rem>/1`
- **Alternative Considered (Not Recommended):** Showing all regions simultaneously wraps to 2–3 lines and squeezes `ScrollContainer` below `90 px`. Resolving the player's **current scene region** via `ServiceDiscoveryEngine` keeps `InfoStrip` strictly 1 line (`11 px`) while keeping a fallback summary (`Lokal: -`) when inside indoor scenes without their own region (e.g., `kos_mc_room.tscn` or `clinic_interior.tscn`).

### B. Request Card Visual Distinction (`PhoneAppUI._create_request_card()`)
Keep the exact `PanelContainer → VBoxContainer → [top_row, meta_lbl, rw_lbl, btn_row]` structure and margins (`4/4/3/3`), modifying only `StyleBoxFlat` border/background and `badge_lbl` color:
- **Standard Categories (`0..4`):**
  - Existing `ROW_BG_COLOR` (`Color(0.92, 0.88, 0.82, 0.92)`), no border (`border_width = 0`).
  - `Tersedia` category badge uses `SUBTLE_TEXT_COLOR`; `Aktif`/`Riwayat` keeps `_get_state_color(st)`.
- **`SPECIAL_REQUEST (5)` (*Khusus*):**
  - Subtle warm amber tint (`Color(0.95, 0.90, 0.78, 0.96)`) + thin `1 px` border (`Color(0.68, 0.46, 0.14, 0.85)`).
  - Category tag displays `"Khusus"` in amber-gold/warm brown (`Color(0.56, 0.34, 0.06, 1.0)`), clearly visible in both `Tersedia` (`badge_lbl`) and `Aktif`/`Riwayat` (`"Khusus • ..."` or compact prefix on `badge_lbl` while retaining state wording).
- **`SPECIAL_COMMISSION (6)` (*Komisi Khusus*):**
  - Subtle cool slate-blue tint (`Color(0.87, 0.90, 0.96, 0.96)`) + thin `1 px` border (`Color(0.22, 0.42, 0.68, 0.90)`).
  - Category tag displays `"Komisi Khusus"` in royal/info blue (`INFO_TEXT_COLOR`).
- *(Note: `E4`'s `[Pakaian]` / `[Makanan]` voucher cards and `"Komisi Khusus"` assertions in `E2` and `E5-B` remain 100% preserved.)*

### C. Exact Deadline / Expiry Indicators (`PhoneAppUI._format_request_meta()`)
Compute exact remaining calendar days strictly from `expires_day_index` and `current_day = GameState.get_current_day_index()` matching `ServiceDiscoveryEngine.expire_overdue_requests()` (`expired` occurs when `current_day > expires_day_index`):
- `rem_days = expires_day_index - current_day`
- **`expires_day_index <= 0`:** `"Tanpa batas"` (existing fallback).
- **`rem_days <= 0` (last valid calendar day before `00:00` expiration):** `"Berakhir Hari Ini! (Hari %d)"` rendered cleanly in `WARNING_TEXT_COLOR` or highlighted inside card meta/top row.
- **`rem_days == 1`:** `"Sisa 1 hari (Hari %d)"` (warm warning/amber tint for `Aktif` / `Tersedia` attention).
- **`rem_days >= 2`:** `"Sisa %d hari (Hari %d)"` (standard subtle text).
- Applies only to active/open states (`DISCOVERED`, `ACCEPTED`, `READY_TO_CLAIM`); terminal `RIWAYAT` records keep historical/final status without active countdown pressure.

### D. Phone HUD Feedback (`PhoneHud`)
- **Notification Type Clarity:** In `PhoneHud._on_service_request_discovered(record)`:
  - Prefix toast cleanly by category:
    - Standard (`0..4`): `"Jasa Baru: %s"` (existing `TOAST_ACCENT_COLOR`).
    - `SPECIAL_REQUEST (5)`: `"Jasa Khusus: %s"` (warm amber accent color).
    - `SPECIAL_COMMISSION (6)`: `"Komisi Khusus: %s"` (distinct slate/cyan accent color).
  - Keep `_toast_label.clip_text = true` or `text_overrun_behavior = TRUNCATE_ELLIPSIS` so long quest titles never overflow the `120×20 px` `DiscoveryToast`.
- **Debug Preview (`F9`) Indicator on HUD:**
  - When `GameState.is_debug_phone_preview_enabled()` and `not GameState.has_real_service_phone()`, update `_phone_button.text` to `"Ponsel* [P]"` (with subtle `modulate` or color tint) and revert cleanly to `"Ponsel [P]"` on legitimate hardware—never changing visibility rules (`should_be_visible()`).
- **Unread Ready-to-Claim Emphasis:**
  - Keep `get_unread_count() = discovered + ready_to_claim` intact (backward compatible with Milestone `C` tests); optionally tint `BadgeRect` `SUCCESS_TEXT_COLOR` when `ready_to_claim > 0` vs. red alert when only unread `discovered` requests await acceptance.

### E. Documentation Pass (`E1–E6` Reconciliation)
1. Update [`NEIGHBORHOOD_SERVICE_APP_DESIGN.md`](../../design/NEIGHBORHOOD_SERVICE_APP_DESIGN.md):
   - Reconcile finalized `E1–E5` values currently marked `TBD` in Sections 3, 7, 9, 12, and 13 (starter/Tier 1/Tier 2 prices & stats, regional caps `3/5` and `2/4`, `0.50` base chance, `HYBRID` 30m/30m cooldowns, `REQUIRE_SCHEDULED_IN_REGION_TODAY`, Konter Ponsel Bang Hendra, `1/day` Special Request `2`d + `1/day` Special Commission `3`d quotas, Bang Hendra single-use `7`d exclusives) while keeping **Weather System**, **GOAL 22**, and **Milestone F narrative NPC specifics** clearly marked `TBD / DEFERRED`.
2. Ensure [`MILESTONE-E6-PHONE-UI-PROGRESSION-POLISH.md`](MILESTONE-E6-PHONE-UI-PROGRESSION-POLISH.md), [`DEVELOPMENT_ROADMAP.md`](../../project/DEVELOPMENT_ROADMAP.md), and [`CHANGELOG.md`](../CHANGELOG.md) remain consistent (`Milestone E` completes only once `E6` finishes and is owner-verified).

---

## 6. Layout and Viewport Constraints

- **Effective Native Viewport:** `329 × 185 px` (world pixel-art UI scale).
- **`PhoneAppUI` (`scenes/phone_app_ui.tscn`):**
  - `Panel` outer box stays **`264 × 162 px`** (`offset (-132, -81)` to `(132, 81)`), preserving safe padding inside `329 × 185`.
  - Adding `InfoStrip` (`height = 11 px`, `y = 36..47`) reduces `ScrollContainer` height from `104 px` (`38..142`) to **`93 px`** (`49..142`). Verify `2` compact cards remain smoothly scrollable and no labels clip inside `248 px` inner content width (`264 - 16`).
  - Keep `font_size` in existing `5 px` (metadata/strip/badges), `6 px` (tabs/card titles/HUD), and `7 px` (app title) scale.
- **`PhoneHud` (`scenes/phone_hud.tscn`):**
  - Preserve `PhonePanel` `62 × 20 px` (`left = 6..-26..-6`) so it never collides with bottom-center `HotbarHud` or top-right `ClockHud` / `SurvivalHud`.
  - Preserve `DiscoveryToast` `120 × 20 px` (`y = 6..26`) with explicit text truncation/clipping to prevent label bleed outside `NinePatchRect`.

---

## 7. Dependencies on Completed Milestones

- **Milestone A:** `ServiceDiscoveryEngine`, `PhoneTierData`, `ServiceRegionData`, `ServiceRequestData`, `ServiceRequestCategory`.
- **Milestone B:** Lifecycle states, `expires_day_index`, voucher storage, and `Riwayat` rendering contracts.
- **Milestone C:** `PhoneHud` & `PhoneAppUI` scenes, modal pause ownership (`is_only_phone_modal_pausing()`), unread badge, `F9` toggle, and strict rule prohibiting manual completion bypass in Phone UI.
- **Milestone D:** Registered regions (`starter_street`, `kos_courtyard`), `ServiceDiscoveryTrigger` discovery flow, and `Aktif` objective evaluation.
- **Milestone E1 / E2:** Ownership vs. equipped tier separation, `has_real_service_phone()`, `tier1_secondhand`, `tier2_smartphone`, `SPECIAL_COMMISSION (6)`, `get_region_effective_cap()`.
- **Milestone E3:** `PhoneCounterUI` upgrades/switching updating `service_state_changed` for live `PhoneAppUI` refreshes.
- **Milestone E4 / E5:** `SPECIAL_REQUEST (5)` & `SPECIAL_COMMISSION (6)` quotas, localized `_resolve_exclusive_target_name()`, `category`-tagged discount vouchers, and all `3` Bang Hendra exclusive targets (`lencana_kelabu`, `piagam_kelabu`, `jam_saku_kelabu`).

---

## 8. Recommended Implementation Phases and Order

1. **Phase 1 — Minimal Engine Read-Only Helper + `PhoneAppUI` Strip, Card Distinction & Expiry Indicators**
   - Add `find_region_by_scene_path(scene_path: String)` / `get_region_by_scene_path()` helper on `ServiceDiscoveryEngine` (+ thin `GameState` facade if needed) so UI never duplicates region matching.
   - Add `InfoStrip` to `scenes/phone_app_ui.tscn` + `_refresh_progression_strip()` in `scripts/phone_app_ui.gd`.
   - Update `_create_request_card()` styling for Standard vs. `SPECIAL_REQUEST` vs. `SPECIAL_COMMISSION`, and update `_format_request_meta()` with exact `expires_day_index - current_day` deadline labels.
2. **Phase 2 — `PhoneHud` Toast, Debug Cue & Unread Badge Clarity**
   - Update `PhoneHud._on_service_request_discovered()`, `_refresh_badge()`, and `_sync_debug_visuals()` in `scripts/phone_hud.gd` (plus label clipping on `DiscoveryToast/ToastLabel` in `scenes/phone_hud.tscn`).
   - Verify modal pause isolation, `WaiterMinigame` hiding, and Milestone `C` unread badge compatibility (`discovered + ready_to_claim`).
3. **Phase 3 — Documentation Reconciliation, Automated Tests & Visual Verification**
   - Reconcile `NEIGHBORHOOD_SERVICE_APP_DESIGN.md` and create/run `test_jasa_warga_milestone_e6.gd` + full `A–E5` and `GOAL 13–20C` regressions + live screenshot inspection (`329×185`) + `godot_code_diagnostics` + `godot_project_validate`.
   - Leave **E6** status as `TESTING` until explicit manual owner confirmation before closing Milestone `E` and moving to **Milestone F**.

---

## 9. Automated Test Requirements

Create a dedicated `test_jasa_warga_milestone_e6.gd` headless suite verifying:
1. **`PhoneAppUI` Progression & Quota Strip:**
   - `F9` debug preview without real phone displays explicit preview marker and **never** reports unlocked `Khusus`/`Komisi` quotas.
   - Real `Tier 0`, `Tier 1`, and `Tier 2` accurately update `TierLabel` and `InfoStrip` (`Khusus: 1/1 -> 0/1`, `Komisi: 1/1 -> 0/1`, regional `<used>/<cap>`).
   - Switching an owned `Tier 2` phone down to `Tier 0` via `switch_owned_phone_tier(&"starter_used")` immediately reflects `Tier 0` restrictions in `PhoneAppUI`.
2. **Card Visual Distinction & Regression Preservation:**
   - Distinct card `StyleBoxFlat` border/background and `badge_lbl` styling for Standard vs. `SPECIAL_REQUEST (5)` vs. `SPECIAL_COMMISSION (6)`.
   - All existing `E2`/`E4`/`E5-B`/`E5-C` `PhoneAppUI` assertions (`"Komisi Khusus"`, `[Pakaian]`, `[Makanan]`, `"Akses Eksklusif: ..."`) continue to pass verbatim.
3. **Exact Expiry Indicators:**
   - Request with `expires_day_index == current_day` renders today warning (`Hari Ini`); `current_day + 1` renders `1 hari`; `current_day + 3` renders `3 hari`; terminal `RIWAYAT` cards do not show misleading active countdown warnings.
4. **`PhoneHud` Polish & Safety:**
   - `F9` debug cue vs. legitimate hardware button label.
   - Discovery toast text/color differs cleanly across Standard, `SPECIAL_REQUEST`, and `SPECIAL_COMMISSION` triggers and clips safely.
   - `should_be_visible()` and `get_unread_count()` preserve all Milestone `C` invariants.
5. **Layout Bounds Check:** Assert zero control overlap (`InfoStrip` vs. `TabRow` and `ScrollContainer`, `ScrollContainer` vs. `StatusBar`) inside `264×162 px`.
6. **Full Regressions:** Run Milestones `A–E5-C` + `GOAL 13–20C` + `godot_code_diagnostics` + `godot_project_validate` + live viewport screenshots.

---

## 10. Manual Testing Scenarios

1. **No Real Phone + `F9` Debug Preview:** Press `F9`, inspect `PhoneHud` (`Ponsel* [P]` debug indicator), press `P`, and confirm header/strip clearly state `[Preview F9]` with `Khusus/Komisi` locked.
2. **Real Progression Tier `0` → `1` → `2` + Switch Back:**
   - Grant/own `Tier 0` → inspect `PhoneAppUI` strip (`Tier 0`, regional cap `0/3` in `Jalan Kelabu`).
   - Buy `Tier 1` at Konter Bang Hendra → open `PhoneAppUI` → confirm `[Ponsel Layak]`, updated cap `0/4`, and `Khusus: 1/1`. Accept/complete a `SPECIAL_REQUEST` → verify strip updates to `Khusus: 0/1` and toast/card show `Khusus` styling.
   - Buy `Tier 2` → confirm `[Ponsel Pintar]`, `0/5`, `Komisi: 1/1`. Switch back to `Tier 0` at Bang Hendra's counter → confirm `PhoneAppUI` reflects active `Tier 0` capability cleanly.
3. **Expiry Visibility Across Day Rollover:** Keep an accepted request until its final valid calendar day (`current_day == expires_day_index`) → verify clear deadline highlight before `00:00`, then sleep past midnight → verify transition to `Kedaluwarsa` in `Riwayat`.
4. **Mobile Readability & HUD Coexistence:** Verify in `scenes/world.tscn` and `scenes/kos_courtyard.tscn` that `PhoneHud`, `DiscoveryToast`, and `PhoneAppUI` cards scroll cleanly with no clipped buttons, overlapping HUD elements, or `WaiterMinigame` interference.

---

## 11. Acceptance Criteria

1. `PhoneAppUI` stays within `264×162 px` with strictly `3` tabs (`Tersedia`, `Aktif`, `Riwayat`) and zero overlapping or clipped controls at `329×185 px`.
2. Progression/status strip displays real equipped tier, distinguishes `F9` preview from legitimate hardware, and surfaces live regional + `Khusus`/`Komisi` quotas without duplicating backend logic or implying fake capabilities on `F9`.
3. Standard, `SPECIAL_REQUEST`, and `SPECIAL_COMMISSION` cards are visually distinct using restrained `StyleBoxFlat` / text colors (no custom icons).
4. Deadline indicators match exact remaining days (`expires_day_index - current_day`) against `GameState.get_current_day_index()`.
5. `PhoneHud` improves category toast & `F9` debug feedback without altering visibility or modal ownership rules.
6. Documentation pass reconciles `NEIGHBORHOOD_SERVICE_APP_DESIGN.md` and Milestone `E` docs cleanly while preserving all verified historical records and `TBD` items for Weather / GOAL `22` / Milestone `F`.
7. Automated E6 tests, full `A–E5-C` + `GOAL 13–20C` regressions, LSP diagnostics (`0` errors/warnings), project validation, and live visual verification pass cleanly.

---

## 12. Risks and Unresolved Technical Questions

### Risks
- **Vertical Viewport Crowding (`162 px` panel):** Adding `InfoStrip` (`11 px`) trims `ScrollContainer` by `11 px`. Keeping card labels terse (1-line strip, 2-line meta) avoids reducing visible cards below usable scrolling height.
- **Unowned Helper Assumption Risk:** Resolving the "current region" inside `Kos Interior` (`kos_mc_room.tscn`) or `Clinic` (`clinic_interior.tscn`) returns null (`Scene` has no `ServiceRegionData`). The strip must degrade gracefully (e.g., `Lokasi: Dalam Ruangan` + active special quotas) rather than showing misleading `0/0`.
- **Milestone C / E Test Coupling:** Existing automated tests assert exact strings like `"Komisi Khusus"`, `"Akses Eksklusif:"`, `"Voucher Khusus Aktif (N)"`, `"Batas Hari %d"`? *(Verify before changing any existing formatted strings! Note: `E4` / `E5-B` check `"Akses Eksklusif"` and `"Toko Baju Kelabu [Pakaian]"`; ensure deadline wording keeps `"Hari %d"` compatible or verify `test_jasa_warga_milestone_c/d/e4` string checks first.)*

### Unresolved Decisions Requiring Owner Approval Before Implementation
1. **Debug Preview Cue Text:** Approve whether `F9` debug preview should label `[Preview F9]` in `TierLabel` / `InfoStrip` and `Ponsel* [P]` on `PhoneHud` (or prefer another compact marker).
2. **Region Cap Display Inside `InfoStrip`:** When inside a non-region interior (like MC's Kos Room or Clinic), should `InfoStrip` display just Tier + `Khusus`/`Komisi` quotas + `Dalam Ruangan`, or show both outdoor district caps (`Jalan: x/y • Kos: a/b`) concisely?
3. **Deadline String Format Compatibility:** Confirm exact deadline label wording (e.g. `Hari Ini (H%d)` / `Sisa %d hr (H%d)` vs. keeping `Batas Hari %d` on `RIWAYAT` cards).
4. **Scope Boundary Confirmation for `NEIGHBORHOOD_SERVICE_APP_DESIGN.md`:** Confirm updating `E1–E5` `TBD` sections inside `NEIGHBORHOOD_SERVICE_APP_DESIGN.md` as historical/implemented status notes while keeping **Weather**, **GOAL 22**, and **Milestone F** strictly untouched.

