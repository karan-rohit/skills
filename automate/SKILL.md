---
name: automate
description: >-
  Create a new Cursor Automation (a Cursor Agent that runs on a trigger: schedule,
  GitHub/GitLab event, Slack, Linear, PagerDuty, Sentry, webhook) by walking
  strict stages and opening the Cursor Automations editor with a reviewed draft.
  Invoke ONLY when the user explicitly says "Cursor Automation" / "Cursor
  automations" or confirms that is the target. Cursor Agents Window only: if the
  Automations editor tool is missing it stops with a clear message. NOT for
  GitHub Actions, cron jobs, CI pipelines, or scripts.
disable-model-invocation: true
---

# Automate (Cursor Automations, staged)

This skill only PREPARES a NEW Cursor Automation draft and opens the editor. It never saves, lists, edits, or inspects existing automations.

Follow **Stages 0 -> 7 in order. Never skip a stage. Never reorder.** Do not proceed to the next stage until the current stage's exit condition is met.

## Hard rules

1. **Surface check.** "Automation" is ambiguous (GitHub Actions, cron, CI, scripts, dbt). Do NOT assume. Start only if the user said "Cursor Automation(s)" or confirmed it. If unclear, ask ONE short question: "Do you mean a Cursor Automation (a Cursor agent that runs on a trigger), or something else like GitHub Actions or a script?" Route to the named surface otherwise.
2. **Plain language to the user.** Never show tool names, MCP identifiers, proto/enum names, stage numbers, raw CLI output, or YAML/JSON. Say "the Slack channel", "open the editor with the draft".
3. **No fallbacks.** Never submit, paste a prefill URL, build a `cursor://` link, or use a browser. The ONLY finish path: draft table -> user approves -> user confirms readiness -> open the editor.
4. **Creation only.** Never list/get/inspect/update/search existing automations. If the user wants to change an existing one: tell them to edit it in the Automations UI, or offer to create a new replacement.
5. **Never invent.** No invented server names, repo names, channel IDs, trigger keys, enum values, schedules. If you cannot name a field fully, ask or defer it to the editor (and list it under "To finish in editor").
6. **Discover before you ask** (Stage 3), and only run scoped discovery (no account-wide repo sweeps).
7. **Repo file references.** Mention a file path/`@file` in the automation prompt only if BOTH: the automation runs in that same repo, AND the file is committed (tracked on the branch it will check out). Otherwise paraphrase.
8. **Do not use shell scripts or ad-hoc JSON-schema validators** to validate the draft. Use the checklist in Stage 6.

## Stage 0 - Gate: is the editor tool available? (BEFORE any questions)

Check silently (do not narrate). You need tool `open_automation` (namespace `cursor-app-control`).

| Result | Action |
|--------|--------|
| `cursor-app-control.open_automation` listed | Continue to Stage 1 |
| `cursor-app-control.open_resource` listed but not `open_automation` | Treat as NOT available (do not use `open_resource`) -> STOP message below |
| Neither (VS Code, plain CLI, other harness, cloud without it) | STOP message below |

STOP message (say exactly, then end; ask nothing else, do no drafting):

> Please use this skill in the Cursor Agents Window. The Automations editor handoff isn't available in this environment, so I can't create a Cursor Automation from here.

(Optional one extra line, only if helpful: you can still describe the automation you want, and I can write it up as plain text for you to enter at cursor.com/automations. Do not generate links or prefill URLs.)

Exit condition: `open_automation` is available.

## Stage 1 - Capture intent

Check the user's message for three items: (a) what kicks it off, (b) what should happen, (c) the outcome.

| Items present | Action |
|---------------|--------|
| 0 or 1 | Send this message and WAIT (plain chat, no multiple-choice widget): "Before we dive in, what do you want this automation to do? What kicks it off, what should happen, and what's the outcome? A sentence or two is plenty." |
| 2 | Ask only for the missing one, in one sentence |
| 3, or user said "walk me through it" | Skip this stage |

Do NOT run repo/integration discovery before this stage fires or is skipped.

Fill in internally: `TRIGGER_KIND`, `ACTION`, `OUTCOME`.

Exit condition: all three known.

## Stage 2 - Trigger

Map the user's intent to ONE row. Ask "When should this automation run?" only if not already clear.

| User intent | `TRIGGER_KEY` | Follow-up |
|-------------|---------------|-----------|
| On a schedule | `cron` | Need a cron expression (below) |
| GitHub/GitLab event | `git` | Which event (table below) + repo scope (Stage 3) |
| Slack message in channel | `slackTrigger` | Channels (Stage 3) |
| Slack reaction added | `slackReactionAdded` | channels + `emojiName` (no colons) |
| Slack channel created | `slackChannelCreated` | - |
| Linear event | `linear` | `issueCreated` / `statusChanged` / `endOfCycle` |
| PagerDuty incident | `pagerduty` | `incidentTriggered` / `incidentAcknowledged` / `incidentResolved` / `incidentAny` ; optional `serviceIds` |
| Sentry issue | `sentry` | `issueCreated` / `issueResolved` / `issueAssigned` / `issueArchived` / `issueUnresolved` / `issueAny` ; optional `projectIds` |
| Incoming HTTP webhook | `webhook` | `webhook: {}`; URL/auth appear after save (defer to editor) |
| Email received (Grok Bot only) | `emailReceived` | only if the user explicitly mentions Grok Bot inboxes |

**The trigger keys above are exhaustive.** Never invent or paraphrase (`slackReaction`, `slack`, `reactionAdded` are WRONG). Unknown keys are silently dropped and produce an unconfigurable card that blocks saving. Never emit an empty `{}` trigger (except `webhook`). Never prefill `cron: {}`.

Git events (labels for the user; internal meaning):

| User label | Meaning |
|------------|---------|
| Draft pull request opened | PR action `DRAFT_OPENED` |
| Pull request opened | `OPENED` |
| Code pushed to a pull request | `PUSHED` |
| Pull request merged | `MERGED` |
| Comment added on pull request | `COMMENTED` |
| Label change | label trigger |
| New push to branch | push trigger (repo + branch) |
| Checks completed | `ciCompleted` (repo scope) |

Known wire facts: enum names are full, e.g. `GIT_PULL_REQUEST_ACTION_OPENED`; PR scope lives on `git.pullRequest` (`repos` / `orgs`); use `ignoreDraftPrs` (not `ignoreDraftPr`); `workflow.gitConfig` holds `repo` + `branch` for NON-git triggers that need a checkout. If you cannot write a git trigger's JSON with confidence from these facts (or from `~/.cursor/skills-cursor/automate/SKILL.md` if present), do NOT guess keys: tell the user which trigger to pick in the editor and list it under "To finish in editor".

Cron rules:
- Cron stores ONE expression (5 fields), no separate timezone.
- Convert clean schedules into the cron trigger; never leave the schedule only in the prompt.
- If the user's local-time schedule cannot be encoded exactly, ask one more schedule question; never open a scheduled automation with no trigger.

| Phrase | Cron |
|--------|------|
| every hour | `0 * * * *` |
| daily at 9:00 | `0 9 * * *` |
| every Monday at 9:00 | `0 9 * * 1` |
| weekdays at 9:00 | `0 9 * * 1-5` |

Slack disambiguation: "react with X **to trigger**" = `slackReactionAdded` (`emojiName: "x"`, no colons). "react with X **when done / after success**" = completion reaction on `slackTrigger`: `slackCompletionReactionMode: SLACK_COMPLETION_REACTION_MODE_CUSTOM`, `slackCompletionReactionCustomEmoji: ":x:"` (with colons). Ask one question if ambiguous. Completion reactions are NOT supported on `slackReactionAdded`.

Exit condition: `TRIGGER_KEY` + specific event chosen (details may be deferred only per Stage 3 rules).

## Stage 3 - Scope discovery (find values instead of asking)

Run discovery for each integration the trigger or action involves. Use results to decide how to ask:

| Matches found | How to ask |
|---------------|-----------|
| 1 | Inline confirm ("Use `owner/repo`?") |
| 2 | Inline either/or |
| 3+ | Multiple-choice (if the tool exists) over the matches plus "Pick in the Automations editor"; else numbered list in text |
| 0 / discovery unavailable | Ask the user freeform OR offer "Pick in the Automations editor" |

Per integration:

| Integration | Discovery | Required before the draft |
|-------------|-----------|---------------------------|
| GitHub repo | `gh repo view --json defaultBranchRef,nameWithOwner` (current repo) or `gh repo view OWNER/REPO --json defaultBranchRef,nameWithOwner`; narrowed search `gh search repos "<nick> in:name" --json fullName,description --limit 10`; scoped `gh repo list <owner> --json nameWithOwner,description --limit 20` | PR triggers: repos/orgs. Push: repo + branch. CI: repo scope. Or explicitly deferred. |
| GitLab | `glab repo view` / scoped `glab repo list` | same |
| Slack | Slack MCP: list channels | Trigger channels resolved OR deferred to editor. Action channel resolved OR deferred. Channel IDs `C...`/`G...` only; never `U...`. In the Slack ACTION, `D...` = DM to the automation owner only. |
| PagerDuty / Linear / Sentry | their MCP list tools | optional scope (`serviceIds` / team / `projectIds`); else defer to editor |

Rules:
- Do not ask for `owner/repo` format first. Accept nicknames and try scoped discovery.
- Never run unscoped account/org-wide repo listings. Do not use `git remote` output as the only source of truth.
- Confirm branch: use the default branch from the lookup, or ask / offer the default explicitly.
- "Specify channels now" = YOU run Slack discovery first (not "please type the IDs"). Never prefill empty channels after "specify now" unless discovery ran or the user chose editor deferral.
- Slack TRIGGER channels and Slack ACTION destinations are separate questions. For replies, offer "respond in the triggering thread" separately from "send to a specific channel or DM".
- If a non-MCP-action integration is missing (no `gh`, Slack MCP not connected): ask whether the user wants to set it up now; if no, continue and add it to "To finish in editor".
- Record every deferral. Each goes in the draft's "To finish in editor" row.

Exit condition: every picker-backed value is resolved or recorded as deferred.

## Stage 4 - Tools (actions)

If the needed tools are not obvious, ask (multi-select if available; else a numbered list):

| User label | Action key |
|------------|-----------|
| Comment on PRs | `prComment` |
| Post to Slack | `slack` |
| Read Slack | `readSlack` |
| Request reviewers | `requestReviewers` |
| Manage check runs | `manageCheckRun` |
| Use an MCP server | `mcp` |

`slack`/`readSlack` -> resolve the channel via Stage 3 or defer.

### MCP action gate (only if `mcp` is chosen)

All three must pass; otherwise do NOT add the `mcp` action:

1. **Exists**: the server appears in YOUR actual MCP catalog for this session (`~/.cursor/mcps/<folder>/SERVER_METADATA.json`). A name from the user, a screenshot, docs, or a template is NOT proof.
2. **Eligible**: its `serverIdentifier` starts with `dashboard-team-<id>-`, `dashboard-`, or `plugin-<slug>-`. Everything else (`cursor-ide-browser`, `cursor-app-control`, `extension-...`, project `mcp.json` servers) is INELIGIBLE: tell the user it can't be used in an automation.
3. **Authenticated**: not needing auth. Signals of "needs auth": `STATUS.md` content says authentication needed; server status `needsAuth`; only tool is `mcp_auth`; discovery fails with an auth error. (A STATUS.md that merely reports a generic error is not an auth signal.)

Name to write: `workflow.actions[].mcp.server.name` = the `serverName` field from SERVER_METADATA.json (NOT the folder/`serverIdentifier`; never add prefixes; keep spaces). Use it without asking if exactly one eligible server clearly matches; ask only if several fit.

If not authenticated -> HARD STOP the drafting: tell the user plainly which integration (use the `serverName`) must be connected first and that connecting inside the editor can discard the draft. If `mcp_auth` is available, ask "Want me to start the connection now?"; on yes, authenticate ONE server at a time, wait for success, re-check, resume. If unavailable: point them to Cursor Settings -> MCP, wait for confirmation. NEVER defer MCP sign-in to the editor.

Exit condition: tools list final; all MCP gates passed.

## Stage 5 - Instructions, name, description

1. Ask: "What should the agent do when <trigger>?" Default to one tight paragraph; match the user's length if they gave more. Write the prompt with a `|` block scalar internally (never `>-`).
2. Suggest a name (short) and a 1-2 sentence description derived from earlier answers. Description must not contain `__securitybot_metadata__` or `customInstruction`.
3. Cloud compute for runs is configured in the Cloud Agent dashboard (https://cursor.com/dashboard?tab=cloud-agents); mention in the handoff note if relevant.

Fast-path: if everything is present with high confidence you may skip questions here, but NEVER skip Slack channel choices, git repo/branch scope, `mcp.server.name`, an unresolved schedule, or the MCP auth gate.

Exit condition: name, description, instructions written.

## Stage 6 - Draft table, validation, approval

Show ONLY this compact table in plain language (no YAML, no JSON, no planning doc):

| Draft field | What will open in the editor |
|-------------|------------------------------|
| Name / description | ... |
| Trigger | ... |
| Tools | ... |
| Instructions | summary of what the agent does |
| Resolved settings | repo / branch, Slack channel, service / project, schedule |
| To finish in editor | deferred items, or "None" |

End with: "Does this look correct?" Wait for approval. If changes are requested, update and re-show.

After approval, validate INTERNALLY (checklist; do not print):
- [ ] Every trigger uses exactly one key from the Stage 2 list; none empty (except webhook); cron has an expression.
- [ ] Enum names are full (`GIT_PULL_REQUEST_ACTION_...`); `ignoreDraftPrs` spelled right.
- [ ] Slack IDs: `C...`/`G...` everywhere; `D...` only in the `slack` action.
- [ ] `workflow.gitConfig` (repo + branch) present for non-git triggers that need a checkout.
- [ ] `mcp.server.name` present for every `mcp` action; matches an authenticated, eligible catalog entry.
- [ ] No file references violating hard rule 7. No metadata markers in description.
- [ ] Every intentional gap is listed in "To finish in editor".
If a check fails: explain in plain language, ask what to change, re-show the table. Do not paste YAML.

Internal skeleton (for building the editor payload; never shown):

```yaml
name: "My automation"
description: "Optional description"
workflow:
  triggers: []
  actions: []
  prompts: []
  model: ""
  agentOptions:
    skipInstall: false
  memoryEnabled: true
```

Exit condition: user approved + checklist passes.

## Stage 7 - Handoff and open

1. Send ONE final note BEFORE opening (the user may not see chat afterwards) containing: every "To finish in editor" item, integration setup notes, webhook URL/auth follow-ups, Slack channel/DM picker confirmations, cloud compute notes, any schedule left for the picker.
2. End with a direct readiness question: "Are you ready for me to open it for you?" A "yes" to the draft is NOT readiness.
3. After they confirm: call `cursor-app-control.open_automation` with the reviewed draft as `prefillWorkflowData` (canonical proto JSON, full enum names; add `templateMcpHints: [{name: <serverName>, url: <serverUrl>}]` for MCP actions when you have the URL).
4. If it fails: explain in plain language and STOP. Do not retry via other paths.
5. Say nothing after the open except a one-line confirmation.

Do not offer save/browser/paste-link/skip alternatives.

## Quick reference: what to say when stopping

| Situation | Message |
|-----------|---------|
| No `open_automation` | "Please use this skill in the Cursor Agents Window. The Automations editor handoff isn't available in this environment." |
| Ambiguous "automation" | Surface-check question (Hard rule 1) |
| Existing automation edit | "I can only create new automations. Please edit the existing one in the Automations UI, or I can draft a replacement." |
| MCP unauthenticated | Stage 4 hard stop text |
| Ineligible MCP | "That server can't be used in a Cursor Automation (only team, personal dashboard, or marketplace servers can)." |
