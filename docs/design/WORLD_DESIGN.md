# Negeri Kelabu — World Design

**Document Status:** Active Design Guidelines  
**Primary Source:** [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md) §9, §11, §14

---

## 1. Town Setting (`CONFIRMED`)

Negeri Kelabu is set in a fictional small-to-medium Indonesian developing town inspired by **Padalarang**, **Cimahi**, and the Greater Bandung area. It is neither an idyllic agricultural village nor a polished metropolis—it is a working town with factories, street commerce, *kontrakan* housing, public services, and marginalized quarters.

---

## 2. District Structure

### 2.1 District Definitions & Open Conflict

`PROJECT_CONTEXT.md` describes districts in two places with slight differences that require owner confirmation:

| Source Section | Districts Listed | Notes / Focus |
| --- | --- | --- |
| **§9.2 Initial Districts** | 1. Food & Street Vendor District<br>2. Industrial District<br>3. Residential District<br>4. Slum District | Focuses on warung/street food hub, factories, housing/kontrakan, and slum/illegal zone. |
| **§14.2 District Atmosphere** | 1. Industrial & Commercial District<br>2. Residential District<br>3. City Park<br>4. Slum District | Combines Industrial & Commercial, adds City Park, omits separate Food & Street Vendor name. |

**Status:** Modular district structure is `CONFIRMED`; exact canonical list of initial districts (4 vs. 5, or whether Food & Street Vendor is part of Commercial) is `UNDECIDED` pending owner clarification.

### 2.2 Intended District Roles
- **Food / Commercial Area (`CONFIRMED` concept):** Street food stalls (*warung*, *jajanan*), shops, restaurants, high pedestrian/evening activity.
- **Industrial Area (`CONFIRMED` concept):** Factories, industrial workplaces, worker commute peaks in morning/evening.
- **Residential Area (`CONFIRMED` concept):** Housing complexes, NPC homes, *kontrakan* rentals, calmer neighborhood life.
- **Slum District (`CONFIRMED` concept):** Dense, darker lower-income area linked with crime and illegal work.
- **City Park (`PLANNED` / §14.2):** Green, open rest/recreation space.

---

## 3. Key Buildings & Facilities

Exact map placement is `UNDECIDED`, but the following facilities are required by confirmed or planned mechanics:

| Facility | Purpose | Design Status |
| --- | --- | --- |
| **Player Housing (*Kontrakan* / Owned House)** | Sleep, rest, fridge storage for Automatic Breakfast, home workout | `CONFIRMED` |
| **Hospital / Clinic** | Doctor full-Health healing (scaled cost); Night Cycle adjustment service (10:00–15:00) | `CONFIRMED` |
| **Workplaces (Factory, Restaurant, Offices, Shops)** | Shift start triggers and job minigame entry points | `CONFIRMED` (specific buildings `PLANNED`) |
| **Food Stalls / Warung / Grocery** | Meals to restore Hunger; instant food stock for Automatic Breakfast | `CONFIRMED` |
| **Clothing / Costume Store** | Purchasable outfits (including job-required attire) | `CONFIRMED` |
| **Gym / Training Venues** | Paid higher-efficiency Strength/Stamina & Intelligence training | `EXPLORATORY` |
| **Night-Only Venues & Illegal Contacts** | Accessible during the Night Cycle (especially Slum/Commercial areas) | `PLANNED` |

---

## 4. Region Connections & Modularity (`CONFIRMED`)

The world map must be **modular** so new districts can be added in future updates without rebuilding existing maps (`CONFIRMED`).

Each region/district must define structured metadata (`CONFIRMED` requirement):
- Region ID / identity
- Connections / portals to adjacent regions
- Unlock status & unlock conditions
- List of buildings & interior transitions
- Assigned Ambient NPCs, Living NPC schedules, and district activities
- Special / district-specific events

**Unlockable Areas (`CONFIRMED`):** Not all districts need to be open from Day 1; areas may remain locked until story, economic, or event triggers unlock them.

---

## 5. NPC Distribution & Daily Rhythm (`CONFIRMED`)

- **Ambient NPCs:** Distributed with per-district density limits so locations feel alive without crowding pathing or visuals.
- **Time-of-Day Rhythm:**
  - **Morning:** Workers commute, shops open, town wakes up.
  - **Afternoon:** Industrial and commercial districts peak.
  - **Evening:** Workers return home, street food/*jajanan* areas grow lively.
  - **Night:** Most shops close; *warung*, night spots, and night-cycle activities take over.

---

## 6. Event-Driven World Changes (`CONFIRMED`)

Negeri Kelabu uses a **semi-dynamic world**, not an unguided sandbox simulation:
- Permanent world changes (e.g., factory closing, new factory owner, shop changing hands, new restaurant opening, NPC relocating, price/inflation shifts) may **only** occur via:
  1. **Player-triggered events**, or
  2. **Scheduled time-triggered events**.
- Randomization may vary details inside controlled events, never cause un-triggered permanent state shifts.
- Guiding principle: **"The world may surprise the player, but must never surprise the developer."**

---

## 7. Current Repository World State (Inspected)

Only a single sandbox map exists at [`scenes/world.tscn`](../../scenes/world.tscn) containing a `TileMap`, `player`, `NPC1`, and `apple_tree`. No district metadata, portal transitions, buildings, or interior scenes exist yet.

