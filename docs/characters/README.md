# Negeri Kelabu — Character Documentation System

This directory is the canonical character reference for **Negeri Kelabu**, separating **narrative identity & continuity** from **gameplay/technical implementation**.

For full system rules and implementation specifications, refer to:
- [`GOAL-017-AMBIENT-NPC-SYSTEM.md`](../development/features/GOAL-017-AMBIENT-NPC-SYSTEM.md) (`AmbientNPC` / *Warga* architecture & spawner rules)
- [`GOAL-018-LIVING-NPC-FOUNDATION.md`](../development/features/GOAL-018-LIVING-NPC-FOUNDATION.md) (`LivingNPC`, `NpcProfile`, `NpcScheduleEntry`, `NpcManager`)
- [`GOAL-019-SEMI-INTERACTIVE-DIALOGUE.md`](../development/features/GOAL-019-SEMI-INTERACTIVE-DIALOGUE.md) (Dialogue JSON schema & branching rules)
- [`GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md) (Friendship progression, demotion, daily gifting, Thread Indicator, and 3-tab `Inv_UI`)
- [`GAME_DESIGN_DOCUMENT.md`](../project/GAME_DESIGN_DOCUMENT.md) §4 (High-level NPC Tiers)

---

## 1. Directory Structure

```text
docs/characters/
├── README.md                 # This index, governance rules, and status roster
├── character_template.md     # Standard 16-section template for new character profiles
├── living_npcs/              # Individual profiles for persistent named LivingNPCs
│   ├── syera.md
│   ├── bu_sari.md
│   └── raka.md
└── ambient_npcs/             # Documentation for unnamed town passerby variants (Warga)
    └── warga.md
```

---

## 2. Governance & Authoring Rules

1. **Template Consistency:** Every named `LivingNPC` must have an individual Markdown file under [`living_npcs/`](living_npcs/) using [`character_template.md`](character_template.md).
2. **No Invented Canon:** Record only approved character decisions or facts verified directly in project assets, dialogue JSONs, resources, and design records. Mark unknown or undecided details explicitly as **`TBD`**.
3. **Approved vs. Proposed:** Clearly distinguish confirmed/implemented character details from future or pending proposals.
4. **Narrative Separation:** Keep individual character stories and relationship arcs separate from Negeri Kelabu's main town mystery unless explicitly approved.
5. **No Spec Duplication:** Reference [`GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md`](../development/features/GOAL-020C-FRIENDSHIP-GIFTING-AND-UI.md) and sibling feature docs rather than duplicating full state-machine algorithms inside every profile.
6. **Narrative vs. Technical Boundary:** Keep personal biography, appearance, and personality cleanly separated from scene paths, anchor IDs, resources, and Godot integration.

---

## 3. Character Status Definitions

| Status | Meaning |
|---|---|
| **`DESIGNED`** | Approved character concept documented; sprites, resources, and in-game setup not started. |
| **`IN PREPARATION`** | Sprite sheets, resources, or dialogue drafts actively in production prior to gameplay integration. |
| **`IMPLEMENTED`** | Profile, sprites, schedule, and dialogue integrated into the project; formal review pending. |
| **`TESTING`** | Implemented and undergoing live/automated QA review; awaiting owner verification approval. |
| **`VERIFIED`** | Owner-reviewed and verified in-game; personal future story arcs (`TBD`) remain clearly flagged. |

---

## 4. Current Character Roster

### Living NPCs (`living_npcs/`)

| Character | ID | Role | Romance-Capable | Status | Open Narrative Items (`TBD`) | Profile |
|---|---|---|---:|---|---|---|
| **Syera** | `&"syera"` | Café Waitress & Occasional Barista | Yes | **`VERIFIED`** | Family names, Café district interior, milestone cutscenes | [`living_npcs/syera.md`](living_npcs/syera.md) |
| **Bu Sari** | `&"bu_sari"` | Pemilik *Warung Kelabu* | No | **`VERIFIED`** | Age, family background, full personality & milestone events | [`living_npcs/bu_sari.md`](living_npcs/bu_sari.md) |
| **Raka** | `&"raka"` | *Tetangga Kos* & *Pekerja Restoran* | No | **`VERIFIED`** | Age, family background, full personality & milestone events | [`living_npcs/raka.md`](living_npcs/raka.md) |

### Ambient NPCs (`ambient_npcs/`)

| Group | Speaker Name | Variants | Romance / Friendship | Status | Document |
|---|---|---|---:|---|---|
| **Warga (Ambient Passersby)** | `Warga` | `variant_01`, `variant_02`, `variant_03` | Excluded (`+0`, no Friendship/gifting) | **`VERIFIED`** | [`ambient_npcs/warga.md`](ambient_npcs/warga.md) |

