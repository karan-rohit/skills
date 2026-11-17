---
name: rename-chat
description: >-
  Renames the current Cursor chat to a short topic title (3-5 words) using the
  Cursor app-control rename_chat tool. Cursor-only, local environment. Use only
  when the user invokes /rename-chat; optional text after the command steers the
  title.
disable-model-invocation: true
---

# Rename Chat (Cursor-only)

Give the current chat a short topic title. Follow **Steps 0 -> 4 in order**.

> **Cursor-only.** This depends on a Cursor app tool named `rename_chat` (namespace `cursor-app-control`). VS Code and other harnesses do not have it. **If the tool is not available, say so and stop. Do not fake it.**

## When to use

- The user typed `/rename-chat` (optionally followed by a hint, e.g. `/rename-chat billing retries`).

## When NOT to use

| Situation | Do instead |
|-----------|-----------|
| User did not invoke `/rename-chat` | Do nothing |
| Not running in Cursor local app | Tell the user it is unsupported here |
| User wants an exact title | Still use this skill, but if they say "exactly 'X'" use X (<= 200 chars); the default is that text after the command is only a *hint* |

## Hard rules

1. **Call the rename tool exactly once.** No retries with different titles unless the tool returned a clear error about the title itself.
2. **Do not ask for confirmation.** Just pick a title and rename.
3. **Do not claim success unless the tool call succeeded.**
4. **Do not substitute other mechanisms**: do not edit transcript files, config files, or databases to fake a rename.
5. Title rules (all must hold):
   - 3-5 words
   - Sentence case: first letter uppercase, the rest lowercase except acronyms and proper nouns (`API`, `Postgres`, `GitHub`)
   - Describes the **topic/focus** of the chat, not the action of renaming
   - Must NOT contain the words "Chat", "Conversation", or "Rename chat"
   - At most 200 characters
   - No trailing period, no quotes, no emoji
6. The hint after `/rename-chat` steers wording only; it is not copied verbatim unless it already fits the rules.

## Variables

```
HINT  = text after /rename-chat (may be empty)
TITLE = final title that satisfies Hard rule 5
```

## Step 0: Check the tool exists

Look at your available tools/namespaces for `rename_chat` under `cursor-app-control` (it may appear as `cursor-app-control.rename_chat`). If your harness has a dynamic-tool discovery function, search for `rename_chat` there.

| Result | Action |
|--------|--------|
| Tool exists | continue to Step 1 |
| Tool missing | send the message below and **stop** |

Missing-tool message (exact):

```
I can't rename this chat: the Cursor `rename_chat` tool isn't available in this environment (this skill only works in the local Cursor app). I did not change the chat title.
```

## Step 1: Understand the chat's focus

- Use what you already know from the conversation: the main task/topic.
- If HINT is non-empty, bias the title toward it.
- Do not run commands or read files to do this.

## Step 2: Build TITLE (decision table)

| Situation | TITLE approach |
|-----------|----------------|
| HINT given and already 3-5 words, sentence case | use as is (after rule check) |
| HINT given but messy | rewrite to 3-5 words sentence case: hint `billing retries` -> `Billing retries` |
| No HINT | summarize main topic: `Fix flaky checkout test` -> `Flaky checkout test fix` |
| Multiple topics | pick the dominant/most recent one |
| Only 1-2 meaningful words available | add a clarifying noun: `Auth` -> `Auth token refresh` |

Examples:

| Chat is about | TITLE |
|---------------|-------|
| debugging Postgres connection pool | `Postgres connection pool debugging` |
| writing skills for VS Code migration | `VS Code skills migration` |
| hint: `PR 123 review` | `PR 123 review` |

Self-check before calling the tool: word count 3-5? sentence case? none of the banned words? <= 200 chars?

## Step 3: Call the tool once

Call `cursor-app-control.rename_chat` with the title. The argument holds just the TITLE text (check the tool schema if your harness shows one; use the field it declares for the title).

| Tool result | Action |
|-------------|--------|
| Success | Step 4 success message |
| Error | Step 4 failure message (include the error text); do not retry blindly |

## Step 4: Report

Success:

```
Renamed chat to: <TITLE>
```

Failure:

```
I tried to rename the chat to "<TITLE>" but the rename tool failed: <error>. The title was not changed.
```

## Verification checklist

- [ ] Skill was explicitly invoked via `/rename-chat`
- [ ] Tool existence checked first
- [ ] TITLE satisfies all rules in Hard rule 5
- [ ] Tool called exactly once, no confirmation requested
- [ ] Reported honestly (success vs failure vs tool missing)

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| Model says "renamed" but nothing changed | Claimed success without tool result | Violates rule 3; report truthfully |
| Title contains "Chat" | Rule 5 ignored | Rewrite title |
| Title is a long sentence | Not 3-5 words | Shorten |
| Tool missing in VS Code | Unsupported harness | Use Step 0 message |
