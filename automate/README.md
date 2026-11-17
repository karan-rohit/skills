# automate

## What
Walks a strict 8-stage funnel (gate -> intent -> trigger -> discovery -> tools -> instructions -> draft table -> handoff) to create a NEW Cursor Automation, then opens the Cursor Automations editor with the reviewed draft prefilled.

## When invoke
Manually, only when you want a **Cursor Automation** (a Cursor agent that runs on a schedule/event/webhook). `disable-model-invocation: true` because "automate" is ambiguous (GitHub Actions, cron, scripts) and must not be guessed.

## Auto-invoke cases
None automatic. Invoke it when the user says: "create a Cursor automation", "set up a scheduled Cursor agent", "open the Automations editor with this draft".

## Examples
- "/automate every weekday at 9am summarize new Sentry issues and post to Slack"
- "Create a Cursor automation that comments on every opened PR in org/repo with a review checklist"

## Limits
- Requires Cursor's Agents Window with the `cursor-app-control.open_automation` tool. If missing (VS Code, plain CLI, other agents), it stops with: "Please use this skill in the Cursor Agents Window..." and does nothing else.
- Creation only: cannot list/edit/delete existing automations.
- Does not guess repos, Slack channels, trigger keys, or MCP server names; unresolved values are deferred to the editor and listed.
- MCP actions require an authenticated, dashboard-eligible server (team/personal/plugin). Others are refused.
- Git-trigger wire details beyond the documented facts are deferred to the editor rather than guessed. If `~/.cursor/skills-cursor/automate/SKILL.md` exists it is the authoritative full spec.
- Not for GitHub Actions, CI pipelines, cron jobs, or scripts.
