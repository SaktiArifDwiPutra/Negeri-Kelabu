# Character Profile Template — [Character Name]

**Status:** `DESIGNED` | `IN PREPARATION` | `IMPLEMENTED` | `TESTING` | `VERIFIED`  
**Category:** `LivingNPC` | `AmbientNPC`  
**Last Updated:** `YYYY-MM-DD`

> **Authoring Rule:** Keep approved facts separate from proposals. Mark any undecided or unconfirmed fields as `TBD`. Do not duplicate full system specs (reference [`docs/development/features/`](../development/features/) instead).

---

## 1. Identity and Basic Information

- **Display Name:** 
- **NPC ID:** 
- **Age:** `TBD`
- **Gender:** 
- **Occupation / Role:** 
- **Residence:** `TBD`
- **Romance-Capable:** `true` / `false`
- **Approval Basis:** *(Cite approved design record, GDD, or feature goal)*

---

## 2. Biography and Background

*(Approved narrative background only; keep separate from the main town mystery unless explicitly approved.)*

- `TBD`

---

## 3. Family and Personal History

- `TBD`

---

## 4. Physical Appearance

- **Visual Style & Scale:** `92×92` chibi pixel art, `0.5` world scale *(matching MC baseline)*
- **Hair & Face:** 
- **Outfit & Colors:** 
- **Visual Notes:** 

---

## 5. Personality and Behavioral Traits

- `TBD`

---

## 6. Likes and Dislikes

### Narrative Likes & Interests
- `TBD`

### Narrative Dislikes
- `TBD`

---

## 7. Dialogue Style and Tone

- **Speaker Header:** 
- **Tone & Speech Pattern:** 
- **Notable Topics / Tiers:** 

---

## 8. Daily Schedule

*(Driven by `GameClock` and managed via `NpcManager`; pauses indoors per `GOAL-018`.)*

| Start Time | Scene / Location | Anchor ID | Behavior | Facing | Activity Label | Notes |
|---|---|---|---|---|---|---|
| `05:00` | | | `STAND` / `STROLL_NEAR_ANCHOR` | | | |

---

## 9. Relationships with Other Characters

- *(Cross-link related profiles where confirmed; mark undefined dynamics `TBD`.)*

---

## 10. Friendship and Gift Preferences

*System rules: [`GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md).*

| Reaction | Points | Items | Notes |
|---|---:|---|---|
| **FAVORITE** | `+10` | | |
| **LIKE** | `+5` | | |
| **NEUTRAL** | `+2` | | Unlisted non-protected items default to `NEUTRAL` |
| **DISLIKE** | `-5` | | |
| **HATE** | `-10` | | |
| **Dating Unlock Flower** | Special | `Bunga Mawar` (`bunga_mawar`) | Rejected / Accepted rules per GOAL 20C |

---

## 11. Relationship Progression

- **Path:** `Ordinary (Stranger → BESTFRIEND_MAX)` | `Romance-Capable (Stranger → SOULMATE_MAX)`
- **Tier Shifts & Reactivity:** 

---

## 12. Milestone Events

- *(Once-per-milestone eligibility is tracked in `GameState.achieved_milestones`; scripted cutscenes remain separate from gameplay docs.)*
- `TBD`

---

## 13. Scene and Asset References

*(Technical references kept separate from narrative biography.)*

- **Profile Resource:** 
- **SpriteFrames Resource:** 
- **Sprite Art Folder:** 
- **Dialogue JSON:** 
- **Schedule Anchors:** 

---

## 14. Gameplay and Technical Integration

- **Core Systems Used:** 
- **Interaction Prompt:** 
- **Special Rules / Edge Cases:** 

---

## 15. Implementation Status

- **Current Status:** `DESIGNED` | `IN PREPARATION` | `IMPLEMENTED` | `TESTING` | `VERIFIED`
- **Verification Notes:** 

---

## 16. Open Questions and Unresolved Decisions

1. `TBD`

