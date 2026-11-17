# goal

## What
Pursues one objective to full completion, across turns, then proves completion with a requirement-by-requirement evidence audit before declaring done.

## When invoke
Manually: `/goal <objective>`. `disable-model-invocation: true`.

## Auto-invoke cases
None automatic. Invoke when the user says "keep going until ... is done", "make sure X is fully finished", or hands over a multi-step outcome with explicit deliverables.

## Examples
- `/goal migrate all callers of OldClient to NewClient and get CI green`
- `/goal add pagination to the /users API with tests and docs`
- `/goal reduce the build time below 2 minutes (prove with timings)`

## Limits
- Cursor has native `CreateGoal` / `UpdateGoal` tools; elsewhere the goal is tracked in a checklist file (`.goal/<slug>.md`) or todo tool and persistence across turns depends on the conversation staying open.
- No deadline/budget support. "Every N minutes" belongs to `loop`.
- It can legitimately end blocked: it reports the blocker and keeps the goal open rather than faking completion.
