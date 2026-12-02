# Negeri Kelabu — Coding Standards

**Document Status:** Active Technical Standards (`CONFIRMED` governance baseline)  
**Engine:** Godot 4.7 | **Language:** GDScript 2.0  
**Authority:** [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §5–6 | [`../../AGENTS.md`](../../AGENTS.md)

---

## 1. Godot 4.7 & GDScript 2.0 Baseline

- Always use **Godot 4.x APIs and GDScript 2.0 syntax**—never Godot 3 patterns:
  - Use `@export`, `@export_file`, `@onready` (not `export` / `onready`).
  - Use `await signal_or_coroutine` (not `yield`).
  - Use `signal_name.connect(callable)` and `signal_name.emit(...)` (not string-based `connect("...", ...)`).
  - Use `super()` / `super._ready()` where subclassing.
  - Prefer `TileMapLayer` over deprecated `TileMap` for new or refactored maps.
- Use static typing for public APIs, exports, function signatures, and typed arrays (`Array[ItemData]`) where it improves safety and editor autocomplete.

---

## 2. Naming & File Organization Conventions

| Element | Convention | Example |
| --- | --- | --- |
| Folders & files (`.gd`, `.tscn`, `.tres`) | `snake_case` | `player.gd`, `apple_tree.tscn`, `npc_profile.gd` |
| Classes (`class_name`) & Node names | `PascalCase` | `class_name InvItem`, `AnimatedSprite2D` |
| Variables, functions, signals | `snake_case` | `current_stamina`, `apply_hunger_tick()`, `health_changed` |
| Constants & Enum names | `SCREAMING_SNAKE_CASE` | `const MAX_STAMINA := 100`, `enum DayPhase { MORNING, AFTERNOON }` |
| Private/internal helpers (optional) | `_leading_underscore` | `func _update_animation() -> void:` |

- Keep scripts in `scripts/` (or co-located cleanly with self-contained feature modules like `inventory/` / `dialogues/`), **not** mixed inconsistently with `.tscn` files in `scenes/`.
- Keep `*.uid` and `*.import` files next to their assets/scripts whenever moving files (`AGENTS.md`).
- **Known Existing Naming Debt (Do Not Fix Without Approval):** `inventory/inventoy_item.gd` (typo), `scenes/NPC1.tscn` / `scripts/NPC1.gd` (uppercase), `dialogues/dialogueNPC.gd` (mixed case), and `scenes/npc_dialogue.gd` / `scenes/static_body_2d.gd` (scripts inside `scenes/`).

---

## 3. Modularity & Separation of Concerns

- **Separate gameplay logic from UI logic:** Gameplay state (inventory data, survival stats, debt calculations) must live in data/domain scripts, while UI scripts only display state and forward user intent via signals or explicit controller calls.
- **Avoid hardcoded data & magic strings:** Put item definitions, NPC profiles, job metadata, and dialogue lines in `.tres` resources or JSON data files rather than embedding balance numbers or story text inside logic scripts.
- **Avoid fragile node lookups:**
  - Do **not** couple scripts via `get_parent().get_node(...)`, `body.name == "player"`, or dummy marker methods like `func player(): pass`.
  - Use collision layers/masks, typed `is Player` checks, groups, or exported node references/components.
- **Signal up, call down:** Parent coordinators connect to child signals; children should not reach up and mutate sibling/parent internals directly.
- **Keep scripts focused:** Split oversized scripts into cohesive, single-responsibility scripts or child nodes.

---

## 4. Autoload & Dependency Discipline

Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §6, **before** adding any new manager, singleton, or autoload:
1. Document why it is necessary.
2. Define its exact responsibilities.
3. Map its dependencies.
4. Obtain explicit developer approval.

Keep dependencies unidirectional where possible so unrelated systems (e.g., foraging, fishing, and debt) do not directly depend on each other's internals.

---

## 5. Simplicity & Anti-Overengineering

- **Do not introduce abstractions solely for the sake of abstraction.** Write straightforward GDScript tailored to the actual feature scope.
- **Use Godot's built-in features first** (`Resource`, `Area2D`, `Timer`, `AnimationPlayer`, `TileMapLayer`, `ConfigFile` / `JSON`, signals) before considering external addons or custom frameworks.
- **Preserve working code** unless there is a clear technical justification and approval to refactor.

---

## 6. Defensive Coding & Runtime Verification

- Validate file reads, JSON parsing (`JSON.parse_string()` can return `null`), dictionary keys, and nullable node/resource references before indexing.
- Clamp survival stats, currency, and index bounds safely.
- Comment non-obvious *why* decisions and complex state transitions concisely.
- Never assume a feature works by reading code alone—verify runtime behavior with Godot (`godot_run_start` + `godot_run_output`) per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §10 & §12.

