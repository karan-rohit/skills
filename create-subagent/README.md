# create-subagent

## What it does
Creates a custom subagent definition file (`name` + `description` frontmatter, system-prompt body) in `.cursor/agents/` (project) or `~/.cursor/agents/` (user), with templates and a validator. Includes a mapping for VS Code custom agents (`.github/agents/*.agent.md`) and Claude-style `.claude/agents/`.

## When to invoke
- You want a reusable specialist: code reviewer, debugger, data analyst, migration helper, etc.

## Auto-invocation cases
Not auto-invoked — call by name (`disable-model-invocation: true`).

## How to invoke
- `/create-subagent a read-only security reviewer for diffs, project scope`
- `Use the create-subagent skill to make a debugger agent in ~/.cursor/agents`

## Inputs / outputs
- Input: job description, scope, auto-delegate or not, output format.
- Output: one agent `.md` file, validation result, report with a test prompt.

## Limitations
- User-level agents (`~/.cursor/agents/`) are read by the Cursor desktop app only (not CLI / hosted cloud agents).
- VS Code mapping is best-effort; verify against current VS Code docs if the agent does not appear.
- Does not configure model/tools frontmatter extras unless you ask.
