# GOAL-019 — Semi-Interactive Dialogue System

**Goal ID:** `GOAL 19`  
**Completion Status:** `VERIFIED / COMPLETED` *(Approved by project owner on 2026-12-15)*  
**Feature Condition:** `REFACTOR`

---

## 1. Goal Objective

Upgrade the linear JSON dialogue controller ([`dialogues/dialogueNPC.gd`](../../../dialogues/dialogueNPC.gd), [`dialogues/dialogue.tscn`](../../../dialogues/dialogue.tscn)) into a safe, modular **Semi-Interactive Dialogue System** supporting both uninterrupted **Automatic Dialogue** chains and **Interactive Dialogue** player choice branches with strict input safety, modal/pause ownership, context-aware starter conversations for `Bu Sari` and `Raka`, and clean Indonesian town dialogue replacing legacy meme placeholder text — without breaking `AmbientNPC`, `NPC1`, or existing linear dialogue callers.

---

## 2. Implementation Summary

### A. Phase 1 — Semi-Interactive Architecture, Choice UI, JSON Validation & Pause Ownership
- **Choice UI ([`dialogues/dialogue.tscn`](../../../dialogues/dialogue.tscn), [`dialogues/dialogueNPC.gd`](../../../dialogues/dialogueNPC.gd)):**
  - Added `ChoiceContainer` (`VBoxContainer`, hidden by default) anchored above `NinePatchRect`.
  - Added `start_conversation(source, entry_node_id, context)` alongside backward-compatible `start()`, `start_lines()`, `load_dialogue()`, and `next_script()`.
  - Added signals `choice_selected(choice_id, outcome_id, node_id)` and `conversation_completed(last_node_id, selected_outcomes)` (`outcome_id` remains conversation-local with zero side effects on stats/wallet/Friendship/Reputation).
  - Automatic nodes chain across `next` node IDs smoothly without choice prompts; interactive nodes display styled choice buttons after their final line with wrapped text and explicit keyboard focus neighbors.
- **Choice Input Safety (`dialogues/dialogueNPC.gd`):**
  - While `ChoiceContainer` is visible: background clicks outside choice buttons are consumed without dismissing dialogue or selecting Option 1; `next_script()` is ignored; movement/interact/inventory keys are blocked; `move_up`/`ui_up` and `move_down`/`ui_down` navigate button focus; `ui_accept` activates only the focused button.
- **Safe JSON & Graph Validation (`validate_and_normalize_dialogue()`):**
  - Uses `JSON.new()` error reporting (`get_last_validation_error()`) and validates root type (`Array` linear or `Dictionary` node-graph), `default_speaker`, `entry_rules`, node `lines`, choice labels/targets, missing `next` targets, empty nodes, and circular automatic `next` chains.
  - Invalid files/structures fail cleanly with `push_warning()` without opening UI or pausing `SceneTree`.
  - `_clear_choice_buttons()` detaches removed buttons immediately (`remove_child()` before `queue_free()`) to avoid ghost children during same-frame transitions.
- **Pause Ownership & Modal Integration ([`scripts/game_state.gd`](../../../scripts/game_state.gd), `dialogues/dialogueNPC.gd`):**
  - Added `register_active_dialogue()`, `unregister_active_dialogue()`, `is_dialogue_open()`, `close_active_dialogue()`, and `has_non_dialogue_modal_open()` to `GameState`, integrating `is_dialogue_open()` into `is_modal_open()` and `close_active_dialogue()` into `close_all_modals()`.
  - Tracks `_owns_tree_pause` so dialogue cannot accidentally unpause another active modal, blocks overlapping Backpack/shop/clinic/wardrobe/workplace modals, and cleans up safely during `SceneTransition` (`force_close()`) and `_exit_tree()`.

### B. Phase 2 — Starter Indonesian Dialogue & Context Selection
- **Replaced Prototype Text ([`dialogues/json/npc_chats.json`](../../../dialogues/json/npc_chats.json)):**
  - Replaced legacy meme placeholder strings with grounded Indonesian town dialogue lines (`Warga`), keeping the valid linear JSON array format for legacy `NPC1` compatibility.
- **Named Living NPC Conversations ([`dialogues/json/bu_sari_dialogue.json`](../../../dialogues/json/bu_sari_dialogue.json), [`dialogues/json/raka_dialogue.json`](../../../dialogues/json/raka_dialogue.json)):**
  - Added structured semi-interactive conversations tailored to character personality, location, and time period via `entry_rules` matching `scene_path`, `anchor_id`, and `day_phase`:
    - **Bu Sari:** `world.tscn` / `warung_post` (`PAGI` automatic greeting + 3 interactive choices; `SIANG`/`SORE` 3 interactive choices), `kos_courtyard.tscn` / `courtyard_front` (`PAGI` automatic chained dialogue; `MALAM`/`TENGAH_MALAM` 2 interactive choices).
    - **Raka:** `world.tscn` / `restaurant_front` (`PAGI`/`SIANG`/`SORE` 3 interactive shift choices), `world.tscn` / `street_evening` (`SORE`/`MALAM` automatic intro + 2 interactive choices), `kos_courtyard.tscn` / `courtyard_corridor` (`PAGI` automatic chained dialogue; `MALAM`/`TENGAH_MALAM` 2 interactive choices).
  - Kept all lines concise (`<= 50` chars) so text renders cleanly inside `NinePatchRect/chat` without scrollbars.
- **Context Hook ([`scripts/npc_profile.gd`](../../../scripts/npc_profile.gd), [`scripts/npc_schedule_entry.gd`](../../../scripts/npc_schedule_entry.gd), [`scripts/living_npc.gd`](../../../scripts/living_npc.gd), [`scenes/npc_dialogue.gd`](../../../scenes/npc_dialogue.gd), `bu_sari.tres`, `raka.tres`):**
  - Added `NpcProfile.dialogue_file`, `NpcScheduleEntry.dialogue_node_id`, and `LivingNPC.get_dialogue_request()` passing `{ scene_path, anchor_id, day_phase }` through `npc_dialogue.gd` into `dialogueNPC.start_conversation()`, while falling back cleanly to `get_next_dialogue_lines()` (`AmbientNPC`) and `start()` (`NPC1`).

---

## 3. Verification & Test Results (`VERIFIED`)

- **LSP Diagnostics (`godot_code_diagnostics`, post-edit):** Checked `dialogueNPC.gd`, `npc_dialogue.gd`, `npc_profile.gd`, `npc_schedule_entry.gd`, `living_npc.gd`, and `game_state.gd` — **`0` errors, `0` warnings**.
- **Project Validation (`godot_project_validate`):** Checked `964` files (`23` resources, `24` scenes, `51` scripts) — **`0` warnings** and only **`1` pre-existing `duplicate_uid` error** on `arts/object/item sample kayu.png` / `inventory/items/item sample kayu.png`.
- **Automated Suites (headless Godot 4.7, post-final-edit):**
  - `test_goal19_phase1.gd`: **`28 passed, 0 failed`** (linear compatibility, auto `next`, context `entry_rules`, choice UI/focus, background click safety, malformed JSON/cycle rejection, modal pause safety).
  - `test_goal19.gd`: **`32 passed, 0 failed`** (clean `npc_chats.json`, legacy `NPC1`, all distinct choice branches & local `outcome_id` without side effects for Bu Sari & Raka across `PAGI`/`SIANG`/`SORE`/`MALAM`, kos courtyard Automatic Dialogue, `SceneTransition` unpause cleanup).
  - `test_goal13.gd`: **`66 passed, 0 failed`**
  - `test_goal14.gd`: **`51 passed, 0 failed`**
  - `test_goal15.gd`: **`39 passed, 0 failed`**
  - `test_goal16.gd`: **`38 passed, 0 failed`**
  - `test_goal17.gd`: **`1837 passed, 0 failed`**
  - `test_goal18.gd`: **`41 passed, 0 failed`**
- **Live Godot 4.7 Editor Runtime Walkthrough:**
  - Verified Bu Sari `08:20 Pagi` interactive choices in `world.tscn`, background click blocking `[10, 10]`, clicking choice `ChoiceButton_1` (`Minta tips hemat harian`), Raka `17:20 Sore` trimmed `street_evening_ask` choices with zero scrollbar, `SceneTransition` safely closing open Raka dialogue into `kos_courtyard.tscn`, and Bu Sari `06:20 Pagi` Automatic Dialogue in `kos_courtyard.tscn`.
  - `godot_run_output(level="warning")`: **`error_count = 0`, `warning_count = 0`**.

---

## 4. Known Limitations & Out-of-Scope Items

- `outcome_id` signals are currently recorded/emitted locally without modifying Friendship tiers, gifting counters, Reputation, money, inventory, or quests (deferred to `GOAL 20+`).
- `dialogueNPC` expects concise lines (`<= ~50` characters) to fit the `9px` 2-line height of `NinePatchRect/chat` without triggering internal scrolling.

