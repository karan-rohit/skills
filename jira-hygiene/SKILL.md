---
name: jira-hygiene
description: >-
  Keeps an ERA JIRA ticket or epic readable and current: reads issues, drafts description,
  Smart Checklist and comment updates in JIRA wiki markup, transitions status, links and creates
  related tickets, and closes superseded tickets as Won't Do. Every write is previewed and
  approved first. Default transport is jira.sh with JIRA_PERSONAL_TOKEN from ~/.bashrc; Atlassian
  MCP only if already usable (never stall on mcp_auth). Use when asked to update, comment on,
  transition or clean up a JIRA ticket.
disable-model-invocation: true
---

# JIRA hygiene

**Must** read and apply `~/skills/writing-skill/SKILL.md` on every peer-facing draft (editing procedure) **before** preview or publish. Format/audience guides below still apply; this skill governs how the prose reads.

Writing rules and markup: `~/agents/era-airavata-coding-agent/standards/jira-writing.md`.
Templates: `~/agents/era-airavata-coding-agent/templates/jira-description.md` and `jira-comment.md`.

```text
KEY=                       # ERA-12345
J=~/agents/era-airavata-coding-agent/scripts/jira.sh
```

## Step 1: Pick the transport (once per session)

Default: use `$J` for everything. It loads `JIRA_PERSONAL_TOKEN` from `~/.bashrc` when needed.

1. If Atlassian/JIRA MCP is **already authenticated** and works, you may use it for one read.
2. If MCP is missing, `needsAuth`, errors, or returns 401/403: use `$J` immediately. Do **not**
   call `mcp_auth` unless the human explicitly asks. Do not retry the MCP.
3. On `$J` 401/403: `source ~/.bashrc` and retry once, then ask the human to refresh
   `JIRA_PERSONAL_TOKEN`. Never use Glean as a substitute for live ticket content.
4. Full rules: `~/agents/era-airavata-coding-agent/standards/credentials.md`.

Write commands in `$J` refuse to run without a trailing `--approved` argument. Add it only after
the human approved the preview.

## Step 2: Read before writing

```bash
$J get $KEY            # summary, type, status, assignee, links, checklist, description
$J comments $KEY
$J transitions $KEY    # what status moves are possible now
```

Never drop text someone else wrote. Merge it into your proposal.

## Step 3: Draft

Before writing description or comment bodies, load
`~/skills/writing-skill/SKILL.md` and apply its editing procedure to the
draft. Do not show the preview until that pass is done.

| Update | How to draft |
|--------|--------------|
| Description | Fill `templates/jira-description.md` (Problem, Goal, Approach, Scope, References). Keep it high level. |
| Smart Checklist | One line per check: `- item` open, `+ item` done, `# Header` for groups. Concrete, verifiable items (tests, cluster verification, PRs merged, docs). |
| Comment | One topic. Shapes in `templates/jira-comment.md` (PR raised, dependency, related ticket, design change, blocker, findings, merged, re-partition). |
| Transition | Target status name from `$J transitions $KEY` (usual: `In Progress`, `Code Review`, `Resolved`). |
| New ticket | Project, type, summary, description (template), epic if any, link type to this ticket. |
| Close superseded | Resolution `Won't Do` (or `Duplicate`) with a comment saying why and where the work went. Never delete tickets. |

Write each text to a file (for example `/tmp/$KEY-comment.txt`) so the exact content can be
previewed and then sent unchanged.

## Step 4: Preview and approval

Show the exact content in full and the exact command for each action, numbered, then wait. Example:

````markdown
### Approval needed: JIRA updates for ERA-12345

| # | Action | Target |
|---|--------|--------|
| 1 | Add comment | ERA-12345 |
| 2 | Transition to Code Review | ERA-12345 |

**1. Comment**
```text
*PR raised:* [nutanix-era-airavata #29500|https://github.com/...] - Block deregister when networks remain.
Merge order: independent.
```
`jira.sh comment ERA-12345 /tmp/ERA-12345-comment.txt --approved`

**2. Transition**
`jira.sh transition ERA-12345 "Code Review" --approved`

Reply `approve`, `approve 1`, or tell me what to change.
````

## Step 5: Execute and verify

```bash
$J comment $KEY /tmp/$KEY-comment.txt --approved
$J set-description $KEY /tmp/$KEY-description.txt --approved
$J set-checklist $KEY /tmp/$KEY-checklist.txt --approved
$J transition $KEY "Code Review" --approved
$J link $KEY ERA-67890 "Relates" --approved
$J create ERA Task "<summary>" /tmp/new-desc.txt [<EPIC>] --approved
$J resolve ERA-11111 "Won't Do" "Closed" --approved
$J assign $KEY <username> --approved
```

Re-read with `$J get $KEY` to confirm. If the caller keeps metadata, log each change:
`log.sh $KEY links "jira | $KEY | <url> | <what changed>"`.

## Blocks / "blocked on" issue links (read before linking)

When the human says mark **A blocked on B** (A is blocked by B; B blocks A):

```bash
# Correct — blocker first, blocked second:
$J link BLOCKER BLOCKED "Blocks" --approved
# Example: ERA-72521 and ERA-72343 blocked on ENG-1002979
$J link ENG-1002979 ERA-72521 "Blocks" --approved
```

`$J link X Y "Blocks"` means **X blocks Y** (Y is blocked by X). Swapping the keys reverses the
dependency in the UI.

**Do not** create Blocks links via Atlassian MCP `jira_create_issue_link` using guessed
`inward_issue_key` / `outward_issue_key` mapping. That path has produced the reverse of intent on
`jira.nutanix.com`. Prefer `$J link`, then verify.

**Always verify** before finishing (do not trust create success alone):

```bash
$J get BLOCKED    # must show: is blocked by BLOCKER
$J get BLOCKER    # must show: blocks BLOCKED
# or:
$J search "issue in linkedIssues(BLOCKER, \"blocks\")"   # must list BLOCKED
```

If the verb is wrong, remove the link and recreate with the keys swapped, then verify again.

## Smart Checklist field

```bash
$J discover $KEY       # finds the editable checklist text field and the Epic Link field; saves ids
```

If no editable checklist field is found, the Smart Checklist app may keep its data elsewhere. Then
show the checklist text to the human and ask them to paste it into the ticket's Checklist panel
(the "paste fallback"). Record that it was handed over.

## Rules

- Every write needs approval. A standing approval (recorded in the agent's work-log for this
  session) covers only the action types it names.
- No references to the agent, the chat or internal metadata in JIRA text.
- No secrets, internal-only credentials or large raw logs.
