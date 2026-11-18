---
name: agent-metadata
description: >-
  Creates and maintains an append-only audit trail for a JIRA ticket or epic under
  ~/agents-metadata/<KEY>/ (README, plan, decisions, work-log, test-summary, links, plus
  tickets/<KEY>/ for epics), derives the current work state from it, and checks that every commit
  and GitHub comment is logged. Use when starting, resuming, logging or auditing agent work on a
  ticket.
disable-model-invocation: true
---

# Agent metadata

Scripts live in `~/agents/era-airavata-coding-agent/scripts/` (call it `S`). Any agent may use
them; they only depend on `config.env` next to them.

## Layout

```text
~/agents-metadata/<KEY>/
  README.md  plan.md  decisions.md  work-log.md  test-summary.md  links.md
  test-artifacts/  self-review/
  tickets/<CHILD>/          # epics only
    README.md  plan.md  work-log.md  test-summary.md  links.md
```

## Hard rules

1. **Append-only.** Never rewrite, truncate, recreate or reorder these files. Corrections are new
   entries (`CORRECTION: ...`). Approved plans are never edited; append a revision.
2. Create files only with `init-metadata.sh` (it refuses to overwrite).
3. Add to files only with `log.sh` (it appends with a timestamp and actor).
4. Every commit, push, PR, GitHub comment, JIRA change, deploy and test artifact goes into
   `links.md` right after it happens.
5. Timestamps are IST (`2026-11-18T17:46+05:30`); set `AGENT_ACTOR` so entries name who acted.

## Commands

```bash
export AGENT_ACTOR="agent:<harness>/<model>"
S=~/agents/era-airavata-coding-agent/scripts

$S/init-metadata.sh ERA-123 ticket
$S/init-metadata.sh ERA-100 epic ERA-101 ERA-102

$S/log.sh ERA-123 work-log "Ran primus unit tests: pass"
$S/log.sh ERA-123 state CODING "Implementing count RPC"
$S/log.sh ERA-123 links "commit | nutanix-era-airavata | 1a2b3c4 | ERA-123: Add count RPC"
$S/log.sh ERA-123 plan - < /tmp/revision.md          # multi-line block from stdin
$S/log.sh ERA-100/tickets/ERA-101 work-log "..."      # epic child

$S/state.sh ERA-123            # derived state, branches, PRs, JIRA status, mismatches, next phase
$S/audit-links.sh ERA-123      # commits / GitHub comments missing from links.md
```

`log.sh` targets: `work-log`, `state`, `links`, `plan`, `decisions`, `test-summary`, `readme`.
`state` values: `INTAKE PLAN_DRAFT PLAN_APPROVED BRANCHED CODING SELF_REVIEW TEST_PENDING TESTED
PR_DRAFTED PR_RAISED IN_REVIEW DONE BLOCKED`.

## Line formats

- work-log: `- <ts> [<actor>] <event>`; special prefixes parsed by scripts: `STATE:`, `SESSION:`,
  `APPROVAL:`, `REJECTED:`, `RECONCILE:`, `CORRECTION:`, `SELF-REVIEW iteration`, `TEST run`.
- links: `- <ts> [<actor>] <type> | <repo or system> | <url, sha or ref> | <summary>`.

## Resuming

Run `state.sh <KEY>`, read README -> latest plan revision -> decisions -> work-log tail, resolve
any MISMATCHES with the human, then continue from the reported state.
