# sdk

Helps write code against the **Cursor SDK** in TypeScript (`@cursor/sdk`) or Python (`cursor-sdk`). It is built so a cheap model can pick the right language and pattern from tables, then copy an exact template.

## Use it when

- You say "Cursor SDK", `Agent.prompt`, `Agent.create`, `agent.send`, `Agent.resume`, `agent.summarize`, `@cursor/sdk`, or `cursor_sdk`.
- You want a script, CI step, bot, or service that runs Cursor agents.

## What it contains

- Decision tables for **language**, **pattern**, and **runtime** (local or cloud).
- A 20-item **trap list** (missing `wait()`, forgotten dispose, wrong runtime, MCP lost on resume, and so on).
- Copy-paste templates in both languages:
  - A: `Agent.prompt` (one-shot)
  - B: `Agent.create` + `agent.send` (streaming, follow-ups)
  - C: `Agent.resume`
  - D: `agent.summarize()` (local agents only)
  - E: error wrapper with exit codes 0 / 1 / 2

## Requirements

- `CURSOR_API_KEY` in the environment (from https://cursor.com/dashboard/integrations).
- `npm install @cursor/sdk` or `pip install cursor-sdk`.
- Works from VS Code or any terminal. It does not need the Cursor IDE.

## Example prompts

- "Use the Cursor SDK to write a Python script that asks an agent to summarize this repo."
- "Add a follow-up message to my SDK agent in TypeScript."
- "Resume agent `bc-abc123` and ask it to update the changelog."

## Limits

- Cloud `repos` option shapes and Python async argument shapes are not spelled out. The skill sends you to the official docs for those.
- Out of scope: REST `/v1/agents`, hooks, self-hosted pools, other languages.

## Source

Adapted from the Cursor-provided skill at `~/.cursor/skills-cursor/sdk/SKILL.md`, rewritten as tables and templates.
