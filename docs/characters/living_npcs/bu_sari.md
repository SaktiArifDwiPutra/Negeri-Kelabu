# Character Profile — Bu Sari

**Status:** `VERIFIED` *(Core schedule, interactive dialogue, sprites, and Friendship/gifting verified in GOAL 18–20C; deeper lore & milestone cutscenes remain `TBD`)*  
**Category:** `LivingNPC` (Ordinary / Non-Romanceable)  
**Last Updated:** `2026-12-16`

---

## 1. Identity and Basic Information

- **Display Name:** Bu Sari
- **NPC ID:** `&"bu_sari"`
- **Age:** `TBD`
- **Gender:** Female
- **Occupation / Role:** Owner/keeper of *Warung Kelabu* (`Pemilik Warung Kelabu`)
- **Residence:** `Kos Kelabu` *(confirmed daily presence at `kos_courtyard.tscn` morning/evening; ownership vs. tenant status `TBD`)*
- **Romance-Capable:** `false`
- **Approval Basis:** Starter Living NPC implemented & approved in GOAL 18 (`2026-12-15`), GOAL 19 (`2026-12-15`), and GOAL 20C (`2026-12-16`).

---

## 2. Biography and Background

*(Documented strictly from verified game files; undocumented lore marked `TBD`.)*

- **Established Role:** Bu Sari opens and tends **Warung Kelabu** daily from `07:00` to `18:59`, selling everyday food, drinks, and starter gift items, and resides/rests at **Kos Kelabu** from evening through early morning (`bu_sari.tres`, `bu_sari_dialogue.json`).
- **Neighborhood Context *(from verified dialogue)*:** She notes that most residents at the kos are working migrants (*"perantau pekerja"*), emphasizing that simple, safe, accessible housing close to work matters most (`bu_sari_dialogue.json`).
- **Deeper Backstory:** `TBD` *(kept separate from the main town mystery unless explicitly approved)*.

---

## 3. Family and Personal History

- `TBD` *(no family members or past personal history have been established in project docs or dialogue files yet)*.

---

## 4. Physical Appearance

- **Visual Style & Scale:** `92×92` chibi pixel art at `0.5` world scale, aligned with MC's head proportions, outline weight, and foot baseline (`arts/characters/living/bu_sari/`, 40 frames across 4 directions).
- **Hair & Face:** Dark hair worn up with a warm amber hair comb (*tusuk konde*) accent.
- **Outfit & Colors:** Warm coral blouse, cream apron (with pocket & strap), dark skirt, and neat brown shoes.

---

## 5. Personality and Behavioral Traits

- **Observed Demeanor *(from verified dialogue & flower rejection)*:** Practical, warm, caring, and grounded neighborhood *warung* owner.
- **Maternal / Street-Smart Guidance:** Often reminds the MC not to skip meals, warns about the steep cost of emergency clinic bills if fainting outdoors (`"Biaya klinik darurat jauh lebih mahal lho"`), points job-seekers toward *Restoran Kelabu* (`08:00` shift) and *Toko Baju*, and responds with gentle good-natured humor if handed a rose (`bu_sari_dialogue.json`, `bu_sari.tres`).
- **Comprehensive Personality Trait Sheet:** `TBD`.

---

## 6. Likes and Dislikes

### Narrative Likes & Interests
- **Observed Preference:** Likes `Mainan` (`+5`) as a gift (`bu_sari.tres`); deeper narrative reason `TBD`.

### Narrative Dislikes
- **Observed Dislikes:** Dislikes `Kopi Hitam`, `Cokelat`, and `Kue Stroberi` (`-5` each in `bu_sari.tres`); deeper narrative reasons `TBD`.

---

## 7. Dialogue Style and Tone

- **Speaker Header:** `Bu Sari`
- **Tone & Speech Pattern:** Friendly, practical Indonesian everyday shopkeeper voice with protective reminders about meals, rest, and managing stamina/money.
- **Verified Topics (`bu_sari_dialogue.json`):**
  - *Kos Morning:* Fresh morning courtyard air and opening *Warung Kelabu* at `07:00`.
  - *Warung Morning / Midday:* Daily *warung* stock, frugal daily living tips, *Restoran Kelabu* / *Toko Baju* employment leads, and meal reminders.
  - *Kos Evening:* Closing the *warung*, checking on returning tenants, and reminding MC not to pass out outdoors.

---

## 8. Daily Schedule

| Start Time | Scene / Location | Anchor ID | Behavior | Facing | Activity Label | Notes |
|---|---|---|---|---|---|---|
| `05:00` | `res://scenes/kos_courtyard.tscn` | `&"courtyard_front"` (`168, 496`) | `STAND` | `&"f"` | `"Persiapan pagi di halaman kos"` | Default courtyard fallback anchor |
| `07:00` | `res://scenes/world.tscn` | `&"warung_post"` (`392, 246`) | `STAND` | `&"f"` | `"Menjaga Warung Kelabu"` | Next to `WarungShopInteractable`; default world fallback anchor |
| `19:00` | `res://scenes/kos_courtyard.tscn` | `&"courtyard_front"` (`168, 496`) | `STAND` | `&"l"` | `"Istirahat malam di halaman kos"` | Wraps past `00:00` until `05:00` |

---

## 9. Relationships with Other Characters

- **MC (Player):** *Kos Kelabu* resident and customer at *Warung Kelabu*; strictly non-romanceable (`romance_capable = false`).
- **[Raka](raka.md) & [Syera](syera.md):** Co-occupants sharing morning/evening hours at *Kos Kelabu* courtyard; specific inter-NPC relationship details `TBD`.

---

## 10. Friendship and Gift Preferences

*System rules defined in [`GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md).*

| Reaction | Points | Items | Notes |
|---|---:|---|---|
| **FAVORITE** | `+10` | *(None in starter 6-item set)* | Future favorite item `TBD` |
| **LIKE** | `+5` | `Mainan` (`&"mainan"`) | Configured in `bu_sari.tres` |
| **NEUTRAL** | `+2` | `Apel` (`&"apple"`), `Nasi Bungkus` (`&"nasi_bungkus"`) | Default for unlisted giftable items |
| **DISLIKE** | `-5` | `Kopi Hitam` (`&"kopi_hitam"`), `Cokelat` (`&"cokelat"`), `Kue Stroberi` (`&"kue_stroberi"`) | Configured in `bu_sari.tres` |
| **HATE** | `-10` | *(None in starter 6-item set)* | Future hated item `TBD` |
| **Dating Unlock Flower** | `0` (Rejected) | `Bunga Mawar` (`&"bunga_mawar"`) | Rejects humorously (`flower_rejection_lines`: *"Aduh, kamu ada-ada saja..."*), `0` Friendship change, flower & daily allowance consumed |

---

## 11. Relationship Progression

- **Path:** **Ordinary Progression** (`Stranger 25` → `Acquaintance 50` → `Close 100` → `Friend 150` → `Bestfriend 200` → `BESTFRIEND_MAX` terminal state).
- **UI Presentation:** Displays matching **Thread Indicator** stages up to `BESTFRIEND_MAX` on dialogue boxes and inside `Inv_UI` (`Pertemanan`).

---

## 12. Milestone Events

- **Implemented Foundations:** First-arrival milestone eligibility tracked cleanly in `GameState.achieved_milestones`.
- **Deferred Content:** Character-specific milestone cutscenes, *warung* shop relationship perks/discounts (Reputation-linked commerce remains future scope), and personal story beats remain **`TBD`**.

---

## 13. Scene and Asset References

- **Profile Resource:** [`resources/npcs/profiles/bu_sari.tres`](../../../resources/npcs/profiles/bu_sari.tres)
- **SpriteFrames Resource:** [`resources/npcs/bu_sari_frames.tres`](../../../resources/npcs/bu_sari_frames.tres)
- **Sprite Art Folder:** [`arts/characters/living/bu_sari/`](../../../arts/characters/living/bu_sari/) (`Idle` 4×4 + `Walk` 4×6 = `40` frames)
- **Dialogue JSON:** [`dialogues/json/bu_sari_dialogue.json`](../../../dialogues/json/bu_sari_dialogue.json)
- **Scene Anchors:**
  - [`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn) → `AnchorCourtyardFront` (`&"courtyard_front"`, `Vector2(168, 496)`)
  - [`scenes/world.tscn`](../../../scenes/world.tscn) → `AnchorWarungPost` (`&"warung_post"`, `Vector2(392, 246)`)

---

## 14. Gameplay and Technical Integration

- **Core Systems Used:** `NpcManager`, `LivingNPC`, `NpcSceneHost`, `DialogueInteractable`, `dialogueNPC` (`start_conversation()` + `ThreadIndicator`), `HotbarHud` gifting, and `Inv_UI` (`Pertemanan` / `Hadiah`).
- **Interaction Prompt:** `[E] Talk (Bu Sari)` *(separate from nearby `WarungShopInteractable` prompt `[E] Buy Warung`)*

---

## 15. Implementation Status

- **Current Status:** `VERIFIED`
- **Verification Notes:** Verified across GOAL 18 (`41/41` schedule tests + live walkthrough), GOAL 19 (`32/32` interactive dialogue tests), and GOAL 20C (`69/69` Friendship/gifting tests).

---

## 16. Open Questions and Unresolved Decisions

1. **Age, Family & Kos Ownership:** Whether Bu Sari owns/manages *Kos Kelabu* alongside *Warung Kelabu*, plus her age and family history, remain `TBD`.
2. **Expanded Gift Catalog:** Future `FAVORITE` (`+10`) and `HATE` (`-10`) items for Bu Sari remain `TBD`.
3. **Milestone Cutscenes:** Scripted `Close` / `Friend` / `Bestfriend` story events remain `TBD`.

