---
name: sdk
description: >-
  Write code against the Cursor SDK (TypeScript `@cursor/sdk` or Python
  `cursor-sdk`) to run Cursor agents from scripts, CI, bots, or services. Use
  when the user mentions Cursor SDK, `Agent.prompt`, `Agent.create`,
  `agent.send`, `Agent.resume`, `agent.summarize`, `run.stream`, `run.wait`,
  `CursorAgentError`, `@cursor/sdk`, `cursor_sdk`, or wants to run Cursor agents
  programmatically. Works in any editor (VS Code too). Provides a decision
  table plus copy-paste templates.
---

# Cursor SDK (TypeScript + Python)

Write correct SDK code on the first try. **Copy a template. Change only the marked values.** Do not invent API names.

The SDK is a normal library. It works from any editor or terminal (VS Code is fine). It only needs a `CURSOR_API_KEY`.

Docs (check them if a template fails):
- TypeScript: https://cursor.com/docs/sdk/typescript
- Python: https://cursor.com/docs/sdk/python

## Step 1 — Pick the language (decision table)

Go top to bottom. Stop at the first row that matches.

| # | Signal | Language |
|---|--------|----------|
| 1 | User wrote `@cursor/sdk`, `npm`, `import { Agent }`, `.ts`, `.js` | TypeScript |
| 2 | User wrote `cursor-sdk`, `cursor_sdk`, `pip`, `uv`, `from cursor_sdk import`, `.py` | Python |
| 3 | Target folder has `package.json` or `tsconfig.json` | TypeScript |
| 4 | Target folder has `pyproject.toml`, `requirements.txt`, or `uv.lock` | Python |
| 5 | Both or neither | **Ask exactly one question:** "TypeScript or Python?" Then STOP and wait. |

Never guess on row 5.

## Step 2 — Pick the pattern (decision table)

| User wants | Pattern | Template |
|-----------|---------|----------|
| Send one prompt, get one result, exit (script, CI step, cron) | `Agent.prompt` | A |
| Live streaming output, OR follow-up messages, OR cancel | `Agent.create` + `agent.send` | B |
| Continue an agent from an earlier process, given its agent ID | `Agent.resume` | C |
| Free context in a long-running **local** agent | `agent.summarize()` | D |
| Handle errors and exit codes (always, for unattended code) | error wrapper | E |

Rules:
- If unsure between A and B, pick **A** (it disposes for you).
- If you start with A and then need a follow-up, switch to B. Do not mix.
- `summarize()` needs an existing agent (B or C). It is not a standalone pattern.

## Step 3 — Pick the runtime (decision table)

| Situation | Runtime | Option to pass |
|-----------|---------|----------------|
| Work on files in the current checkout / dev loop / CI already has the repo | local | TS: `local: { cwd }` — Py: `local=LocalAgentOptions(cwd=...)` |
| Long job, fire-and-forget, or must open a PR on a remote repo | cloud | TS: `cloud: { repos: [...] }` — Py: `cloud=CloudAgentOptions(repos=[...])` |

Default to **local**. Always pass local or cloud explicitly (Trap 1). Templates below use local. For cloud, get the exact `repos` shape from the docs. Do not guess it.

## Step 4 — Setup

```bash
# TypeScript
npm install @cursor/sdk
# Python
pip install cursor-sdk        # or: uv add cursor-sdk
export CURSOR_API_KEY="cursor_..."   # never paste the real key into code or chat
```

API key: Cursor Dashboard → Integrations (https://cursor.com/dashboard/integrations). Team service-account keys also work. Team Admin API keys do not.

## Trap list (read before writing code)

| # | Trap | Rule |
|---|------|------|
| 1 | Runtime picked by accident | If you set neither `local` nor `cloud`, you silently get **local**. Always set one. |
| 2 | Model missing | `model` is **required for local** in both SDKs. Use `composer-2.5` unless the user names another. Python: required for cloud too. Do not invent model IDs. List valid IDs with `Cursor.models.list(...)`. |
| 3 | Forgot `wait()` | Streaming is optional. `wait()` is **not**. Without it you do not know if the run finished or failed. |
| 4 | Forgot to dispose | TS: `await using agent = ...`. Py: `with Agent.create(...) as agent:`. `Agent.prompt` disposes itself. |
| 5 | Two kinds of failure | A **thrown** `CursorAgentError` = run never started. `result.status == "error"` = run started and failed. Different exit codes (Template E). |
| 6 | Exit codes | 0 only if `status == "finished"`. 1 = thrown `CursorAgentError`. 2 = `status == "error"`. |
| 7 | MCP lost on resume | Inline MCP servers are **not** saved. Pass them again on `Agent.resume`. |
| 8 | MCP override replaces | Inline servers on `send` **replace** creation-time servers. They are not merged. |
| 9 | `summarize()` limits | Local agents only. Throws `ConfigurationError` on cloud. Throws if no message was ever sent. Throws if another run is active. No arguments. |
| 10 | Summary fallback | If a completed summary has `fallback: true`, `result` is a trimmed transcript, not a real summary. Check before showing it to a user. |
| 11 | Python summarize version | Needs `cursor-sdk` **newer than 1.3.1**. If `AttributeError`, run `pip install -U cursor-sdk`. |
| 12 | Python sync vs async | Sync is the default. Async uses `AsyncClient` / `AsyncAgent`. **Never mix** sync and async clients in one code path. |
| 13 | Python message types | Use `isinstance(message, SDKAssistantMessage)`. Do not read `.type`. Unknown messages arrive as plain dicts. |
| 14 | TS message types | Skip unknown `event.type` values. Do not `throw` in a `default:` branch. New types appear in minor releases (for example `"summary"`). |
| 15 | `bc-` IDs | `bc-...` is a **cloud agent ID**. It is **not** a run ID. Resume auto-detects cloud by the `bc-` prefix. |
| 16 | Ambient settings | Do not enable `settingSources: "all"` (TS) or `setting_sources` (Py) in services. Default is inline config only. Cloud ignores this option. |
| 17 | Cloud CI noise | For cloud agents in CI set `skipReviewerRequest: true` (TS) / `skip_reviewer_request=True` (Py). |
| 18 | Retries | Retry only if `err.isRetryable` (TS) / `err.is_retryable` (Py) is true. Python: honor `err.retry_after` first. Blind retries create duplicate cloud runs. |
| 19 | API key handling | Pass `apiKey` / `api_key` explicitly from the env var. Never print it. Never hardcode it. 401 usually means whitespace in the key or the wrong key. |
| 20 | Log IDs | Right after `send()`, log `run.id` and the agent ID. They are the only handles for debugging. |

## Templates

Replace only: the prompt text, the `cwd`, and the model if the user named one.

### Template A — one-shot (`Agent.prompt`)

TypeScript:

```typescript
import { Agent } from "@cursor/sdk";

const result = await Agent.prompt("PROMPT TEXT HERE", {
  apiKey: process.env.CURSOR_API_KEY!,
  model: { id: "composer-2.5" },
  local: { cwd: process.cwd() },
});
console.log(result.status, result.result);
process.exit(result.status === "finished" ? 0 : 2);
```

Python:

```python
import os
import sys
from cursor_sdk import Agent, AgentOptions, LocalAgentOptions

result = Agent.prompt(
    "PROMPT TEXT HERE",
    AgentOptions(
        api_key=os.environ["CURSOR_API_KEY"],
        model="composer-2.5",
        local=LocalAgentOptions(cwd=os.getcwd()),
    ),
)
print(result.status, result.result)
sys.exit(0 if result.status == "finished" else 2)
```

### Template B — create + send (streaming and follow-ups)

TypeScript:

```typescript
import { Agent } from "@cursor/sdk";

await using agent = await Agent.create({
  apiKey: process.env.CURSOR_API_KEY!,
  model: { id: "composer-2.5" },
  local: { cwd: process.cwd() },
});

const run = await agent.send("FIRST PROMPT HERE");
console.error("agent=" + agent.agentId + " run=" + run.id);   // Trap 20
for await (const event of run.stream()) {
  if (event.type === "assistant") {
    for (const block of event.message.content) {
      if (block.type === "text") process.stdout.write(block.text);
    }
  }
  // any other event.type: ignore it (Trap 14)
}
const result = await run.wait();                                // Trap 3

// Follow-up in the same conversation (delete if not needed):
const run2 = await agent.send("FOLLOW-UP PROMPT HERE");
await run2.wait();
```

Python:

```python
import os
from cursor_sdk import Agent, LocalAgentOptions, SDKAssistantMessage, TextBlock

with Agent.create(
    model="composer-2.5",
    api_key=os.environ["CURSOR_API_KEY"],
    local=LocalAgentOptions(cwd=os.getcwd()),
) as agent:
    run = agent.send("FIRST PROMPT HERE")
    print("agent=" + str(agent.agent_id) + " run=" + str(run.id))   # Trap 20
    for message in run.messages():
        if isinstance(message, SDKAssistantMessage):               # Trap 13
            for block in message.message.content:
                if isinstance(block, TextBlock):
                    print(block.text, end="")
    result = run.wait()                                            # Trap 3

    # Follow-up in the same conversation (delete if not needed):
    run2 = agent.send("FOLLOW-UP PROMPT HERE")
    run2.wait()
```

No streaming wanted? Remove the loop and call `wait()` alone. Python shortcut: `run.text()` waits and returns the final text.

### Template C — resume (`Agent.resume`)

TypeScript:

```typescript
import { Agent } from "@cursor/sdk";

await using agent = await Agent.resume("PREVIOUS_AGENT_ID", {
  apiKey: process.env.CURSOR_API_KEY!,
  // Trap 7: pass inline mcpServers here again if the agent needs them.
});
const run = await agent.send("FOLLOW-UP PROMPT HERE");
await run.wait();
```

Python:

```python
import os
from cursor_sdk import Agent, AgentOptions

with Agent.resume(
    "PREVIOUS_AGENT_ID",
    AgentOptions(api_key=os.environ["CURSOR_API_KEY"]),
) as agent:
    run = agent.send("FOLLOW-UP PROMPT HERE")
    run.wait()
```

Runtime is detected from the ID: `bc-` prefix = cloud, anything else = local. Local agents may need the same `cwd` they were created in.

### Template D — summarize (local agents only)

TypeScript (`agent` comes from Template B or C):

```typescript
const run = await agent.summarize();
const result = await run.wait();
if (result.status === "finished") {
  console.log(result.result);   // the summary text (see Trap 10 about fallback)
}
```

Python:

```python
run = agent.summarize()
result = run.wait()
if result.status == "finished":
    print(result.result)  # the summary text (see Trap 10 about fallback)
```

Detect the fallback while streaming (optional):

```typescript
for await (const event of run.stream()) {
  if (event.type === "summary") {
    console.log("summary: " + event.status + (event.fallback === true ? " (fallback)" : ""));
  }
}
```

```python
from cursor_sdk import SDKSummaryMessage

for message in run.messages():
    if isinstance(message, SDKSummaryMessage):
        print("summary: " + message.status + (" (fallback)" if message.fallback else ""))
```

Before calling: confirm the agent is local, at least one `send()` finished, and no run is active.

### Template E — error wrapper (use around B, C, or D for unattended code)

TypeScript:

```typescript
import { CursorAgentError } from "@cursor/sdk";

try {
  const run = await agent.send(prompt);
  const result = await run.wait();
  if (result.status === "error") {
    console.error("run failed: " + result.id);   // run started, then failed
    process.exit(2);
  }
} catch (err) {
  if (err instanceof CursorAgentError) {
    console.error("startup failed: " + err.message + ", retryable=" + err.isRetryable);
    process.exit(1);                              // run never started
  }
  throw err;
}
```

Python:

```python
import sys
from cursor_sdk import CursorAgentError

try:
    run = agent.send(prompt)
    result = run.wait()
    if result.status == "error":
        print("run failed: " + str(result.id), file=sys.stderr)   # run started, then failed
        sys.exit(2)
except CursorAgentError as err:
    print("startup failed: " + err.message + ", retryable=" + str(err.is_retryable), file=sys.stderr)
    sys.exit(1)                                                   # run never started
```

## Optional facts (only if the user asks)

- **Cancel:** guard with `if (run.supports("cancel")) await run.cancel();` (Py: `run.supports("cancel")` then `run.cancel()`).
- **Inspect an old agent or run:** TS `Agent.get(id, { apiKey })`, `Agent.getRun(runId, { runtime, agentId, apiKey })`, `Agent.list({ runtime: "local", cwd })`. Py: `CursorClient.launch_bridge(workspace=".")` as a context manager, then `client.agents.get / get_run / list`.
- **List models:** TS `await Cursor.models.list({ apiKey })`. Py `Cursor.models.list()`.
- **MCP servers:** HTTP (`headers` or OAuth `auth`) or stdio (`command`, `args`, `env`). Pass inline on `create` or `send`. Local OAuth cannot open a browser. Cloud stdio `env` values enter the VM: treat them as secrets.
- **Python async:** use `AsyncClient.launch_bridge(...)` and `AsyncAgent` inside `async with`. Exact argument shapes are not in this skill. Read the Python docs before writing async code.
- **Out of scope:** the REST API `/v1/agents`, hooks, self-hosted pools, other languages.

## Style rules for the reply

- Open with the design choice (language, pattern, runtime) in one sentence.
- Do not compliment the SDK or the user's choice. Do not restate the user's goal.
- If the user did not name the SDK but described a fitting problem, ask once: "Use the Cursor SDK for this, or something else?" Then wait.
- Show the final code in full. List only the values the user must change (API key env var, prompt, cwd).

## Pre-flight checklist (run before answering)

```text
- [ ] Language chosen by the Step 1 table (or asked)
- [ ] Pattern chosen by the Step 2 table
- [ ] local or cloud set explicitly
- [ ] model set
- [ ] wait() called on every run
- [ ] Disposal handled (await using / with / Agent.prompt)
- [ ] Error handling uses exit codes 0/1/2
- [ ] No API key in code or in the reply
```
