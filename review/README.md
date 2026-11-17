# review

Router skill: asks **bugbot** vs **security**, then runs that sibling skill once.

## How to invoke

- `/review`
- `Review my local changes` (then choose bugbot or security)

## Auto-invocation

**Not auto-invoked** (`disable-model-invocation: true`). Call by name / slash command.

## When not to use

- Structured GitHub PR review → `pr-review`
- Publishing review comments → `publish-pr-review`
