---
name: statusline
description: >-
  Configure a custom status line for the Cursor CLI agent (`cursor-agent`): a
  script that receives session JSON on stdin and prints text shown above the
  prompt (model, context %, git branch, cwd). Invoke with /statusline when the
  user mentions status line, statusLine, CLI status bar, prompt footer, or wants
  session context shown in the CLI. Cursor CLI feature; the same stdin-JSON
  script format is compatible with Claude Code's `statusLine` setting. Does
  nothing for VS Code itself.
disable-model-invocation: true
---

# Statusline (Cursor CLI status line)

**Scope.** This configures the **Cursor CLI** (`cursor-agent`) status line only. VS Code's own status bar cannot be configured by this skill. If the user is in VS Code and does not use the Cursor CLI or Claude Code, say so (Step 0) and stop.

Follow **Steps 0 -> 7 in order**.

## Hard rules

1. Back up before editing: copy `~/.cursor/cli-config.json` to `~/.cursor/cli-config.json.bak` if it exists.
2. MERGE the `statusLine` key into existing JSON. NEVER overwrite other keys.
3. The script must be fast (< 200 ms), read stdin, print to stdout, never prompt, never call network/LLM.
4. Every field read from the payload must have a fallback (`// 0`, `// empty`) because many fields are absent/null.
5. Test with mock input (Step 5) BEFORE telling the user it works.
6. Do not commit anything.

## Variables

| Var | Value |
|-----|-------|
| `CFG` | `~/.cursor/cli-config.json` |
| `SCRIPT` | `~/.cursor/statusline.sh` |
| Claude Code alt | `~/.claude/settings.json` + `~/.claude/statusline.sh` (same stdin schema) |

## Step 0 - Applicability check

```bash
command -v cursor-agent agent claude 2>/dev/null; command -v jq; ls -la ~/.cursor/cli-config.json 2>&1
```

| Situation | Action |
|-----------|--------|
| Cursor CLI present (or user says they use it) | Continue with `CFG` |
| Only Claude Code present | Use the Claude Code alt paths; settings key is `statusLine` with the same `{type, command, padding}` shape. Continue. |
| Neither present / user only uses VS Code UI | Say: "A status line applies to the Cursor CLI or Claude Code terminal UIs, not VS Code's status bar." Offer (optional) a bash `PS1` prompt snippet instead. STOP otherwise. |
| `jq` missing | Install (`sudo dnf install jq` / `apt install jq` / `brew install jq`) or write the script without jq using python3 (Step 3 variant P). Ask before installing. |

## Step 1 - Ask what to show (ONE question, then proceed)

Ask: "Which fields? (a) model + context % (default) (b) + git branch & dir (c) + progress bar (d) custom". If the user already said, skip. Default to (a) when unsure.

## Step 2 - Payload reference (stdin JSON)

| Field | Notes |
|-------|-------|
| `model.display_name` | e.g. "Claude 4 Opus" |
| `model.param_summary` | may be absent |
| `model.max_mode` | only when true |
| `context_window.used_percentage` | may be null early. ALWAYS `// 0` |
| `context_window.remaining_percentage` | may be null |
| `context_window.context_window_size` | tokens |
| `cwd`, `workspace.current_dir` | same value |
| `session_name` | absent unless named |
| `worktree.name` / `worktree.path` | only in worktrees |
| `vim.mode` | only when vim mode on |
| `autorun` | bool |
| `version` | CLI version |
| `render_width_chars` | usable width |

Render rules: multiple output lines = multiple rows; ANSI colors OK; non-zero exit with empty stdout keeps previous text; killed on timeout (default 2000 ms) or newer update; min refresh 300 ms.

## Step 3 - Write the script (pick ONE variant)

Create `SCRIPT`, then `chmod +x`.

**Variant A - model + context %**

```bash
#!/usr/bin/env bash
payload=$(cat)
model=$(echo "$payload" | jq -r '.model.display_name // "model"')
pct=$(echo "$payload" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
printf "\033[90m%s  ctx %s%%\033[0m" "$model" "$pct"
```

**Variant B - two lines with dir + git branch (no emojis)**

```bash
#!/usr/bin/env bash
input=$(cat)
MODEL=$(echo "$input" | jq -r '.model.display_name // "model"')
DIR=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // "."')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
BRANCH=""
if git -C "$DIR" rev-parse --git-dir >/dev/null 2>&1; then
  BRANCH=" | $(git -C "$DIR" branch --show-current 2>/dev/null)"
fi
echo -e "\033[36m[$MODEL]\033[0m ${DIR##*/}$BRANCH"
echo -e "ctx ${PCT}%"
```

**Variant C - progress bar**

```bash
#!/usr/bin/env bash
input=$(cat)
MODEL=$(echo "$input" | jq -r '.model.display_name // "model"')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
BAR_WIDTH=10
FILLED=$((PCT * BAR_WIDTH / 100)); [ "$FILLED" -gt "$BAR_WIDTH" ] && FILLED=$BAR_WIDTH
EMPTY=$((BAR_WIDTH - FILLED))
BAR=""
[ "$FILLED" -gt 0 ] && printf -v FILL "%${FILLED}s" "" && BAR="${FILL// /#}"
[ "$EMPTY" -gt 0 ] && printf -v PAD "%${EMPTY}s" "" && BAR="${BAR}${PAD// /-}"
echo "[$MODEL] [$BAR] $PCT%"
```

**Variant P - no jq (python3)**

```bash
#!/usr/bin/env bash
python3 -c '
import json,sys
d=json.load(sys.stdin)
m=(d.get("model") or {}).get("display_name","model")
p=((d.get("context_window") or {}).get("used_percentage")) or 0
print(f"{m}  ctx {int(p)}%")
'
```

## Step 4 - Register in config (merge, do not overwrite)

```bash
CFG=~/.cursor/cli-config.json
mkdir -p ~/.cursor
[ -f "$CFG" ] && cp "$CFG" "$CFG.bak" || echo '{}' > "$CFG"
tmp=$(mktemp)
jq '.statusLine = {"type":"command","command":"~/.cursor/statusline.sh","padding":2}' "$CFG" > "$tmp" && mv "$tmp" "$CFG"
jq . "$CFG"
```

Optional fields: `padding` (default 0), `updateIntervalMs` (default 300, min 300), `timeoutMs` (default 2000). `command` may also be an inline command, e.g. `jq -r '"[\(.model.display_name)] \(.context_window.used_percentage // 0)%"'`.

If `jq` write fails, restore: `cp "$CFG.bak" "$CFG"`.

## Step 5 - Test with mock input (REQUIRED)

```bash
echo '{"model":{"display_name":"Opus"},"context_window":{"used_percentage":25},"workspace":{"current_dir":"'"$PWD"'"}}' | ~/.cursor/statusline.sh
echo "exit=$?"
echo '{}' | ~/.cursor/statusline.sh; echo "exit=$?"   # absent-field test
```

Pass criteria: prints text, `exit=0` both times, no `null` shown. Fail -> fix fallbacks.

## Step 6 - Tell the user

```
Status line configured.
Script: ~/.cursor/statusline.sh  (variant <A|B|C|P>)
Config: ~/.cursor/cli-config.json (backup: cli-config.json.bak)
Restart the Cursor CLI session to see it. To remove: delete the "statusLine" key from the config.
```

## Step 7 - Removal / change (only if asked)

- Remove: `jq 'del(.statusLine)' "$CFG" > "$tmp" && mv "$tmp" "$CFG"`.
- Change fields: edit `SCRIPT`; no config change needed.

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Nothing shows | Script not executable (`chmod +x`), wrong path, or exit non-zero with empty stdout |
| Shows "null" | Add `// 0` / `// ""` fallbacks |
| Flicker/lag | Script too slow; remove git calls or network |
| Works in terminal, not in CLI | Command is spawned without a shell: use absolute path or `~/` form, no pipes unless wrapped in a script |
