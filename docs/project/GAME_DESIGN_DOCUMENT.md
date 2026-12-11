# Negeri Kelabu — Game Design Document (GDD)

**Document Status:** Living Design Specification  
**Primary Source:** [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md)  
**Classification Legend:**
- `CONFIRMED` — Explicitly established by the project owner.
- `PLANNED` — Intended for development, but technical/numerical details are incomplete.
- `EXPLORATORY` — Example or idea that may change.
- `UNDECIDED` — No decision has been made yet.

> [!NOTE]
> Inclusion in this GDD describes the **intended game design**, not current implementation. See [`GAME_FEATURES.md`](GAME_FEATURES.md) for verified repository status.

---

## 1. Story & World Setting

### 1.1 Setting (`CONFIRMED`)
The game takes place in a fictional small-to-medium Indonesian developing town inspired by Padalarang, Cimahi, and the Greater Bandung area. It blends industrial zones, street commerce, residential complexes (*kompleks* and *kontrakan*), public parks, and poorer/slum areas.

### 1.2 Prologue (`CONFIRMED`)
- The Main Character (MC) originally lives in a rural village (*kampung*) with their family.
- A trusted friend borrows the MC's mobile phone; lacking digital literacy, the MC agrees.
- The friend abuses the MC's identity for **illegal online loans (*pinjol ilegal*)** (exploiting weak identity verification) and **online gambling (*judi online*)**, then disappears.
- To avoid burdening their family, the MC migrates to the city to work and repay the debt.
- The prologue is kept **brief**, transitioning quickly into city life (`CONFIRMED`).

### 1.3 Main Debt System (`CONFIRMED` structure / `UNDECIDED` numbers)
- **Role:** Primary early-game conflict (`CONFIRMED`).
- **Structure:** Monthly installments with interest over approximately **two in-game years** (`CONFIRMED`). Clearing all debt resolves the main early-game conflict (`CONFIRMED`).
- **Failure & Grace Rule (`CONFIRMED`):**
  - The player gets **one** late-payment grace opportunity.
  - First missed payment triggers a consequence event (e.g., cash seizure, item loss, or reputation drop), and unpaid balance rolls into the next month's obligation.
  - Subsequent payment failures can trigger **Game Over / bad ending**.
- **Recoverable Hardship Rule (`CONFIRMED`):** Running out of money, losing a job, or bad investments do **not** automatically trigger Game Over; players must still have a path to recover.
- **Exact Debt Amount, Interest Rate, & Grace Penalties:** `UNDECIDED`.

### 1.4 Long-Term Story (`CONFIRMED` direction / `EXPLORATORY` milestones)
- The game continues after debt clearance into a stabilization and growth phase: social life, career advancement, buying a house, romance, marriage, and starting a family (`CONFIRMED`).
- Reaching milestones (e.g., home ownership, marriage) can introduce new pressures rather than ending the game (`CONFIRMED`).
- `EXPLORATORY`: Post-marriage challenges such as job loss, household economic strain, and marital conflict.

### 1.5 Missing Friend — Future Story Expansion (`CONFIRMED` scope exclusion)
- In the base game, the friend appears **only in the prologue** and is not hunted down or resolved (`CONFIRMED`).
- `PLANNED` (Post-launch / Late-game expansion): The friend may return in a major story update once the player is settled (house, marriage), triggering a new late-game storyline.

---

## 2. Main Character (MC)

- **Identity (`CONFIRMED`):** Predefined physical appearance and base background/personality. Players enter a custom **character name** at game start; there is **no full character creator** (`CONFIRMED`).
- **Clothing & Costumes (`CONFIRMED`):** Outfits can be purchased with in-game currency and serve both cosmetic and functional roles (certain jobs require specific attire) (`CONFIRMED`).
- **Personality Expression (`CONFIRMED`):** Players express and shape MC's responses through interactive dialogue choices and gameplay decisions, while some dialogue remains automatic to preserve story pacing (`CONFIRMED`).

---

## 3. Family Events

- **Delayed Introduction (`CONFIRMED`):** The MC's family stays in the *kampung* and does not trigger routine events during the first few in-game months so the player can learn city life first (`CONFIRMED`).
- **Letters & Periodic Events (`PLANNED`):** After the initial months, letters from parents begin arriving (`CONFIRMED` concept). Events may include financial help requests, family problems, village news, and response choices with consequences (`EXPLORATORY` examples; exact event list `UNDECIDED`).

---

## 4. NPC Systems

Negeri Kelabu defines two distinct NPC tiers (`CONFIRMED`):

### 4.1 Ambient NPCs (`CONFIRMED`)
- Unnamed background townsfolk excluded from the character roster.
- ~2–3 generic dialogue variations; walk or stand in designated areas; no relationship tracking.
- Density must be controlled per area to avoid overcrowding.

### 4.2 Living NPCs (`CONFIRMED`)
- Named characters listed in the character roster with daily schedules, life progression, relationship levels, and context-sensitive dialogue (by location and relationship tier).
- **Relationship Progression (`CONFIRMED`):** Starts at *Stranger* and progresses through *Acquaintance*, *Close*, *Friend*, and higher tiers. Select female NPCs support romance and marriage (`CONFIRMED`; full romance candidate roster `UNDECIDED`).
- **Interaction & Gifting (`CONFIRMED`):** Relationship grows via interaction and gifting (max **1 gift per NPC per day**, with *Like / Neutral / Dislike* preferences). Stage transitions can trigger character events (`CONFIRMED`).
- **NPC Life Simulation Rule (`CONFIRMED`):** Permanent NPC life changes (moving homes, changing jobs, marrying) occur **only** via:
  1. Player-triggered events, or
  2. Scheduled time-triggered events.
  Random un-triggered permanent changes are prohibited (`CONFIRMED`).

---

## 5. Career & Job Systems

- **Career Freedom (`CONFIRMED`):** Players are not forced into one career track (`CONFIRMED`).
- **Candidate Professions (`EXPLORATORY` list):** Factory worker, office worker, chef, restaurant waiter, merchant/trader, food stall/shop owner, freelancer, entrepreneur, and illegal jobs.
- **Persistent Consequences (`CONFIRMED` concept):**
  - Legal jobs carry gameplay consequences (e.g., `EXPLORATORY` factory closure/layoffs after a year, or a *Zona Nyaman* / Comfort Zone debuff making industry switches harder after long tenure).
  - Illegal jobs carry both gameplay and narrative/social consequences: getting caught, reputation loss, criminal record, and NPC relationship fallout (`PLANNED`).

---

## 6. Job Minigames

Work is active gameplay rather than a skip button (`CONFIRMED`).

### 6.1 Standard Work Loop (`CONFIRMED`)
1. Player travels to workplace at shift start.
2. Shift begins and launches a profession-specific minigame lasting **a few real-time minutes**.
3. Upon completion, in-game time advances to shift end.
4. System evaluates performance and issues outcome: full pay, reduced pay, no pay, warning, or termination (`CONFIRMED`).

### 6.2 Minigame Concepts (`EXPLORATORY`)
- **Chef:** Cook to order, follow recipe steps, respect queue order, manage multiple concurrent orders.
- **Restaurant Waiter:** Take orders, route to kitchen, deliver to correct tables, prioritize by customer patience.
- **Illegal Jobs:** Theme-appropriate high-risk minigames designed within game rating boundaries (`PLANNED`).
- **Design Rule (`CONFIRMED`):** Each profession should have distinct gameplay—never reskin one generic minigame across all jobs.

---

## 7. Character Progression & Activities

- **Attributes & Training (`PLANNED` / `UNDECIDED` final list):** Attribute list is explicitly **not final** (`UNDECIDED`). Examples discussed (`EXPLORATORY`):
  - **Strength / Stamina Training:** Free home exercise (small gain, high time/energy cost) vs. paid gym (higher efficiency).
  - **Intelligence:** Studying and cognitive activities/facilities.
- **Side Activities (`EXPLORATORY`):** Fishing, hanging out (*nongkrong*), shopping, socializing, business growth, town exploration.

---

## 8. Economy & Inflation

- **Fictional Currency (`CONFIRMED`):** Uses a fictional currency rather than Rupiah to avoid unwieldy numbers and simplify balancing while preserving Indonesian purchasing-power proportions (`CONFIRMED`).
- **Currency Name, Symbol, & Scale (`CONFIRMED`):** **Receh (`RCH`)** with `150 RCH` starting cash and grounded *warung* prices (`15–35 RCH` per drink/meal).
- **Event-Driven Inflation (`CONFIRMED`):** Inflation does **not** tick randomly or automatically every day/month. Price changes occur only through calendar-scheduled or world events (e.g., staple food hikes, transport fare increases, rent hikes, raw material costs, municipal policies), and not all prices move simultaneously (`CONFIRMED`).
- **Investment System (`EXPLORATORY`):** Better devices/equipment could unlock investment options to counter inflation, carrying risk with no single guaranteed "solve-all" investment (`EXPLORATORY`; details `UNDECIDED`).

---

## 9. Time & Calendar

- **Daily Cycle (`CONFIRMED`):** Five phases (`Pagi` `05:00–10:59`, `Siang` `11:00–14:59`, `Sore` `15:00–18:59`, `Malam` `19:00–22:59`, `Tengah Malam` `23:00–04:59`) govern NPC schedules, shop hours, district traffic, and activity availability, pausing indoors.
- **Calendar Triggers (`CONFIRMED`):** Drives monthly debt installments, family events, inflation events, NPC events, story beats, and world changes.
- **Calendar Structure (`CONFIRMED`):** `30` days per month, `12` months per year (`360`-day year using Indonesian abbreviations `Jan–Des`, formatted `"1 Jan, Thn 1"`), advancing `10` in-game minutes per `7.0` real seconds outdoors.

---

## 10. Sleep Cycle System

A signature differentiating mechanic (`CONFIRMED` core rules / `UNDECIDED` balancing numbers):

### 10.1 Normal Sleep Cycle (`CONFIRMED`)
- Under normal conditions, the MC follows a daytime activity schedule.
- The MC must sleep **before 23:00**.
- If the MC remains awake beyond 23:00 without successfully accessing the Night Cycle, the MC faints and returns to the normal daytime cycle.
- Sleeping restores Stamina fully and Health partially.

### 10.2 Hospital Service & Probability Outcomes (`CONFIRMED` rules / `UNDECIDED` fee, stamina loss, & cooldown unit)
- The MC must physically visit the hospital to use a special sleep-schedule service available only between **10:00 and 15:00**.
- The service requires payment (exact price: `UNDECIDED`) and provides a chance to enter the Night Cycle.
- Once used, a **one-day cooldown** applies before the MC can use the service again (whether this cooldown is measured as a calendar day or another unit remains `UNDECIDED`).

Each service attempt produces exactly one of three outcomes (`CONFIRMED` initial design values; subject to future balancing; implementation details beyond these percentages are `UNDECIDED`):

| Outcome | Probability | Result |
| --- | ---: | --- |
| **Successful: Wake at 00:00** | **40%** | MC enters the Night Cycle at midnight (~5 hours of nighttime activity). |
| **Successful: Wake at 01:00** | **40%** | MC enters the Night Cycle at 01:00 (~4 hours of nighttime activity). |
| **Failed** | **20%** | MC fails to access the Night Cycle. |

### 10.3 Failed Service Consequences (`CONFIRMED`)
- The hospital service fee is **not** refunded.
- The MC experiences a significant **Stamina** reduction (exact reduction amount: `UNDECIDED`).
- The Night Cycle is **not** activated.
- The one-day cooldown still applies after the attempt.

### 10.4 Night Cycle Activity (`CONFIRMED`)
- Nighttime activity begins at **23:00** and ends at **05:00**, unlocking night jobs, venues, NPCs, and events.
- Waking at `00:00` yields approximately **5 hours** of nighttime activity; waking at `01:00` yields approximately **4 hours**.
- At **05:00**, the MC must sleep:
  - Sleeping at `05:00` wakes the MC at approximately **12:00** noon.
  - Failing to sleep by `05:00` causes the MC to faint and automatically return to the normal daytime cycle.
- Night mode is temporary; once returned to the normal daytime cycle, the pre-23:00 sleep rule applies again.

---

## 11. Health, Stamina, & Hunger

Three primary survival stats (`CONFIRMED`); hygiene is explicitly **excluded** (`CONFIRMED`).

| Stat | Drain Sources | Recovery | Failure / Penalty | Status |
| --- | --- | --- | --- | --- |
| **Health** | Hunger at 0, failed sleep service, risky jobs, poor job minigame performance, overexertion at 0 Stamina | Partial recovery via sleep; full recovery via paid doctor visit (cost scales with missing Health) | Reaching 0 Health consequence (hospitalization vs. Game Over) is `UNDECIDED` | `CONFIRMED` rules / `UNDECIDED` 0-HP |
| **Stamina** | Daily/work/training activities | Full recovery via sleep; partial via specific drinks | Running out does not directly cut Health; forcing stamina actions at 0 drains Health | `CONFIRMED` |
| **Hunger** | Passive daily depletion (~1 full bar per in-game day) | Eating only (**does not** recover from sleep) | At 0 Hunger, Health drains gradually | `CONFIRMED` |

### Automatic Breakfast System (`CONFIRMED` concept / `UNDECIDED` details)
- **Before Marriage (`CONFIRMED`):** Player can store instant food in a refrigerator (requires adequate *kontrakan* or owned house + fridge + stock) for automatic morning consumption.
- **After Marriage (`CONFIRMED`):** Spouse prepares breakfast automatically each morning, restoring Hunger at day start.
- **Food variety, ingredient stock, costs, and exceptions:** `UNDECIDED`.

---

## 12. Dialogue & Event System

- **Semi-Interactive Dialogue (`CONFIRMED`):**
  - *Interactive Dialogue:* Branching responses affecting relationships, quests, opportunities, and consequences.
  - *Automatic Dialogue:* Uninterrupted narrative/flavor exchanges without player prompts.
- **Event Triggers (`CONFIRMED`):** Player interaction, relationship level, calendar date, time of day, economic state, job status, story milestones, and custom flags.

---

## 13. World Exploration & Districts

Modular, expandable town built around distinct districts with controlled semi-dynamic changes. See [`WORLD_DESIGN.md`](../design/WORLD_DESIGN.md) for full details and the district-naming discrepancy between `PROJECT_CONTEXT.md` §9.2 and §14.2.

---

## 14. Visual Direction

2D top-down pixel art with chibi proportions blending classic life-sim warmth with realistic, muted developing-town grit. See [`ART_DIRECTION.md`](../design/ART_DIRECTION.md) for full guidelines.

---

## 15. Unresolved Design Questions & Conflicts

1. **District List Conflict (`PROJECT_CONTEXT.md` §9.2 vs §14.2):** §9.2 lists *Food & Street Vendor District*, *Industrial District*, *Residential District*, and *Slum District*; §14.2 lists *Industrial & Commercial District*, *Residential District*, *City Park*, and *Slum District*.
2. **Sleep Cycle Numerical Parameters (`UNDECIDED`):** Hospital service fee, exact failure Stamina reduction, exact probability implementation beyond the 40%/40%/20% distribution, exact definition/duration of the one-day cooldown, and whether failed sleep service incurs any Health penalty (note: `PROJECT_CONTEXT.md` §13.1 lists failed sleep service under Health drain sources, whereas §12.2 specifies Stamina reduction only).
3. **Currency Identity:** Name, symbol, starting money, debt principal, interest rate, and price baseline.
4. **Calendar Scale:** Days per month, months per year, and real-time seconds per in-game hour.
5. **Zero-Health & Fainting Penalties:** Exact penalties for fainting at 23:00/05:00 or hitting 0 Health.
6. **Character Attributes & Living NPC Roster:** Final attribute list, named NPCs, schedules, and marriage candidates.
7. **Target Platforms & Minimum Resolution:** Desktop vs mobile controls and UI scaling baseline.
