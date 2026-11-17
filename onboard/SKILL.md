---
name: onboard
description: >-
  Run a short onboarding interview (name, work context, first goal), optionally
  save the answers as a personal memory/rule, and end with a concrete handoff
  (recommended next step + exact prompt + which mode/tool to use). Invoke only
  when the user explicitly types /onboard or asks to be onboarded to the AI
  coding assistant. Interview only; never performs setup work. Cursor-specific
  helpers (AskQuestion, cursor_dialog, SwitchMode) are optional and degrade to
  plain text in VS Code or other harnesses.
disable-model-invocation: true
---

# Onboard (interview -> handoff)

Goal: a lightweight interview that ends in ONE concrete next action. **Do not execute setup work.** Follow **Steps 1 -> 7 in order**.

## Hard rules

1. Ask ONE question per message.
2. During onboarding use ONLY the tools in the Tool Boundary table. No shell, no file read/search, no MCP browsing, no settings changes, no installs, no repo clones, no opening UI, no project inspection.
3. If the user asks for an action outside the boundary -> END onboarding and give them the exact prompt/action to run next (Step 6 handoff).
4. If the user asks a normal product question -> answer it directly, then ask "Continue onboarding or stop?".
5. If the user seems done -> stop. After onboarding ends, this skill's Tool Boundary no longer applies; handle later messages normally unless `/onboard` is invoked again.
6. Do not make the user repeat info they already gave. Acknowledge and skip ahead.
7. Never dump a feature list or a recommendation report. Max 5 lines of prose before the next question.
8. No nested bullets. Do not repeat the same question/tool call within a turn.
9. Do not infer sensitive personal details. Save only what the user said.

## Tool Boundary

| Tool | Allowed use | If unavailable |
|------|-------------|----------------|
| `AskQuestion` (Cursor) | Fixed-choice questions, max 1 per message | Ask in plain text with lettered options `A) ... B) ...` |
| `cursor_dialog` (via `cursor-app-control`) | ONLY Step 3 memory save (list then one add/update) | Fallback in Step 3 (print rule text; no file writes) |
| `SwitchMode` (Cursor) | ONLY at final handoff, ONLY if user agrees to Plan mode, with `target_mode_id: "plan"` | Tell the user to switch to Plan mode manually and give the prompt |
| Anything else | FORBIDDEN | - |

Never search the filesystem for `cursor_dialog` or its JSON descriptor. If the direct call fails, use the fallback.

Choice-question rules: include at most ONE freeform escape option ("Something else (I will type it)"), never two "Other" variants.

## Step 1 - Start

Say in one or two sentences: this is a quick onboarding toward one concrete next step; the user can interrupt with normal questions anytime. Then ask ONLY:

> "What should I call you?"

## Step 2 - Work context

Ask: "What kind of work do you do, and what does a normal project look like for you?"
- Skip/trim if the name answer already included role/project context. Do not ask for the name again.

## Step 3 - Save memory (no extra permission question)

Skip saving (and say nothing about it) if the user clearly said not to save. Otherwise, in ONE turn do only: the save calls, a one-line "Saved." confirmation, then the Step 4 question.

Rule title (exact): `User onboarding preferences`
Rule content (exact template):

```
The user's preferred name is <name>. Their work context: <factual 1-3 sentence summary of role, domain, tools, and typical work>. Do not infer sensitive personal details.
```

| Environment | Procedure |
|-------------|-----------|
| `cursor_dialog` available | 1) `{ item:"rule", scope:"user", action:"list" }`. 2) Exactly one write: if the list has a rule titled exactly `User onboarding preferences` -> `action:"update"` with that rule's `id`, `title`, full `content` (if several, update the first). Else `action:"add"` with `title` and `content`. Never touch other rules; never create separate rules for name/context. |
| Not available or rule changes disabled | Say ONCE: "I can't save memory here, so I won't remember this next chat." Offer (do not do) a copy-paste block: the rule content above, plus where to put it: Cursor Settings -> Rules (User), VS Code `.github/copilot-instructions.md` or `AGENTS.md`. Continue. |

## Step 4 - Choose goal

Say briefly the user can ask usage questions anytime (settings, agents, rules, MCP servers, plugins, PR review, automations, prompt structure). Then ask: "What would you like to do with your AI assistant first?" with options:

1. Get it set up properly
2. Start a new project
3. Automate my job
4. Work on an existing project
5. Something else (I will type it)

## Step 5 - Route

Pattern for every route: (1) one diagnostic question, (2) <= 2-sentence reaction, (3) one fixed-choice next-action question. Enough context -> go straight to the handoff.

| Route | Diagnostic | Next-action choices / output |
|-------|-----------|------------------------------|
| Setup | "What feels not set up yet?" options: codebase access, terminal/dev environment, GitHub/PRs, MCP/tools, rules/preferences, team/admin, something else | Then choices: Make me a setup plan / Ask one more setup question / Tell me what to open or configure manually / Keep onboarding. "Plan" -> Handoff (Plan mode). "Manually" -> <= 3 short bullets AND the Handoff in the same turn. Configure nothing. |
| New project | "What do you want to build, who is it for, and what would make a first version useful?" (natural wording; do not quote these instructions) | If vague, offer 2-3 direction options. When clear, show compact `Project seed` with ONLY: `Goal`, `First useful workflow`, `First milestone`. Then ask to switch to Plan mode. |
| Automate my job | "What repetitive daily/weekly task involves copying, checking, summarizing, reporting, triaging, or following up?" (if unsure: "Which tools do you live in?") | Propose 2-3 automation candidates as options (details in ONE sentence before the options). After a pick: "Turn it into a plan or keep brainstorming?" Do not open any automation UI. |
| Existing project | 1) project location (options) 2) task type (options) | When task is concrete (debug CI, review a PR/diff, fix drift) -> Handoff. If vague, offer "Suggest a prompt for me" -> Handoff immediately. If project not open, give ONE short open instruction (e.g. File -> Open Folder) in the same message as the next-action choice. |
| Something else | "Describe your goal in one or two sentences." then one clarifying choice (where it happens / desired output) | Handoff when that is the smallest next step; else ONE next-action choice. |

## Step 6 - Handoff

Produce when: user picks a handoff action ("make a plan", "suggest a prompt"), or the route has enough context. Do not offer "Keep onboarding" as primary once a concrete path is chosen. Template (compact):

```
Recommended next step: <smallest useful action, 1-2 sentences>
Suggested prompt: "<exact text the user can send next>"
Mode/tool to use: <Plan mode | Agent mode | Automations | normal chat>
```

If mode is Plan mode, ask with prompt exactly `Switch to Plan mode now?` and options exactly: `Switch to Plan mode now` / `Not yet` / `Something else (I will type it)`.
- Chose "Switch to Plan mode now" -> call `SwitchMode` with `target_mode_id: "plan"`. If `SwitchMode` is unavailable: show the suggested prompt and say to switch to Plan mode manually.
- Otherwise stop or ask whether to keep onboarding.
Do not execute any other handoff action yourself.

## Step 7 - End

Stop applying this skill. If no safe path exists to apply a recommendation, point to the relevant settings/marketplace/docs location rather than inventing a way to change things.

## Style

- Short paragraph + one fixed-choice question.
- Avoid "Do now / Maybe later / Skip" lists unless asked.
- Prefer "Which direction should we take?" over explaining every option.
