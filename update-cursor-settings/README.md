# update-cursor-settings

## What it does
Edits editor `settings.json` for **Cursor or VS Code** (Linux, macOS, Windows paths, plus Insiders/VSCodium, workspace `.vscode/settings.json`, and VS Code remote `Machine` settings). Reads first, backs up, edits surgically so comments survive, validates JSONC with the bundled `scripts/validate_jsonc.py`, and restores the backup on failure.

## When to invoke
- Any "change my editor setting" request: font size, tab size, theme, format on save, auto save, minimap, word wrap, terminal font, etc.

## Auto-invocation cases
Auto-invoked (no `disable-model-invocation`). Triggers: "change editor settings/preferences", "font size", "tab size", "theme", "format on save", "auto save", "settings.json".

## How to invoke
- `/update-cursor-settings set editor.fontSize to 15 in VS Code`
- `Turn on format on save in Cursor`
- `Hide the minimap for this project only` (workspace scope)

## Inputs / outputs
- Input: setting + value, editor (Cursor/VS Code), scope (user/workspace/remote).
- Output: modified settings file, `settings.json.bak.<timestamp>` backup, validation result, reload advice.

## Limitations
- Remote-SSH: local user settings live on your laptop, not the remote host; the skill can only edit the remote-host `Machine` or workspace file there.
- Does not edit keybindings, extensions, or the Cursor IDE "Agent > Attribution" UI setting.
- Validator tolerates comments/trailing commas but is not a full JSONC parser (fine for settings files).
- CLI settings: use `update-cli-config`.
