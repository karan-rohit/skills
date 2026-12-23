# pr-review-aleksander

Deep, evidence-backed PR / diff review (Aleksander style). Explains the change first, then reviews logic end-to-end with a verification ledger, skeptic pass, and ready-to-paste GitHub comments.

## Invoke

- Standalone: `/pr-review-aleksander` with a GitHub PR URL, branch, or diff.
- From **pr-review**: Step **6.2f** runs this skill in **findings-only** mode (same role as Bugbot — find issues, fold into the review artifact). See `../pr-review/aleksander-pass.md`.

Explicit invocation only (`disable-model-invocation: true`).

## Modes

| Mode | Output |
|------|--------|
| Standalone | Full chat report (`report-template.md`) + Appendix F comments |
| Findings-only | Severity / Location / Finding table for pr-review to fold |

## Companion files

`SKILL.md`, `report-template.md`, `appendix-a-logic.md` … `appendix-g-ndb.md`.

## Limits

- Default read-only on the reviewed repo.
- Does not post to GitHub (use `publish-pr-review` after pr-review, or paste comments manually).
- Never print secrets or tokens.
