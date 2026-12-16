# Character Profile — Raka

**Status:** `VERIFIED` *(Core schedule, interactive dialogue, sprites, and Friendship/gifting verified in GOAL 18–20C; deeper lore & milestone cutscenes remain `TBD`)*  
**Category:** `LivingNPC` (Ordinary / Non-Romanceable)  
**Last Updated:** `2026-12-16`

---

## 1. Identity and Basic Information

- **Display Name:** Raka
- **NPC ID:** `&"raka"`
- **Age:** `TBD`
- **Gender:** Male
- **Occupation / Role:** Restaurant worker at *Restoran Kelabu* & fellow kos neighbor (`Tetangga Kos & Pekerja Restoran`)
- **Residence:** `Kos Kelabu` (`courtyard_corridor` schedule anchor; room interior `TBD`)
- **Romance-Capable:** `false`
- **Approval Basis:** Starter Living NPC implemented & approved in GOAL 18 (`2026-12-15`), GOAL 19 (`2026-12-15`), and GOAL 20C (`2026-12-16`).

---

## 2. Biography and Background

*(Documented strictly from verified game files; undocumented lore marked `TBD`.)*

- **Established Role:** Raka lives at **Kos Kelabu** and works the daily `08:00–17:00` shift at **Restoran Kelabu**, unwinding outdoors along the eastern street before returning to the kos at night (`raka.tres`, `raka_dialogue.json`).
- **Neighborhood Context *(from verified dialogue)*:** He portrays the steady, grounded working-class resident who emphasizes pacing finances carefully (`"Asal rajin atur uang, hidup pelan-pelan tertata"`) and getting enough sleep before the `23:00` curfew (`raka_dialogue.json`).
- **Deeper Backstory:** `TBD` *(kept separate from the main town mystery unless explicitly approved)*.

---

## 3. Family and Personal History

- `TBD` *(no family members or prior background details are currently defined in project files)*.

---

## 4. Physical Appearance

- **Visual Style & Scale:** `92×92` chibi pixel art at `0.5` world scale, aligned with MC's head proportions, outline weight, and foot baseline (`arts/characters/living/raka/`, 40 frames across 4 directions).
- **Hair & Face:** Dark slate-charcoal short hair (`raka_frames.tres` / `generate_goal18_living_previews.py`).
- **Outfit & Colors:** Teal collared casual shirt with chest pocket and rolled sleeves, light cream undershirt collar accent, olive-khaki trousers, and brown shoes.

---

## 5. Personality and Behavioral Traits

- **Observed Demeanor *(from verified dialogue & flower rejection)*:** Friendly, approachable, hard-working, and practical peer/coworker.
- **Peer Camaraderie:** Shares hands-on advice for working at *Restoran Kelabu* (serving tips, uniform equip requirements, checking in before `09:00`), vents mildly about sore legs after long lunch rushes, and takes a `Bunga Mawar` gift lightly (`"Haha, makasih niatnya, tapi bunga mawar ini bukan buat saya..."`).
- **Comprehensive Personality Trait Sheet:** `TBD`.

---

## 6. Likes and Dislikes

### Narrative Likes & Interests
- **Observed Preferences:** Likes `Nasi Bungkus` (`+5`) and `Kue Stroberi` (`+5`) as gifts (`raka.tres`); deeper narrative preferences `TBD`.

### Narrative Dislikes
- `TBD` *(no `DISLIKE` or `HATE` items configured in his starter 6-item preference set)*.

---

## 7. Dialogue Style and Tone

- **Speaker Header:** `Raka`
- **Tone & Speech Pattern:** Casual, friendly, encouraging everyday Indonesian (*aku/saya* conversational coworker tone).
- **Verified Topics (`raka_dialogue.json`):**
  - *Kos Morning:* Heading out to *Restoran Kelabu* before `08:00` and inviting the player to try daily shifts.
  - *Restaurant Shift:* Explaining the waiter loop (take orders, kitchen pass, trash bin disposal) and reminding about equipping the `Waiter Uniform`.
  - *Evening Street Stroll:* Relaxing after standing all day, reflecting on the quiet neighborhood, and heading back to the kos by `20:00`.
  - *Kos Night:* Winding down and reminding the player to rest before `23:00`.

---

## 8. Daily Schedule

| Start Time | Scene / Location | Anchor ID | Behavior | Facing | Activity Label | Notes |
|---|---|---|---|---|---|---|
| `05:00` | `res://scenes/kos_courtyard.tscn` | `&"courtyard_corridor"` (`152, 272`) | `STAND` | `&"l"` | `"Bersiap kerja pagi di lorong kos"` | Departs via `&"to_kos_courtyard"` |
| `08:00` | `res://scenes/world.tscn` | `&"restaurant_front"` (`236, 504`) | `STAND` | `&"f"` | `"Bertugas di Restoran Kelabu"` | Next to `WaiterWorkplaceInteractable` |
| `17:00` | `res://scenes/world.tscn` | `&"street_evening"` (`816, 260`) | `STROLL_NEAR_ANCHOR` | `&"f"` | `"Jalan santai sore setelah shift"` | Bounded inside `Rect2(768, 232, 96, 56)` |
| `20:00` | `res://scenes/kos_courtyard.tscn` | `&"courtyard_corridor"` (`152, 272`) | `STAND` | `&"l"` | `"Beristirahat di lorong kos"` | Wraps past `00:00` until `05:00` |

---

## 9. Relationships with Other Characters

- **MC (Player):** *Kos Kelabu* neighbor and fellow worker at *Restoran Kelabu*; strictly non-romanceable (`romance_capable = false`).
- **[Bu Sari](bu_sari.md) & [Syera](syera.md):** Co-occupants sharing morning/evening hours at *Kos Kelabu* courtyard; specific inter-NPC relationship details `TBD`.

---

## 10. Friendship and Gift Preferences

*System rules defined in [`GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md).*

| Reaction | Points | Items | Notes |
|---|---:|---|---|
| **FAVORITE** | `+10` | *(None in starter 6-item set)* | Future favorite item `TBD` |
| **LIKE** | `+5` | `Nasi Bungkus` (`&"nasi_bungkus"`), `Kue Stroberi` (`&"kue_stroberi"`) | Configured in `raka.tres` |
| **NEUTRAL** | `+2` | `Apel` (`&"apple"`), `Kopi Hitam` (`&"kopi_hitam"`), `Cokelat` (`&"cokelat"`), `Mainan` (`&"mainan"`) | Default for unlisted giftable items |
| **DISLIKE** | `-5` | *(None in starter 6-item set)* | Future disliked item `TBD` |
| **HATE** | `-10` | *(None in starter 6-item set)* | Future hated item `TBD` |
| **Dating Unlock Flower** | `0` (Rejected) | `Bunga Mawar` (`&"bunga_mawar"`) | Rejects humorously/politely (`flower_rejection_lines`: *"Haha, makasih niatnya..."*), `0` Friendship change, flower & daily allowance consumed |

---

## 11. Relationship Progression

- **Path:** **Ordinary Progression** (`Stranger 25` → `Acquaintance 50` → `Close 100` → `Friend 150` → `Bestfriend 200` → `BESTFRIEND_MAX` terminal state).
- **UI Presentation:** Displays matching **Thread Indicator** stages up to `BESTFRIEND_MAX` on dialogue boxes and inside `Inv_UI` (`Pertemanan`).

---

## 12. Milestone Events

- **Implemented Foundations:** First-arrival milestone eligibility tracked cleanly in `GameState.achieved_milestones`.
- **Deferred Content:** Character-specific milestone cutscenes and coworker/kos story events remain **`TBD`**.

---

## 13. Scene and Asset References

- **Profile Resource:** [`resources/npcs/profiles/raka.tres`](../../../resources/npcs/profiles/raka.tres)
- **SpriteFrames Resource:** [`resources/npcs/raka_frames.tres`](../../../resources/npcs/raka_frames.tres)
- **Sprite Art Folder:** [`arts/characters/living/raka/`](../../../arts/characters/living/raka/) (`Idle` 4×4 + `Walk` 4×6 = `40` frames)
- **Dialogue JSON:** [`dialogues/json/raka_dialogue.json`](../../../dialogues/json/raka_dialogue.json)
- **Scene Anchors:**
  - [`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn) → `AnchorCourtyardCorridor` (`&"courtyard_corridor"`, `Vector2(152, 272)`)
  - [`scenes/world.tscn`](../../../scenes/world.tscn) → `AnchorRestaurantFront` (`&"restaurant_front"`, `Vector2(236, 504)`), `AnchorStreetEvening` (`&"street_evening"`, `Vector2(816, 260)`)

---

## 14. Gameplay and Technical Integration

- **Core Systems Used:** `NpcManager`, `LivingNPC`, `NpcSceneHost`, `DialogueInteractable`, `dialogueNPC` (`start_conversation()` + `ThreadIndicator`), `HotbarHud` gifting, and `Inv_UI` (`Pertemanan` / `Hadiah`).
- **Interaction Prompt:** `[E] Talk (Raka)` *(does not block nearby `WaiterWorkplaceInteractable`)*

---

## 15. Implementation Status

- **Current Status:** `VERIFIED`
- **Verification Notes:** Verified across GOAL 18 (`41/41` schedule tests + live walkthrough), GOAL 19 (`32/32` interactive dialogue tests), and GOAL 20C (`69/69` Friendship/gifting tests).

---

## 16. Open Questions and Unresolved Decisions

1. **Age, Hometown & Personal History:** Raka's age, family origin, and full backstory remain `TBD`.
2. **Expanded Gift Catalog:** Future `FAVORITE` (`+10`), `DISLIKE` (`-5`), and `HATE` (`-10`) items for Raka remain `TBD`.
3. **Milestone Cutscenes:** Scripted `Close` / `Friend` / `Bestfriend` story events remain `TBD`.

