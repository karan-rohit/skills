# agent-metadata

Append-only audit trail and resume state for agent work on a JIRA ticket or epic, stored in
`~/agents-metadata/<KEY>/` (outside product repos, so it never lands in a PR).

## Use it when

Starting or resuming work on a ticket, logging steps, or checking that every commit and GitHub
comment is recorded. The `era-airavata-coding-agent` uses it in every phase.

## What you get

| File | Holds |
|------|-------|
| `README.md` | Scope, objective, dependencies, current state, how to resume |
| `plan.md` | Original plan + append-only revisions |
| `decisions.md` | Decisions, alternatives, trade-offs, owner |
| `work-log.md` | Phase transitions (`STATE:`), steps, approvals, blockers |
| `test-summary.md` | Commands, environment, images, endpoints, log excerpts, results, reruns |
| `links.md` | Every branch, commit, PR, GitHub comment, JIRA change, artifact |

Epics also get `tickets/<KEY>/` folders.

## Scripts

In `~/agents/era-airavata-coding-agent/scripts/`: `init-metadata.sh` (create-if-missing only),
`log.sh` (append), `state.sh` (derived state + mismatches), `audit-links.sh` (missing links).
