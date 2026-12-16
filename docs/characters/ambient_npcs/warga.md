# Ambient NPC Group — Warga (Town Passersby)

**Status:** `VERIFIED` *(Implemented & verified in GOAL 17; GOAL 20C Friendship exclusion & drop monologue verified)*  
**Category:** `AmbientNPC`  
**Last Updated:** `2026-12-16`

---

## 1. Identity & Design Role

- **Speaker Header:** `Warga`
- **Purpose:** Unnamed local passersby who populate sidewalks and public streets with density-capped movement so districts feel lived-in without competing with persistent [`LivingNPC`](../living_npcs/) characters.
- **Friendship / Romance Exclusion:** `AmbientNPC` instances are **explicitly excluded** from Friendship, Reputation, Thread Indicator UI, `Pertemanan`/`Hadiah` rosters, and gifting.
- **Reference Specification:** [`GOAL-017-AMBIENT-NPC-SYSTEM.md`](../../development/features/GOAL-017-AMBIENT-NPC-SYSTEM.md).

---

## 2. Approved Starter Visual Variants

All three starter variants follow Negeri Kelabu's `92×92` chibi pixel-art specification at `0.5` world scale (`Idle` 4 frames + `Walk` 6 frames × 4 directions):

| Variant ID | SpriteFrames Resource | Appearance Description | Starter Street Assignment (`world.tscn`) |
|---|---|---|---|
| `&"variant_01"` | [`ambient_variant_01.tres`](../../../resources/npcs/ambient_variant_01.tres) | Male commuter in warm ochre casual *batik* shirt, charcoal trousers, and sandals | `SpawnWarga01` (`336, 314`, `WANDER`, north-mid sidewalk/road edge) |
| `&"variant_02"` | [`ambient_variant_02.tres`](../../../resources/npcs/ambient_variant_02.tres) | Middle-aged neighborhood mother (*emak-emak komplek*) in loose chest-draping *bergo* hijab, modest floral indigo-teal *daster*, and home sandals | `SpawnWarga02` (`592, 384`, `WANDER`, south street/sidewalk band) |
| `&"variant_03"` | [`ambient_variant_03.tres`](../../../resources/npcs/ambient_variant_03.tres) | Youth in brick-red cap, olive open vest over cream t-shirt, faded indigo trousers, and sneakers | `SpawnWarga03` (`688, 308`, `STAND`, north-east sidewalk) |

*(Additional district-specific variants for Industrial, Slum, or City Park zones remain `TBD` pending district expansion.)*

---

## 3. Dialogue & Interaction Behavior

- **Interaction Prompt:** `[E] Talk` (`+0` Friendship; never opens a Thread Indicator or branching choices).
- **Dialogue Pool ([`ambient_npc_chats.json`](../../../dialogues/json/ambient_npc_chats.json)):** `6` grounded 1–2 line casual Indonesian slices covering morning weather, *warung* price inflation, newcomer kos greetings, *Restoran Kelabu* shift tips, clinic/fainting cautions, and calm streets; deduplicated so consecutive interactions do not repeat identically.
- **Hotbar Gift Attempt (`GOAL-020C`):** Dragging any item from the Hotbar onto an in-range `AmbientNPC` triggers the MC monologue `"Aku nggak kenal dia siapa."` without consuming the item.

---

## 4. Technical & Scene References

- **Actor Script & Scene:** [`scripts/ambient_npc.gd`](../../../scripts/ambient_npc.gd), [`scenes/ambient_npc.tscn`](../../../scenes/ambient_npc.tscn)
- **Spawner Scripts:** [`scripts/ambient_npc_spawner.gd`](../../../scripts/ambient_npc_spawner.gd), [`scripts/ambient_npc_spawn_point.gd`](../../../scripts/ambient_npc_spawn_point.gd)
- **World Placement:** `AmbientNpcSpawner` (`max_npcs = 3`) in [`scenes/world.tscn`](../../../scenes/world.tscn)
- **Legacy Preservation:** Prototype [`NPC1.tscn`](../../../scenes/NPC1.tscn), [`NPC1.gd`](../../../scripts/NPC1.gd), and [`npc_chats.json`](../../../dialogues/json/npc_chats.json) remain untouched on disk outside this active roster.

