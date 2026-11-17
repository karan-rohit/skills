# review-bugbot

Bug/correctness review of the **local git diff**.

## How to invoke

- `/review-bugbot`
- `Run bugbot on this branch`
- Via `/review` → choose bugbot

## Auto-invocation

**Possible** via description matching (no `disable-model-invocation`) when you ask for bugbot / bug review of the diff.

## Behavior

1. If Cursor `bugbot` subagent exists → launch it with the fixed prompt shape.
2. Else (VS Code / other) → in-place bug review with the same output table.
3. Prints findings table; does **not** auto-fix.

## Output

`Bugbot found no bugs` or a Severity | Location | Finding table.
