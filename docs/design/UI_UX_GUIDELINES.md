# Negeri Kelabu — UI & UX Guidelines

**Document Status:** Early Principles (`PLANNED` / `UNDECIDED` layouts)  
**Primary Sources:** [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md) | [`../../project.godot`](../../project.godot)

> [!NOTE]
> Final screen layouts, HUD placements, and visual themes are **not yet decided**. This document records UX requirements implied by confirmed mechanics and inspects current prototype UI constraints without inventing final layouts.

---

## 1. Core UX Principles (`CONFIRMED` from design philosophy)

1. **Honest Hardcore Communication:** UI, onboarding, and prompts should reinforce the hardcore Indonesian life-sim tone clearly from the start—no misleading "cozy" framing.
2. **Consequence Clarity:** Players must clearly understand *why* penalties happen (e.g., missed debt payment consequences, 0-Hunger HP drain, overexertion at 0 Stamina, failed hospital sleep service) so difficulty feels fair, not arbitrary.
3. **Minimal Friction for Daily Loops:** Frequent actions (moving, interacting, checking time/needs, inventory use, gifting) should be quick and legible without tedious submenu digging.
4. **Pixel-Art Consistency:** UI elements must match the pixel-art aesthetic (`default_texture_filter=0`, crisp `NinePatchRect` borders, readable bitmap/pixel-compatible font sizing at the project's `3.5` canvas stretch scale).

---

## 2. Information Architecture Required by Mechanics

While exact screen layouts are `UNDECIDED`, the game's mechanics require surfacing the following information:

| Domain | Information Required by Player | Design Status |
| --- | --- | --- |
| **Time & Calendar** | Current time of day, day/month/year, day phase, active cycle indicator (Normal vs. Night) | `CONFIRMED` need / `UNDECIDED` layout |
| **Survival Needs** | Health, Stamina, and Hunger bars/values (with clear warning states at 0 Hunger / 0 Stamina) | `CONFIRMED` need / `UNDECIDED` layout |
| **Economy & Debt** | Current cash, upcoming monthly debt installment amount & due date, grace-status warning | `CONFIRMED` need / `UNDECIDED` layout |
| **Inventory & Outfits** | Grid/list of items, item categories (food, gift, clothing, key item), equip/eat/gift actions | `CONFIRMED` need / `UNDECIDED` layout |
| **Dialogue** | Speaker name, readable text box, distinct state for Automatic vs. Interactive choice prompts | `CONFIRMED` need / `UNDECIDED` layout |
| **Character Roster & Relationships** | List of Living NPCs (excluding Ambient NPCs), relationship tier, daily gift status | `CONFIRMED` need / `UNDECIDED` layout |
| **Job & Minigames** | Shift eligibility (time/outfit), clear in-minigame rules/objectives, shift performance & pay breakdown | `CONFIRMED` need / `UNDECIDED` layout |

---

## 3. Input & Controls Baseline

- **Current `project.godot` Input Map (Inspected):**
  - Movement: `move_up` (`W` / `Up`), `move_down` (`S` / `Down`), `move_left` (`A` / `Left`), `move_right` (`D` / `Right`).
  - Actions: `ui_accept` (`Enter` / `Space` / Left Click), `e` (`E`), `i` (`I`).
- **Standardization Needed (`PLANNED`):** Consolidate ad-hoc interaction keys (`ui_accept` for NPC dialogue vs. `e` for apple tree) into consistent semantic actions (e.g., `interact`, `toggle_inventory`, `pause`) once target platforms (`UNDECIDED`: PC keyboard/mouse vs. controller vs. touch) are confirmed.

---

## 4. Language & Tone (`UNDECIDED` final localization)

- Current dialogue prototype ([`dialogues/json/npc_chats.json`](../../dialogues/json/npc_chats.json)) and `PROJECT_CONTEXT.md` are written in **Indonesian**, fitting the *"Gini-gini amat jadi WNI"* tone.
- Whether the game ships in Indonesian-only, English + Indonesian localization, or bilingual from the start is `UNDECIDED`. All UI text should eventually be externalized to support clean localization without hardcoding strings in scripts.

---

## 5. Current UI Prototypes (Inspected)

- **Dialogue Box ([`dialogues/dialogue.tscn`](../../dialogues/dialogue.tscn)):** `CanvasLayer` with `NinePatchRect` (`dialogue_box.png`), `name` and `chat` `RichTextLabel`s; pauses `SceneTree` while active; advances via `ui_accept` or left click. Lacks choice buttons and speaker portraits.
- **Inventory UI ([`inventory/inv_ui.tscn`](../../inventory/inv_ui.tscn)):** `Control` node attached as a child of `player` (not in a dedicated `CanvasLayer` HUD), `NinePatchRect` with 12 `inv_ui_slot` children in a 4-column `GridContainer`. Toggled via `I`. Lacks tooltips, item names, stack counts, and action buttons.

