# create-hook

## What it does
Creates a Cursor hook end-to-end: picks the event, edits `.cursor/hooks.json` (project) or `~/.cursor/hooks.json` (user) without clobbering existing hooks, writes a command script (with ready templates for gating shell commands, formatting after edits, audit logging) or a prompt hook, makes it executable, tests it, and reports.

## When to invoke
- You want to block/ask on risky shell commands, run a formatter after agent edits, log tool use, or gate subagents/MCP calls in Cursor.

## Auto-invocation cases
Auto-invoked (no `disable-model-invocation`). Triggers: "create a hook", "write hooks.json", "add a hook script", "automate behavior around agent events", "block shell commands", "run prettier after edit (as a hook)".

## How to invoke
- `/create-hook ask me before any curl or wget command`
- `Use create-hook: after every file edit run prettier on that file (project hook)`

## Inputs / outputs
- Input: desired behavior, scope (project/user), optional filter and fail mode.
- Output: updated `hooks.json`, a script in `.cursor/hooks/` (or `~/.cursor/hooks/`), a backup of the previous `hooks.json`, test results, short report.

## Limitations
- **Cursor-only.** Not applicable to VS Code / Copilot hooks (different format; not covered).
- Exact input field names vary per event; the skill tells the model to capture real input first rather than guess.
- Needs `jq` (or python3 fallback) for the sample scripts.
