# Negeri Kelabu — Development Roadmap

**Document Status:** Proposed Staged Sequence (`PLANNED`)  
**Governance Rule:** Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §3 and §14, this roadmap is a **planning guide only**—not authorization to begin implementation. Each stage requires inspection, proposal, and approval before execution.

---

## Stage 1 — Project Audit & Recovery
**Goal:** Establish a verified technical baseline and resolve existing prototype anomalies without discarding reusable work.
- Connect Godot 4.7 executable + live editor bridge in Godot MCP and verify current `world.tscn` runtime output.
- Audit existing prototype scenes/scripts (`player`, `NPC1`, `apple_tree`, `dialogue`, `inventory`, `static_body_2d`).
- Propose controlled cleanup (e.g., removing duplicate `static_body_2d.*`, fixing inverted `player`/`NPC1` sprite references, deciding on `TileMap` vs `TileMapLayer`, fixing `inventoy_item.gd` naming).
- Finalize unresolved GDD baseline decisions (currency, calendar scale, district list, remaining sleep cycle values).

## Stage 2 — Core Architecture
**Goal:** Build the minimal foundational infrastructure in Godot 4.7 before scaling features.
- Approve and implement core event/signal bus, game state container, and save/load schema design.
- Establish scene-transition framework (town districts ↔ building interiors).
- Establish data-driven resource patterns (`Resource` / JSON schemas) per [`GAME_ARCHITECTURE.md`](../technical/GAME_ARCHITECTURE.md).

## Stage 3 — Basic Playable Character & World
**Goal:** Deliver clean player control and a properly configured starter district.
- Standardize player scene, camera, collision layers, and consistent pixel-art sprite scaling.
- Build the first district blockout with modular `TileMapLayer` / district scene structure and building entrances.
- Add basic HUD shell and pause/menu flow.

## Stage 4 — Time & Calendar
**Goal:** Implement the world heartbeat that drives schedules, bills, and sleep.
- Implement in-game clock, day phases (Morning, Afternoon, Evening, Night), and calendar progression.
- Implement normal sleep cycle (<23:00 cutoff, pass-out handling) and day-rollover hooks.
- (Later within or adjacent to Stage 4/7) Implement hospital night-cycle service (10:00–15:00) and night window rules.

## Stage 5 — NPC & Interaction
**Goal:** Replace placeholder wandering with structured town life.
- Unified interaction prompt system (`Area2D` / raycast interaction rather than ad-hoc key checks).
- Upgrade dialogue system to support both automatic and interactive choice-based dialogue.
- Implement Ambient NPCs (density-capped, 2–3 generic lines) and Living NPCs (roster, schedules, state triggers).

## Stage 6 — Inventory & Items
**Goal:** Make items functional across foraging, shopping, eating, and gifting.
- Upgrade `Inv` / `InvItem` resources (item categories: food, gift, key item, clothing, material; stack counts; metadata).
- Connect `Inv_UI` dynamically to player inventory, add pickup/consume/equip/gift actions.

## Stage 7 — Survival Needs
**Goal:** Introduce the core daily survival loop.
- Implement Health, Stamina, and Hunger stats with HUD feedback.
- Implement hunger drain, starvation HP loss, overexertion HP loss, clinic/doctor full healing, and sleep recovery rules.
- Implement basic eating and Automatic Breakfast prerequisites (fridge + instant food).

## Stage 8 — Job & Minigame Framework
**Goal:** Establish Negeri Kelabu's signature active-work gameplay.
- Build a reusable job-shift & minigame runner (shift start → real-time minigame → time jump → performance evaluation).
- Implement 1–2 starter legal jobs (e.g., factory worker or waiter/chef) plus outfit/attribute gate hooks.
- Implement hiring, warnings, pay deductions, and firing consequences.

## Stage 9 — Economy
**Goal:** Connect work, living costs, and early-game debt pressure.
- Implement fictional currency wallet, shops (food, outfits, clinic), and living expenses (*kontrakan* rent).
- Implement the Main Debt System (monthly installments, interest, 1-grace-delay consequence event, Game Over on repeated default).
- Implement event-driven inflation triggers via calendar/world events.

## Stage 10 — Relationships & Events
**Goal:** Deepen the social simulation and event-driven town narrative.
- Implement Living NPC relationship tiers, daily gifting limits, gift preferences, and relationship-triggered events.
- Implement the delayed Family Letter/Event system.
- Implement world-state triggers (scheduled & player-triggered permanent town changes) and persistent career consequences.

## Stage 11 — Additional Systems & Content
**Goal:** Expand mid/late-game depth after the core loop is stable and playtested.
- Prologue sequence and name-entry onboarding.
- Additional districts (e.g., Slum District, night venues) and illegal job tracks.
- Character attribute training (home vs. gym, intelligence, side activities like fishing/*nongkrong*).
- Home ownership, romance, marriage, post-marriage automatic breakfast, and post-debt challenges.
- Exploratory systems (investment system) and post-launch expansions (Missing Friend late-game arc).

