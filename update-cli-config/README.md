# update-cli-config

## What it does
Safely reads and edits the **Cursor CLI** config `~/.cursor/cli-config.json` (permissions, approval mode, vim mode, display toggles, sandbox, network, attribution, web-fetch allowlist, subagent model). Provides a reference table of allowed keys/values, a backup + JSON edit snippet with array-merge, verification, and confirmation rules for security-loosening changes.

## When to invoke
- You use the Cursor CLI and want to change its behavior or permissions.

## Auto-invocation cases
Auto-invoked (no `disable-model-invocation`). Triggers: "Cursor CLI settings", "cli-config.json", "CLI permissions", "approval mode", "vim mode in CLI", "CLI sandbox", "CLI display options".

## How to invoke
- `/update-cli-config enable vim mode`
- `Allow Shell(git *) in my Cursor CLI permissions`
- `Show thinking blocks in the CLI`

## Inputs / outputs
- Input: setting + value (or intent).
- Output: edited `~/.cursor/cli-config.json`, timestamped backup, verification result, restart reminder.

## Limitations
- **Cursor CLI only**; irrelevant to VS Code and the Cursor IDE.
- Won't edit internal fields (model, auth, caches).
- The exact stored value for "Run Everything" approval is not documented in the source; the skill won't guess it.
- Project overrides in `.cursor/cli.json` are described but the skill edits only the home config unless asked.
