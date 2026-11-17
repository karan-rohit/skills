---
name: update-cursor-settings
description: >-
  Safely edits editor user settings.json for Cursor or VS Code (Linux, macOS,
  Windows paths included), preserving comments and existing keys. Use when the
  user wants to change editor settings or preferences: font size, tab size,
  theme, format on save, auto save, word wrap, minimap, terminal settings,
  keybinding-adjacent settings, or any settings.json value.
---

# Update Editor Settings (Cursor or VS Code)

Change user-level `settings.json` without breaking it. Follow **Steps 0 -> 8 in order**.

## When to use

- "Make the font bigger", "format on save", "change theme", "turn off minimap", "auto save", "set tab size 2", "edit settings.json".

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| Cursor **CLI** settings (`~/.cursor/cli-config.json`) | `update-cli-config` |
| Keyboard shortcuts (`keybindings.json`) | Edit `keybindings.json` in the same `User/` folder (not this file) after reading it; same safety rules apply |
| Project-only setting for the team | Edit `<repo>/.vscode/settings.json` (workspace) instead; say so |
| Cursor IDE "Agent > Attribution" | UI only (Cursor Settings > Agent > Attribution), not settings.json |

## Hard rules

1. **Read the file before editing. Never overwrite from scratch.**
2. **Preserve everything you were not asked to change**, including comments (`//`, `/* */`) and trailing commas.
3. **Back up before writing**: copy to `settings.json.bak.<timestamp>`.
4. **Never use `json.dump` on a file that contains comments** (it deletes them). Use targeted text edits (Step 5B). Use `json.dump` only if the file has no comments (Step 5A).
5. **Validate after writing** with the bundled validator. If it fails, restore the backup immediately.
6. Do not set a key twice. If the key exists, change its value in place.
7. Do not invent setting names. If unsure a key exists, say so and check the editor's Settings UI / docs; Cursor-specific keys start with `cursor.`.
8. Ask which editor (Cursor vs VS Code) and scope (user vs workspace) when it is not obvious from context. If both are installed and user said "my editor", ask.
9. Never touch `keybindings.json`, `extensions`, or credentials as part of a settings change.

## Variables

```
EDITOR   = cursor | vscode | vscode-insiders | vscodium
SCOPE    = user | workspace | remote-machine
SETTINGS = absolute path from Step 1
KEY      = setting id, e.g. editor.fontSize
VALUE    = JSON value (number | true/false | "string" | array | object)
```

## Step 0: Decide EDITOR and SCOPE

| Signal | EDITOR |
|--------|--------|
| Running in Cursor, user says "Cursor settings" | `cursor` |
| Running in VS Code / Copilot, user says "VS Code settings" | `vscode` |
| Unknown | ask: "Cursor or VS Code? User-wide or this project only?" |

| User says | SCOPE |
|-----------|-------|
| "my settings", "globally", nothing specific | `user` |
| "this project", "for this repo", "share with team" | `workspace` -> `<repo>/.vscode/settings.json` |
| Using VS Code Remote-SSH/WSL/container and the setting must live on the remote host | `remote-machine` |

## Step 1: Resolve the SETTINGS path

**User scope:**

| EDITOR | Linux | macOS | Windows |
|--------|-------|-------|---------|
| Cursor | `~/.config/Cursor/User/settings.json` | `~/Library/Application Support/Cursor/User/settings.json` | `%APPDATA%\Cursor\User\settings.json` |
| VS Code | `~/.config/Code/User/settings.json` | `~/Library/Application Support/Code/User/settings.json` | `%APPDATA%\Code\User\settings.json` |
| VS Code Insiders | `~/.config/Code - Insiders/User/settings.json` | `~/Library/Application Support/Code - Insiders/User/settings.json` | `%APPDATA%\Code - Insiders\User\settings.json` |
| VSCodium | `~/.config/VSCodium/User/settings.json` | `~/Library/Application Support/VSCodium/User/settings.json` | `%APPDATA%\VSCodium\User\settings.json` |

**Other scopes:**

| SCOPE | Path |
|-------|------|
| workspace | `<repo>/.vscode/settings.json` (Cursor reads this too) |
| remote-machine (VS Code Remote) | `~/.vscode-server/data/Machine/settings.json` on the **remote** host |

Notes:
- Remote-SSH: the editor's **user** settings live on the **local** machine (laptop), not on the remote host you are shelling into. You can only edit the remote-host file (`Machine`) or the workspace file from there. Tell the user.
- Linux config dir may differ if `XDG_CONFIG_HOME` is set: use `${XDG_CONFIG_HOME:-$HOME/.config}`.

Find which exist:

```bash
for p in "${XDG_CONFIG_HOME:-$HOME/.config}"/{Cursor,Code,"Code - Insiders",VSCodium}/User/settings.json \
         "$HOME/Library/Application Support"/{Cursor,Code,"Code - Insiders",VSCodium}/User/settings.json \
         "$HOME/.vscode-server/data/Machine/settings.json" .vscode/settings.json; do
  [ -f "$p" ] && echo "EXISTS: $p"
done
```

On Windows PowerShell: `Get-ChildItem "$env:APPDATA\Cursor\User\settings.json","$env:APPDATA\Code\User\settings.json" -ErrorAction SilentlyContinue`.

If the file does not exist: create the parent dir and start with `{}` (tell the user). If the parent dir does not exist, the editor is not installed for this user; confirm before creating.

## Step 2: Read the current file

Read it with the file-read tool (or `cat "$SETTINGS"`). Note:
- Does it contain `//` or `/*`? -> HAS_COMMENTS=yes (use Step 5B).
- Does `KEY` already exist? -> `rg -n '"KEY"' "$SETTINGS"`

## Step 3: Validate the starting state

```bash
python3 ~/.agents/skills/update-cursor-settings/scripts/validate_jsonc.py "$SETTINGS"
```

If it prints `FAIL`, **stop and tell the user the file is already invalid**; offer to fix it separately. Do not edit on top of a broken file.

## Step 4: Back up

```bash
BACKUP="$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"
cp "$SETTINGS" "$BACKUP" && echo "backup: $BACKUP"
```

## Step 5: Edit

### 5A. No comments in file (plain JSON): programmatic

```bash
python3 - "$SETTINGS" "KEY" 'VALUE_AS_JSON' <<'PY'
import json, sys, pathlib
p = pathlib.Path(sys.argv[1]).expanduser()
d = json.loads(p.read_text(encoding="utf-8") or "{}")
d[sys.argv[2]] = json.loads(sys.argv[3])
p.write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PY
```

Example: `python3 - "$SETTINGS" "editor.fontSize" '16' <<'PY' ...`.
String values need inner quotes: `'"Default Dark Modern"'`.

### 5B. File has comments: surgical text edit (use the file-edit/replace tool)

| Case | Edit |
|------|------|
| KEY exists | Replace only its value on that line: `"editor.fontSize": 14,` -> `"editor.fontSize": 16,` |
| KEY missing, file has other keys | Insert `  "KEY": VALUE,` on a new line right after the opening `{` (always followed by a comma since other keys follow) |
| File is `{}` or only comments + `{ }` | Put `  "KEY": VALUE` between the braces |

Keep 2-space indentation. Do not touch other lines.

## Step 6: Validate; restore on failure

```bash
python3 ~/.agents/skills/update-cursor-settings/scripts/validate_jsonc.py "$SETTINGS" \
  || cp "$BACKUP" "$SETTINGS"   # restore the backup made in Step 4
```

Also `rg -c '"KEY"' "$SETTINGS"` must print `1`.

## Step 7: Tell the user if reload is needed

| Setting family | Effect |
|----------------|--------|
| `editor.*`, `workbench.colorTheme`, `files.autoSave` | usually immediate |
| `terminal.integrated.*`, `files.watcherExclude`, language server / `python.*` | often needs "Developer: Reload Window" |
| `cursor.*` (Cursor) | may need restart |

## Step 8: Report (template)

```
Updated <SETTINGS>
- Set "<KEY>": <VALUE> (was: <old or "unset">)
- Backup: <backup path>
- Validation: OK
- Reload needed: <no | Reload Window | restart>
Undo: cp <backup path> <SETTINGS>
```

## Common requests -> settings

| User request | Key | Typical VALUE |
|--------------|-----|---------------|
| bigger/smaller font | `editor.fontSize` | `14`-`18` |
| tab size | `editor.tabSize` | `2` or `4` |
| spaces vs tabs | `editor.insertSpaces` | `true` |
| format on save | `editor.formatOnSave` | `true` |
| word wrap | `editor.wordWrap` | `"on"` |
| theme | `workbench.colorTheme` | `"Default Dark Modern"` |
| icon theme | `workbench.iconTheme` | theme id string |
| hide minimap | `editor.minimap.enabled` | `false` |
| auto save | `files.autoSave` | `"afterDelay"` |
| line numbers | `editor.lineNumbers` | `"on"` / `"relative"` / `"off"` |
| bracket pair colors | `editor.bracketPairColorization.enabled` | `true` |
| cursor style | `editor.cursorStyle` | `"line"` / `"block"` |
| smooth scrolling | `editor.smoothScrolling` | `true` |
| terminal font size | `terminal.integrated.fontSize` | `13` |
| sidebar on right | `workbench.sideBar.location` | `"right"` |
| exclude files from explorer | `files.exclude` | object `{"**/.DS_Store": true}` (merge, do not replace) |

Object/array settings (`files.exclude`, `search.exclude`, `files.associations`): **merge into the existing object**, never replace it.

## Verification checklist

- [ ] Correct editor + scope + path chosen
- [ ] Pre-edit validation was OK
- [ ] Backup exists
- [ ] Only the requested key changed; comments preserved
- [ ] Post-edit validation OK; key appears exactly once
- [ ] User told about reload/undo

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| Comments vanished | Used `json.dump` on commented file | Restore backup; redo with 5B |
| Editor shows "Unable to write settings" / red squiggles | Invalid JSON (missing comma) | Validate; restore backup |
| Setting has no effect | Wrong editor's file, or workspace overrides user | Re-check Step 0/1; check `.vscode/settings.json` |
| Setting has no effect (Remote-SSH) | Edited remote file instead of local user settings | Explain; user must edit local settings or use workspace settings |
| Key flagged unknown | Misspelled / extension not installed | Verify name in Settings UI |
