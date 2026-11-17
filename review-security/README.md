# review-security

Security review of the **local git diff**.

## How to invoke

- `/review-security`
- `Security review my changes`
- Via `/review` → choose security

## Auto-invocation

**Possible** via description matching when you ask for a security review of the diff.

## Behavior

1. If Cursor `security-review` subagent exists → launch it.
2. Else → in-place security review (injection, authz, secrets, etc.).
3. Redacts live secrets; does **not** auto-fix.

## Output

`Security review found no issues` or Severity | Location | Finding table.
