# Character Profile — Syera

**Status:** `VERIFIED` *(Gameplay implementation & visual assets verified in GOAL 20C; extended café interior & scripted milestone events remain `TBD`)*  
**Category:** `LivingNPC` (Romance-Capable)  
**Last Updated:** `2026-12-16`

---

## 1. Identity and Basic Information

- **Display Name:** Syera
- **NPC ID:** `&"syera"`
- **Age:** `22`
- **Gender:** Female
- **Education:** High school graduate (*lulusan SMA*)
- **Occupation / Role:** Waitress and occasional barista at a local classic/vintage-style café (`Pelayan & Barista Kafe Klasik`)
- **Residence:** `Kos Kelabu` *(courtyard schedule confirmed; personal room interior `TBD`)*
- **Romance-Capable:** `true`
- **Approval Basis:** Approved owner character design, official Syera Character Biodata, & GOAL 20C Prerequisite 1 (`2026-12-16`), verified in [`GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md).

---

## 2. Biography and Background

*(Approved personal lore only; kept independent of the town's main mystery.)*

- **Approved Canon *(Syera Biodata)*:** Syera is a 22-year-old high school graduate (*lulusan SMA*) who works as a waitress at a local classic/vintage-style café and occasionally helps as a barista.
- **Why She Works Straight After High School:** She comes from a family that used to be financially comfortable before her father's business went bankrupt due to fraud (*penipuan*). Under intense stress, her father's health steadily declined, leaving her mother to care for the household and nurse her father. To help support her family's economy, Syera chose to go straight to work after graduating from high school rather than attending college (*"ingin cepat mandiri setelah lulus sekolah kemarin... yang penting masih bisa bantu sedikit demi sedikit"* in `syera_dialogue.json`).
- **Role Boundaries *(Explicitly Approved)*:** Syera does **not** work at *Toko Baju Kelabu*, is **not** a freelance illustrator, and does **not** work at *Clinic Kelabu*.
- **Workplace Name & Hometown Origin:** `TBD` *(café name and hometown details are not specified in the biodata)*.

---

## 3. Family and Personal History

- **Parents & Household Situation *(Syera Biodata)*:**
  - **Father:** Former business owner whose business collapsed due to fraud (*penipuan*); his health has continued to deteriorate under heavy pressure. Syera's relationship with him carries a complicated mix of affection, disappointment, guilt, and unresolved feelings (*perasaan yang belum tuntas*).
  - **Mother:** Manages the household and looks after Syera's father while Syera works to help support them financially.
  - **Overall Family Bond:** Warm and affectionate (*penuh kasih sayang*) toward her family overall despite the lingering tension and unresolved emotions regarding her father.
- **Specific Parent Names, Siblings *(if any)* & Early Childhood Details:** `TBD`.

---

## 4. Physical Appearance

- **Visual Style & Scale:** `92×92` chibi pixel art rendered at `0.5` world scale, aligned 1:1 with the MC's head proportions, outline thickness, pixel density, and foot baseline (`arts/characters/living/syera/`, 40 frames across 4 directions).
- **Hair & Face *(Syera Biodata)*:** Black, slightly wavy or lightly curly hair (*sedikit bergelombang atau ikal ringan*) falling slightly above shoulder length across all 4 directions, with a small cream hair clip on the sprite. Youthful, soft, and gentle/innocent facial impression (*berkesan muda, lembut, dan polos*) that still shows the maturity of a 22-year-old, presented in a feminine, simple, and natural style.
- **Outfit & Colors:** Cream blouse layered under a dusty-rose cardigan, dark midi skirt, and neat flats.

---

## 5. Personality and Behavioral Traits

- **Core Temperament *(Syera Biodata)*:** Warm, gentle, calm, friendly, and fairly relaxed when welcoming others.
- **Financial & Reciprocity Habits:** Very meticulous and frugal in managing money—so careful that others sometimes mistake her for stingy (*terkadang dikira pelit karena penuh perhitungan*). She dislikes being indebted (*tidak suka berutang*) because she feels strongly obligated to repay every kindness shown to her, yet she finds it hard to refuse when she sees someone in genuine need of help.
- **Hidden Vulnerability:** Beneath her warm and welcoming demeanor, Syera is prone to overthinking small mistakes (*mudah overthinking atas kesalahan kecil*) and hides a vulnerable side behind a strong front so she continues to appear capable.
- **Progressive Emotional Opening:**
  - *Stranger / Acquaintance:* Polite, gentle, welcoming, and somewhat guarded.
  - *Close:* Begins sharing small personal details (such as trying new drink recipes at work).
  - *Friend:* Becomes more comfortable opening up about her family situation back home and working after high school to help support them.
  - *Bestfriend:* Reveals deeper vulnerability and admits she is not always as strong as she appears when exhausted on her own.

---

## 6. Likes and Dislikes

### Narrative Likes & Interests *(Syera Biodata)*
- Sky views (*pemandangan langit*)
- The sea and lakes (*laut dan danau*)
- Sunset atmosphere (*suasana senja*)
- Sweet foods (*makanan manis*, including cakes and chocolate)

### Narrative Dislikes
- Indebtedness / owing favors or money (*tidak suka berutang* because of a felt obligation to repay kindness).
- Specific narrative dislikes explaining her gameplay reactions to `Mainan` and `Nasi Bungkus`: `TBD`.

---

## 7. Dialogue Style and Tone

- **Speaker Header:** `Syera`
- **Tone & Speech Pattern *(Approved)*:** Natural, soft-spoken, thoughtful, and emotionally sincere Indonesian; never excessively cheerful, overly talkative, or melodramatic.
- **Verified Interactive Topics (`syera_dialogue.json`):**
  - Morning courtyard chats about her café waitress/barista routine before commuting.
  - Late afternoon street walks admiring sunset skies, lake/scenery thoughts, and light sweet snacks to recover energy.
  - Tier-gated reflections unlocking progressively at `Close` (`min_tier = 2`), `Friend` (`min_tier = 3`), and `Bestfriend` (`min_tier = 4`).

---

## 8. Daily Schedule

*Current schedule uses **Approved Option A** (`scene_path = ""` during daytime café hours while no Café building/district exists yet):*

| Start Time | Scene / Location | Anchor ID | Behavior | Facing | Activity Label | Notes |
|---|---|---|---|---|---|---|
| `05:00` | `res://scenes/kos_courtyard.tscn` | `&"courtyard_syera"` (`160, 424`) | `STAND` | `&"f"` | `"Bersiap pagi di halaman kos"` | Departs via `&"to_kos_courtyard"` |
| `09:00` | Off-scene *(Classic/Vintage Café shift)* | `""` | Away (`scene_path = ""`) | `&"f"` | `"Bekerja di kafe klasik"` | Provisional off-map shift until Café interior/district is built |
| `15:00` | `res://scenes/world.tscn` | `&"syera_sunset_walk"` (`728, 250`) | `STROLL_NEAR_ANCHOR` | `&"f"` | `"Jalan santai menikmati langit sore"` | Post-shift sunset walk |
| `20:00` | `res://scenes/kos_courtyard.tscn` | `&"courtyard_syera"` (`160, 424`) | `STAND` | `&"l"` | `"Beristirahat di halaman kos"` | Wraps past `00:00` until `05:00` |

---

## 9. Relationships with Other Characters

- **MC (Player):** Fellow resident of *Kos Kelabu*; romantic progression candidate (`romance_capable = true`).
- **[Bu Sari](bu_sari.md):** Shares residence/morning-evening hours in `Kos Kelabu` courtyard; direct personal history/relationship `TBD`.
- **[Raka](raka.md):** Fellow *Kos Kelabu* resident and evening neighbor; direct personal history/relationship `TBD`.

---

## 10. Friendship and Gift Preferences

*System mechanics, daily caps (`+1` first talk, `1` gift/day), and carryover/demotion math are defined in [`GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md).*

| Reaction | Points | Items | Notes |
|---|---:|---|---|
| **FAVORITE** | `+10` | `Kue Stroberi` (`&"kue_stroberi"`) | Aligns with approved fondness for sweet cakes |
| **LIKE** | `+5` | `Cokelat` (`&"cokelat"`) | Aligns with approved fondness for chocolate |
| **NEUTRAL** | `+2` | `Apel` (`&"apple"`), `Kopi Hitam` (`&"kopi_hitam"`) | Default for unlisted giftable items |
| **DISLIKE** | `-5` | `Mainan` (`&"mainan"`) | Configured in `syera.tres` |
| **HATE** | `-10` | `Nasi Bungkus` (`&"nasi_bungkus"`) | Configured in `syera.tres` |
| **Dating Unlock Flower** | Special | `Bunga Mawar` (`&"bunga_mawar"`) | `< BESTFRIEND`: rejected (`-15` + consume)<br>`BESTFRIEND` pre-MAX: gentle reject + lock (`0` + consume)<br>`BESTFRIEND_MAX`: transitions to `DATING (0)` (+ consume)<br>Repeat while locked: blocked (`"Aku belum boleh memberikannya sekarang."`, preserved)<br>Excluded from `Hadiah` preference list |

---

## 11. Relationship Progression

- **Path:** Full **Romance-Capable Progression** (`Stranger 25` → `Acquaintance 50` → `Close 100` → `Friend 150` → `Bestfriend 200` → `BESTFRIEND_MAX` → [Dating Flower] → `Dating 150` → `Lovers 200` → `LOVERS_MAX` → [Explicit Marriage Proposal] → `Married 200` → `Soulmate 200` → `SOULMATE_MAX`).
- **UI Presentation:** Displays matching **Thread Indicator** stage on `LivingNPC` dialogue boxes and in the `Pertemanan` tab of `Inv_UI` (culminating in the Red Thread of Destiny at `Soulmate` / `SOULMATE_MAX`).

---

## 12. Milestone Events

- **Implemented Foundations:**
  - `GameState.achieved_milestones` tracks first-time milestone eligibility once per NPC per tier.
  - `syera_dialogue.json` gates deeper conversation nodes (`close_chat`, `friend_reflection`, `bestfriend_evening`) cleanly via `min_tier` (`2`, `3`, `4`).
- **Deferred Content:** Scripted milestone cutscenes, Café interior events, Dating/Lovers dates, and marriage proposal cutscene/UI (`propose_marriage()` backend ready) are **`TBD`**.

---

## 13. Scene and Asset References

- **Profile Resource:** [`resources/npcs/profiles/syera.tres`](../../../resources/npcs/profiles/syera.tres)
- **SpriteFrames Resource:** [`resources/npcs/syera_frames.tres`](../../../resources/npcs/syera_frames.tres)
- **Sprite Art Folder:** [`arts/characters/living/syera/`](../../../arts/characters/living/syera/) (`Idle` 4×4 + `Walk` 4×6 = `40` frames)
- **Dialogue JSON:** [`dialogues/json/syera_dialogue.json`](../../../dialogues/json/syera_dialogue.json)
- **Scene Anchors:**
  - [`scenes/kos_courtyard.tscn`](../../../scenes/kos_courtyard.tscn) → `AnchorSyeraCourtyard` (`&"courtyard_syera"`, `Vector2(160, 424)`)
  - [`scenes/world.tscn`](../../../scenes/world.tscn) → `AnchorSyeraSunsetWalk` (`&"syera_sunset_walk"`, `Vector2(728, 250)`)

---

## 14. Gameplay and Technical Integration

- **Core Systems Used:** `NpcManager` autoload, `LivingNPC`, `NpcSceneHost`, `DialogueInteractable`, `dialogueNPC` (`start_conversation()` + `ThreadIndicator`), `HotbarHud` world drop gifting, and `Inv_UI` (`Pertemanan` / `Hadiah`).
- **Interaction Prompt:** `[E] Talk (Syera)`
- **Special Rules / Edge Cases:** During `09:00–14:59` (`syera_cafe_shift`), `scene_path` is intentionally `""`, so `NpcManager` keeps Syera off-scene without despawning her `GameState` Friendship data; when `min_tier` rules match (`2`, `3`, `4`), higher-tier emotional dialogue automatically takes precedence in `LivingNPC.get_dialogue_request()`.

---

## 15. Implementation Status

- **Current Status:** `VERIFIED`
- **Verification Notes:** Verified in GOAL 20C (`2026-12-16`): sprite proportions/animations inspected live, `69/69` GOAL 20C assertions + `41/41` GOAL 18 schedule tests + live graphical dialogue/Red Thread/`Inv_UI` capture (`goal20c_live_dialogue_red_thread.png`) passed.

---

## 16. Open Questions and Unresolved Decisions

1. **Classic/Vintage Café Location & Interior:** Café name, district scene placement, interior layout, and whether Syera's `09:00–15:00` shift becomes visitable in future district goals remain `TBD`.
2. **Additional Family Details:** Specific names of Syera's mother and father, whether she has siblings, and her hometown/origin details remain `TBD`.
3. **Personal Storyline & Milestone Cutscenes:** Exact cutscene scripts/triggers for `Close`, `Friend`, `Bestfriend`, `Dating`, `Lovers`, and `Married` milestones (exploring her father/family tension, financial meticulousness, and emotional vulnerability) remain `TBD`.
4. **Post-Marriage Routine (`GOAL 31`):** Future post-marriage relocation and morning breakfast dialogue/schedule remain `TBD`.

