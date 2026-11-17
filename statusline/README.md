# statusline

## What
Sets up a custom status line for the **Cursor CLI** (`cursor-agent`): a script reads session JSON on stdin and prints text above the prompt (model, context %, git branch). Format matches Claude Code's `statusLine`, so the same script works there.

## When invoke
Manually (`/statusline`) when the user wants session info in the CLI prompt area. `disable-model-invocation: true`.

## Auto-invoke cases
None automatic. Invoke when the user mentions: status line, statusLine, CLI status bar, prompt footer, "show context usage in the CLI".

## Examples
- `/statusline show model and context percent`
- `/statusline two lines: model + git branch, then context bar`
- `/statusline remove it`

## Limits
- Cursor CLI / Claude Code only. It cannot change VS Code's status bar (that needs a VS Code extension, out of scope).
- Needs `jq` or `python3`.
- Not available in Cursor cloud agents.
- Edits `~/.cursor/cli-config.json` (merge + backup). Restart the CLI to see changes.
