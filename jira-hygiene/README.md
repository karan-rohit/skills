# jira-hygiene

Keeps JIRA tickets and epics readable for anyone: description reflects the problem and the
approach, the Smart Checklist is the definition of done, and comments record what happened and
why.

## Use it when

You say "update the JIRA", "comment on ERA-123", "move it to Code Review", or the
`era-airavata-coding-agent` hits a JIRA checkpoint. Explicit invocation only.

## Behaviour

- **Must** use `writing-skill` on every description and comment draft.
- Reads the issue first and never drops other people's text.
- Drafts updates from templates in JIRA wiki markup.
- Shows the exact content and command for every write, numbered, and waits for approval.
- Default transport: `~/agents/era-airavata-coding-agent/scripts/jira.sh` with
  `JIRA_PERSONAL_TOKEN` from `~/.bashrc` (loaded automatically). Atlassian MCP only if already
  usable — never stalls on MCP auth. Write commands require an explicit `--approved` flag.
- **Blocks links:** `jira.sh link BLOCKER BLOCKED Blocks` (blocker first). Always re-read with
  `get` so the blocked ticket shows `is blocked by`. Do not guess MCP inward/outward for Blocks.
- Closes superseded tickets as Won't Do with a reason. Never deletes tickets.

## Smart Checklist

`jira.sh discover <KEY>` looks for an editable checklist text field. If none exists, the skill
hands the checklist text to you to paste.

## Needs

`JIRA_PERSONAL_TOKEN` (or a working Atlassian MCP), `python3`, `curl`.
