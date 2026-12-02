# Negeri Kelabu — Art Direction

**Document Status:** Active Design Guidelines  
**Primary Sources:** [`../PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md) §14 | [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §7  
**Render Configuration:** `default_texture_filter=0` (Nearest), `canvas_items` stretch, `3.5` scale (`project.godot`)

---

## 1. Core Visual Identity

- **Medium & Perspective (`CONFIRMED`):** 2D top-down pixel art with a consistent perspective across characters, buildings, props, and terrain.
- **Tonal Balance (`CONFIRMED`):** Blends the warmth and nostalgia of classic life simulations with a muted, grounded, realistic developing-town aesthetic.
  - Must **not** look overly bright, saturated, or childish across the whole world (`CONFIRMED`).
  - Must **not** be uniformly dark and grim everywhere (`CONFIRMED`).
- **Cultural Grounding (`CONFIRMED`):** Recognizable Indonesian developing-town architecture, street vendors (*warung*, *jajanan*), industrial zones, *kontrakan*, and everyday local objects inspired by Padalarang, Cimahi, and suburban Bandung.

---

## 2. Character Style

- **Proportions (`CONFIRMED`):** Chibi pixel-art character style.
- **Main Character (`CONFIRMED`):** Fixed physical appearance (no character creator); visual variety comes from purchasable clothing/costumes, some of which are job prerequisites.
- **Animation & Directions (`CONFIRMED` direction / `UNDECIDED` exact frame spec):** Top-down 4-directional movement (idle and walk at minimum).
- **Current Repository Baseline & Anomalies (Inspected):**
  - [`scenes/player.tscn`](../../scenes/player.tscn) currently loads frames from `arts/characters/NPC/animations/` (Idle 4-frame, Walk 6-frame, 4 directions) scaled to `(0.5496, 0.5157)`.
  - [`scenes/NPC1.tscn`](../../scenes/NPC1.tscn) currently loads sprite sheets from `arts/characters/player/Unarmed_*_with_shadow.png` (64x64 grid) scaled to `(0.8983, 0.9098)`.
  - Standardized character canvas size and pixel-to-world scale are `UNDECIDED` and must be locked during Stage 1 Audit before producing final character assets.

---

## 3. Environmental Style & Palette Direction

- **Palette Direction (`CONFIRMED` philosophy / `UNDECIDED` hex palette):** Cohesive color palettes that support each district's mood without jarring saturation clashes.
- **Atmosphere Layers (`CONFIRMED`):** Every area's mood should be reinforced consistently through palette, lighting, props/decorations, architecture, NPC presence, active routines, and ambient audio.
- **Current Environment Assets (Inspected):**
  - `arts/environment/SIMPLE CITY 32X32.png` (32x32 tileset)
  - `arts/environment/niru rumah1 v2.png` (configured in `world.tscn` at `37x37` tile region)
  - `arts/environment/survivalgame-appletree.png`, `apple-icon.png` (generic prototype assets)

---

## 4. District-Specific Atmospheres (`CONFIRMED` qualitatively)

| District (per `PROJECT_CONTEXT.md` §14.2) | Visual & Atmospheric Direction |
| --- | --- |
| **Industrial & Commercial District** | Warm yet muted/dull colors, dense layout, busy crowd/activity, exhausting and hurried atmosphere. |
| **Residential District** | Cooler and calmer tones, abundant trees, warm lighting, grounded everyday neighborhood feel. |
| **City Park** | Green, open/spacious, calming—serving as a visual and emotional breather from town bustle. |
| **Slum District** | Dark, muted, cramped/dense, noticeably bleaker atmosphere reflecting crime and economic hardship. |

> [!WARNING]
> **District Naming Discrepancy:** `PROJECT_CONTEXT.md` §9.2 lists *Food & Street Vendor District*, *Industrial District*, *Residential District*, and *Slum District*, whereas §14.2 lists *Industrial & Commercial District*, *Residential District*, *City Park*, and *Slum District*. Visual asset production for districts must wait until the canonical district list is confirmed.

---

## 5. Asset Consistency & Governance Requirements

Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §7, AI agents must **never** arbitrarily alter:
1. Character proportions
2. Tile dimensions (canonical tile size—likely 32x32 or 16x16—must be `CONFIRMED` before production; current `world.tscn` mixes 32x32 and 37x37)
3. Sprite scale (avoid arbitrary non-integer node scaling on pixel art)
4. Color palette
5. Perspective
6. Animation style
7. Established Indonesian town visual identity

**Workflow Rules (`CONFIRMED`):**
- AI-generated assets must be reviewed before integration.
- Propose an asset specification and get approval before generating batches.
- Never overwrite original user-created artwork without explicit permission.

