---
name: agent-sdk-create-agent
description: >-
  Scaffold a new Agent SDK agent (bot) with `@grok/agent-sdk`: short numbered
  interview, `init`, shape files, exact verify steps, final report. Use when the
  user asks to build or create a new bot or agent with the agent-sdk, the Agent
  SDK, `@grok/agent-sdk`, or BDK. Ask only what the user has not already said.
  Works in any editor; needs Node and npx.
---

# Create an Agent SDK agent

CLI: `npx --yes "@grok/agent-sdk@0.6.0" <command>`. In this file it is written as `ASDK`.

```bash
# Optional shell alias for this session (saves typing):
ASDK() { npx --yes "@grok/agent-sdk@0.6.0" "$@"; }
```

This is **not** the same as the Cursor SDK (`@cursor/sdk`). If the user wants to run Cursor agents from a script, use the `sdk` skill instead.

Docs: https://cursor.com/docs/bdk

## Hard rules

1. Do not deploy, push, or create a prod Slack app unless the user asks. The user runs the first `deploy` in their own terminal (it prints a secret alias token once).
2. Do not write files until the user approves the plan (Step 3).
3. Never print or ask for credentials in chat. Use `ASDK login` (browser).
4. Stay on deps the SDK already ships: `zod`, `@modelcontextprotocol/sdk`, `tsx`.
5. If the plan grows past about 10 files, cut scope.
6. Keep the first version small: instructions + 1–2 tools + chosen channels + one smoke eval.

## Step 0 — Prerequisites (run, do not assume)

```bash
node --version      # must print a version. If not: tell the user to install Node, then STOP.
npx --version       # must print a version.
```

## Step 1 — Sign in

```bash
ASDK whoami
```

- Prints an identity → continue.
- Says no credential → run `ASDK login`, tell the user to finish the browser step, wait, then run `ASDK whoami` again.
- Still fails → continue with key-free steps only. Model turns in Step 5 will be handed to the user.

## Step 2 — Interview (plain numbered questions)

If an `AskQuestion` tool exists, use it with the same questions. If it does **not** exist, print the questions below as one numbered message and wait for ONE reply. Skip any question the user already answered. Put the recommended option first.

```text
Questions (reply like "1a 2b 3a 4: slack, github 5: none 6: evals"):

1. What should the agent do?
   a) Chat assistant (recommended)
   b) PR / repo automation
   c) Domain assistant over APIs or tools
   d) Scheduled reporter
   e) Other: ____
2. Name? (letters, digits, - and _; must not be v1, playground, docs)
   a) <slug-from-purpose-1> (recommended)  b) <slug-2>  c) Other: ____
3. Where?
   a) ./<slug> (recommended)   b) Another directory: ____
4. Model?
   a) grok-4.7 with reasoning_effort=high and fast=true (recommended)
   b) Other id: ____
5. Channels (pick any; playground + HTTP are always on):
   a) none  b) Slack  c) GitHub  d) custom webhook  e) schedule
6. MCP (pick any):
   a) none (recommended)  b) remote URL  c) local stdio  d) Cursor account connectors
7. Extras (pick any):
   a) server tools  b) agent tools  c) skills  d) subagents  e) hooks
   f) sandbox seeds  g) evals (recommended: one smoke eval)
```

If the user does not answer after one reminder: state the defaults in one list and proceed to Step 3.

Rules for choices:
- Inside a git checkout, recommend a **new folder outside it**. `init` runs `npm install`, which breaks pnpm and yarn workspaces.
- Model uses params, not suffixes: `{ id: "grok-4.7", params: [{ id: "reasoning_effort", value: "high" }, { id: "fast", value: "true" }] }`.
- Slack: use `ASDK slack create --dir ./<slug> --name "<Name>"`. Never hand-write the channel.
- GitHub: use `githubChannel()` hooks.
- MCP files go in `bot/mcp-connections/`. The account file is `account.ts`, never `cursor.ts`. Named local tools need `advertiseTools: true`. Privileged servers go in `bot/host-connections/`.

## Step 3 — Plan gate

Print: purpose, slug, directory, model, channels, MCP, extras, and the file tree. End with exactly:

```text
Reply 1 = "Scaffold it", 2 = "Adjust something".
```

Wait. Write files only after "1".

## Step 4 — Scaffold

```bash
ASDK init ./<slug>
```

`init` writes the project and runs `npm install`. It may wait on `login`. Then shape the files:

1. `defineAgent` with the chosen model.
2. Write a real `bot/instructions.md`: identity, when to use which tool, output shape. Replace `echo.ts`.
3. Add the chosen `channels/`, `mcp-connections/`, `skills/`, `subagents/<id>/` (needs `description`), `schedules/`, `hooks/`.
4. Blank init writes `evals/evals.config.ts` and `evals/smoke.eval.ts`. The smoke case uses `echo` and asserts `t.succeeded()` and `t.calledTool("echo")`. **Replace that case when you replace the tool.**

Tool rules:
- One tool per file. Prefer `execution: "server"` plus a zod `inputSchema`.
- Declare `effect: "read"`, `"write"`, or `"idempotent"` on each tool.
- `execute` must return JSON-shaped values (object literals or `type` aliases, **not** `interface`).
- Long prompts: use the `prompt` tagged template from `@grok/agent-sdk`.
- State that must survive a process restart: `ctx.host.kv` (small) or `ctx.host.files` (bytes). A module-level `Map` starts empty in a new process.
- Prefer instructions and skills over TypeScript. Use code only for side-effect gates, dedupe of external writes, auth checks, evidence seeding, and hard API caps.

Docs if a linked local skill is missing:
- Project layout: https://cursor.com/docs/agent-sdk/reference/project-layout
- Evals: https://cursor.com/docs/agent-sdk/evals
- Hillclimbing: https://cursor.com/docs/agent-sdk/hillclimbing
- Slack: https://cursor.com/docs/agent-sdk/guides/slack
- GitHub: https://cursor.com/docs/agent-sdk/guides/github

## Step 5 — Verify (exact commands, in this order)

Run each. If one fails, fix the error, then re-run it before moving on.

```bash
ASDK validate --dir ./<slug>
ASDK info --dir ./<slug> --json
ASDK tool call <tool-name> --dir ./<slug> --input '{"key":"value"}'
ASDK eval --dir ./<slug> --list
npx tsc --noEmit -p ./<slug>
```

Note: `tsx` does not typecheck, so `tsc` is required.

Model turn (needs a credential: `CURSOR_API_KEY`, or `CURSOR_API_KEY_FILE`, or `CURSOR_SERVICE_ACCOUNT_KEY`, or `ASDK login`):

```bash
ASDK run --dir ./<slug> --message "<realistic first message>"
```

Show the model's reply word for word.

**No credential?** Finish the key-free checks. Confirm `run` fails with only the API-key error. Then hand the user these commands:

```bash
ASDK run --dir ./<slug> --message "<fixture prompt>"
ASDK serve --dir ./<slug> --mode single --dev      # http://127.0.0.1:3000/playground
ASDK eval --dir ./<slug>
```

Serve only this agent's directory. Session files go in the project state directory (`--state-root`), not the harness cwd.

### Finish gate (all three must pass before the report)

```bash
ASDK validate --dir ./<slug>
npx tsc --noEmit -p ./<slug>
ASDK run --dir ./<slug> --message "<realistic first message>"
```

Without a credential, `run` may fail with only the API-key error. That is acceptable: write the report anyway and put the hand-over commands in "Test it locally".

## Step 6 — Channels (only those chosen)

- **Slack:** `ASDK slack create --dir ./<slug> --name "<Name>"`. Manual app: `ASDK slack init --manual`. Guide: https://cursor.com/docs/agent-sdk/guides/slack
- **GitHub:** `githubChannel()`. Guide: https://cursor.com/docs/agent-sdk/guides/github
- **Custom webhook:** `POST /v1/channels/<id>/<route>`. Loopback-only until you add `bearerAuth(...)`. Hosted callers get an empty `202`, so return `new Response(null, { status: 202 })` and send results from the channel's `events`.
- **Schedules:** never auto-fire under `--dev`. Trigger by `POST /v1/dev/schedules/<id>`.

## Step 7 — Report (end of turn)

Use short sentences, active voice, one instruction per step. Fill in the real slug and commands.

```markdown
## What the agent does

- 3 to 5 short bullets.

## Test it locally

Commands for `ASDK dev ./<slug>` (playground URL) and `ASDK eval --dir ./<slug>`, and what you will see.

## Deploy it

1. If the project is not in a git repository, create one and add a remote.
2. Commit the project and push it to a branch.
3. Slack only: run `ASDK slack create --dir ./<slug> --env prod`.
4. Run `ASDK validate --dir ./<slug>`, then `ASDK deploy --dir ./<slug> --dry-run`.
5. Run `ASDK deploy --dir ./<slug>` in your own terminal. The first deploy prints an alias token once. Save it in a password manager.
6. Run `ASDK session create --slug <slug> --message "<test>" --wait`.
7. Manage the agent at https://cursor.com/dashboard/deployed-agents.
```

Replace `ASDK` in the report with the full `npx --yes "@grok/agent-sdk@0.6.0"` form so the user can paste it.

## Step 8 — Next step (offer, do not start)

After one smoke turn passes, offer hillclimbing: agree fixtures, success criteria, and a freeze line. Guide: https://cursor.com/docs/agent-sdk/hillclimbing. Do not deploy or post to real Slack or GitHub beyond the smoke test the user asked for.

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| `npx: command not found` | Install Node. Stop. |
| `whoami` says no credential | `ASDK login`, wait for the browser step. |
| `init` fails on `npm install` in a workspace | Pick a directory outside the checkout. |
| `tsc` errors on tool return type | Change `interface` to `type` or an object literal. |
| `validate` fails | Read the first error only, fix it, re-run. |
| `run` fails with API-key error only | No credential. Hand over the commands in Step 5. |
