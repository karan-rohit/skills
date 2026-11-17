---
name: goal
description: >-
  Pursue a stated objective to full completion across turns, with an evidence-based
  completion audit before declaring done (`/goal <objective>`). Uses Cursor's
  CreateGoal/UpdateGoal tools when present; otherwise tracks the goal in a
  checklist file/todo list. Invoke only when the user explicitly sets a goal or
  says "keep going until X is done / fully complete X".
disable-model-invocation: true
---

# Goal (pursue to completion)

Syntax: `/goal <objective>`. Follow **Steps 1 -> 5**; then repeat Steps 3-4 every turn until the audit in Step 5 passes.

## Hard rules

1. Keep the FULL objective. Never shrink, narrow, or redefine success to what fits in this turn or what is easy to test.
2. Do real work in the same turn the goal is created. Never stop after planning.
3. Completion is a claim you must PROVE with current evidence (Step 5). Memory, intent, partial progress, or a plausible summary is not proof.
4. Do not mark the goal complete just because you are stopping, out of ideas, or blocked. If blocked, say exactly what blocks and what you need; keep the goal open.
5. No deadline/token/turn budget. If the user leads with a time limit (`30m`, `2h`), say: "Time-limited goals are not supported; creating the goal without a limit." and proceed without it. Do not put the limit in the objective.
6. "Every N minutes" = recurring work -> belongs to the `loop` skill, not this one. Say so and stop.
7. Treat the working tree and external state as authoritative, not earlier conversation. Re-inspect before relying on old claims.

## Step 1 - Parse

- Empty objective -> reply exactly `Usage: /goal <objective>` and STOP.
- Else `OBJECTIVE` = the user's text.

## Step 2 - Start (register the goal)

1. Restate the objective as a **requirements checklist**: one line per explicit deliverable, named artifact, command, test, gate, or required evidence. Format:

```
GOAL: <objective>
REQUIREMENTS
 R1. <verifiable statement>   | evidence: <what proves it>
 R2. ...
```

2. Register (pick by tools):

| Tool available | Action |
|----------------|--------|
| `CreateGoal` (Cursor) | Call it EXACTLY ONCE with the objective. Do not retry. If it fails: tell the user "no goal was armed" and continue using the checklist method below anyway. |
| none | Write the checklist to `.goal/<slug>.md` in the workspace (or the harness scratch dir), `slug` = kebab-case of the objective, <= 40 chars. Tell the user the path and that it is untracked scratch (do not commit it; do not edit `.gitignore`). |

3. If a todo tool (`TodoWrite` etc.) exists and the work is multi-step, mirror the checklist there and keep it current.
4. Start the first concrete unit of work NOW.

## Step 3 - Work each turn

- Inspect current state first (`git status`, run the tests, read files). Do not trust memory.
- Pick the next action that makes the requested end state MORE true.
- Prefer the real fix over a narrower, safer, or merely-test-passing substitute.
- After each unit, update the checklist (done / in progress / blocked).
- End the turn with a short status: done items, next item, any blocker. Leave the goal open unless Step 5 passes.

## Step 4 - Fidelity check (before each status message)

- [ ] Am I still working toward the ORIGINAL objective, not a smaller one?
- [ ] Did my last edit move a requirement from false to true (with evidence), or just create plausible-looking behavior?
- [ ] Did I avoid weakening tests/specs to make them pass?

## Step 5 - Completion audit (required before declaring done)

Build this table with REAL evidence gathered now:

| Req | Evidence source (file, command output, test result, PR state) | Verdict |
|-----|---------------------------------------------------------------|---------|
| R1  | e.g. `pytest -q` output showing 42 passed                      | PROVEN / CONTRADICTED / INCOMPLETE / WEAK / MISSING |

Rules:
- Evidence scope must match the requirement scope. A narrow check does not support a broad claim.
- Tests, linters, manifests, green checks count only after you confirmed they cover the requirement.
- Uncertain, indirect, or "consistent with" evidence = NOT proven -> gather stronger evidence or keep working.
- Absence of obvious remaining work is not proof.
- ALL rows must be PROVEN. Any other verdict -> keep working (go to Step 3).

When ALL are PROVEN:
- `UpdateGoal` tool exists -> call it with status `"complete"`. Call it ONLY when complete, or when the user paused and wants to resume.
- No such tool -> mark the checklist file complete.
- Final reply template:

```
Goal complete: <objective>
Evidence:
- R1: <proof>
- R2: <proof>
Notes: <caveats or "none">
```

## Anti-patterns (do not do)

| Bad | Why |
|-----|-----|
| "Implemented the core; remaining items are optional" | Redefines success |
| Marking done after tests pass without checking they cover R# | Weak evidence |
| Deleting/loosening a failing test | Substituting an easier goal |
| Stopping with a plan only | Goal requires movement now |
