# agent-sdk-create-agent

Scaffolds a new agent (bot) with the **Agent SDK** (`@grok/agent-sdk`, also called BDK). It walks through a short interview, runs `init`, shapes the files, verifies them with exact commands, and ends with a standard report.

This is **not** the Cursor SDK (`@cursor/sdk`). For that, use the `sdk` skill.

## Use it when

- You say "create an agent with the Agent SDK", "new BDK bot", or `@grok/agent-sdk`.

## Flow

1. Check `node` and `npx`. Run `whoami` (and `login` only if needed).
2. Ask 7 plain numbered questions (or use `AskQuestion` if the editor has it). Skip what you already said.
3. Print a plan and file tree. Wait for "Scaffold it".
4. `init`, then write instructions, one tool per file, chosen channels, and a smoke eval.
5. Verify: `validate`, `info --json`, `tool call`, `eval --list`, `tsc --noEmit`, then a real `run`.
6. Print the report (what it does, how to test, how to deploy).

## Requirements

- Node and `npx`.
- A Cursor credential for model turns. Without one, the skill finishes the key-free checks and hands you the commands.

## Safety

- No deploy, push, or prod Slack app unless you ask.
- You run the first `deploy` yourself (the alias token prints once).
- No credentials in chat.

## Works in VS Code

Yes. Everything is plain shell. Only the `AskQuestion` shortcut is Cursor-specific, and it has a numbered-text fallback.

## Source

Adapted from `~/.cursor/skills-cursor/agent-sdk-create-agent/SKILL.md`. Linked Cursor-only helper skills are replaced by public doc URLs.
