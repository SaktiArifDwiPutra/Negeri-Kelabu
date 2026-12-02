# Negeri Kelabu — Feature-Based Goal Development Guidelines (`PROPOSED`)

**Document Status:** `PROPOSED` Workflow Standard (Aligned with [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md))  
**Core Principle:** **One Goal. One Feature. One Finished Result. Then Move Forward.**

---

## 1. Purpose

Negeri Kelabu uses a sequential **Feature-Based Goal Development System**. Instead of broad abstract milestones or sprawling multi-system refactors, development progresses one self-contained, playable, testable feature at a time.

---

## 2. The 10 Core Goal Rules

1. **One Goal = One Main Feature:** Every goal targets one clearly identifiable player-facing or foundational capability (e.g., *Camera Follow System*, *Object Interaction System*).
2. **Explicit Limited Scope:** Both *Scope* and *Out of Scope* must be defined before work starts.
3. **Usable Result:** Each goal must leave the game in a working, inspectable state—not half-wired code.
4. **Real Game Integration:** A feature is not done in an isolated test script alone; it must be integrated into the actual project scene flow.
5. **Tested Before Completion:** Runtime testing in Godot is mandatory before marking any goal complete.
6. **No Unrelated Work:** Do not fix, refactor, or build unrelated features during an active goal.
7. **Minimal Supporting Architecture Only:** Supporting technical scripts/autoloads/resources are allowed **only** when directly required to complete the active goal (and autoloads still require approval per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §6).
8. **Backlog Out-of-Scope Findings:** Bugs or improvement ideas discovered outside the active goal must be logged as backlog notes or future goals—never silently added to the current task.
9. **No Silent Scope Expansion:** If a goal proves larger than expected, stop and propose splitting it rather than expanding scope mid-work.
10. **Sequential Owner Approval:** Complete and review one goal before starting the next; the project owner approves every goal prior to implementation.

---

## 3. Goal Status & Feature Condition Labels

### Goal Execution Status
- `NOT STARTED` — Queued behind unfinished dependencies or awaiting prioritization.
- `READY TO START` — Dependencies satisfied; eligible for owner approval to begin.
- `BLOCKED` — Waiting on a missing prerequisite (e.g., unresolved `UNDECIDED` design value or unconfigured Godot runtime).
- `IN PROGRESS` — Approved and actively being implemented.
- `TESTING` — Implementation written; undergoing Godot runtime verification.
- `VERIFIED` — Tested, documented, and accepted by the project owner.

### Feature Condition Classification
- `READY` — Already works and satisfies intended design.
- `POLISH` — Exists and is worth keeping, needing visual or functional refinement.
- `REFACTOR` — Exists with value, but has structural or technical coupling issues.
- `REBUILD` — Must be replaced to fit the intended game architecture.
- `BUILD` — Does not exist yet and must be created.
- `REVIEW` — Insufficient evidence; requires owner or visual/runtime inspection.

---

## 4. One-Goal-at-a-Time Workflow

Aligned with [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §4:

1. **Select & Inspect (`Understand`):** Read the goal specification in [`DEVELOPMENT_ROADMAP.md`](DEVELOPMENT_ROADMAP.md) and inspect the exact scenes, scripts, and assets involved. Check `godot_status` and `git status`.
2. **Confirm Scope (`Propose`):** Present the concrete file list, task plan, and any needed `UNDECIDED` clarifications to the project owner. **Wait for explicit approval.**
3. **Implement Strictly In-Scope (`Implement`):** Build only what the approved goal specifies. Follow [`../technical/CODING_STANDARDS.md`](../technical/CODING_STANDARDS.md).
4. **Test in Godot (`Test`):** Run the game via `godot_run_start` (or approved editor run), verify `godot_run_output` for errors, and validate all Acceptance Criteria.
5. **Document (`Document`):** Create/update the goal's feature record under `docs/development/features/` and add an entry to [`../development/CHANGELOG.md`](../development/CHANGELOG.md).
6. **Review & Complete (`Report`):** Present implementation summary, test results, known limitations, and recording evidence (if applicable) for owner approval.
7. **Commit (`Commit`):** Stage and commit only after owner review and approval.

---

## 5. Goal Completion Checklist (Definition of Done)

A goal may be marked complete **only** when all 7 conditions hold:
- [ ] Feature behaves as intended in the running game.
- [ ] Integrated into the actual project scenes/flow.
- [ ] All Acceptance Criteria in [`DEVELOPMENT_ROADMAP.md`](DEVELOPMENT_ROADMAP.md) are met.
- [ ] Tested in Godot with no unresolved critical errors.
- [ ] Known limitations and any out-of-scope follow-ups are documented.
- [ ] Feature log created under `docs/development/features/` and [`../development/CHANGELOG.md`](../development/CHANGELOG.md) updated.
- [ ] Project owner has reviewed and approved the completed result.

---

## 6. Feature Documentation Standard

Every completed goal must have a dedicated technical note under `docs/development/features/` named consistently:

`docs/development/features/GOAL-XXX-FEATURE-NAME.md` (e.g., `GOAL-001-MC-CHARACTER-REFINEMENT.md`)

Required sections:
- Goal Objective
- Implementation Summary
- Files Modified
- Technical Decisions
- Testing Results
- Screenshots or Recording References (where available)
- Known Limitations
- Completion Status

---

## 7. OBS MCP Recording Expectations

Per [`../DEVELOPMENT_RULESET.md`](../DEVELOPMENT_RULESET.md) §11, OBS MCP is used to capture the real development journey—not only polished gameplay demos. When authorized by the project owner for an implementation session:
- Capture relevant **coding, debugging, Godot testing, and gameplay validation**.
- **Never** start or stop an OBS recording without explicit authorization.
- **Never** record credentials, API keys, `.env` files, or private information.
- **Never** claim footage exists without verifying the recording status/output.

