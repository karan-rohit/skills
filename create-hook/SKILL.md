---
name: create-hook
description: >-
  Creates Cursor hooks: a hooks.json entry plus a command script (or prompt
  hook) that runs on agent events such as beforeShellExecution, afterFileEdit,
  preToolUse, subagentStart, stop. Cursor-only feature. Use when the user wants
  to create a hook, write hooks.json, add hook scripts, block or audit shell
  commands, format files after edits, or automate behavior around agent events.
---

# Create Hook (Cursor-only)

Create a Cursor hook: a `hooks.json` entry + (usually) a script that reads JSON on stdin and prints JSON on stdout.
Follow **Steps 0 -> 9 in order**.

> **Cursor-only.** Hooks as described here exist in the Cursor app/CLI. VS Code / Copilot has its own, different hook format that this skill does NOT cover. If the user is in VS Code, say so and stop; do not invent a VS Code hook format.

## When to use

- "Create a hook", "add a hook script", "write hooks.json".
- "Block/ask before dangerous shell commands", "run prettier after every edit", "log every tool call", "stop the agent from reading `.env`".

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| Persistent text guidance for the AI | `create-rule` |
| Reusable workflow instructions | `create-skill` |
| Git hooks (pre-commit etc.) | Normal git hooks / `.git/hooks`, not this skill |
| Cursor permissions allow/deny lists for the CLI | `update-cli-config` |

## Hard rules

1. **Preserve existing hooks.** If `hooks.json` exists, read it, add only the new entry, keep everything else. Back it up first (Step 3).
2. `hooks.json` must have `"version": 1` and a `"hooks"` object. Only valid JSON (no comments).
3. Use the **narrowest event** that fits (Step 2 table).
4. Return **only the output fields the event supports** (Step 5 table).
5. **Start without a matcher** (or a trivial one). Add a tighter matcher only after the hook is proven to fire. Matchers are **JavaScript regex** (`\s`, not POSIX `[[:space:]]`).
6. Every script must: have a shebang, be `chmod +x`, and any helper binary it calls (`jq`, `python3`, `node`) must be verified with `command -v`.
7. For hooks that must block on failure set `"failClosed": true`. Exit code `2` = block (same as deny). Other non-zero = fail OPEN unless `failClosed`.
8. Never print anything but JSON to stdout from a hook script that returns a decision (debug output goes to a file or stderr).
9. Do not commit unless asked.

## Variables

```
SCOPE      = project | user
HOOKS_JSON = .cursor/hooks.json          (project)  |  ~/.cursor/hooks.json (user)
SCRIPT_DIR = .cursor/hooks/              (project)  |  ~/.cursor/hooks/      (user)
EVENT      = one event name from Step 2
KIND       = command | prompt
MATCHER    = none | simple regex
FAIL_MODE  = open | closed
CMD_PATH   = project: .cursor/hooks/<name>.sh   |  user: ./hooks/<name>.sh
```

Path rule: **project hooks run from the project root**; **user hooks run from `~/.cursor/`**. The `command` string in `hooks.json` must be relative to that.

## Step 0: Confirm Cursor

If the user is not using Cursor (e.g. plain VS Code): tell them "Cursor hooks only work in Cursor; VS Code uses a different mechanism I'm not covering here." Stop.

## Step 1: Gather requirements (infer first, ask only what is missing)

1. Scope: project (shared, committed) or user (personal)? Default **project** if it should be shared with the repo.
2. Trigger: which event?
3. Behavior: audit only / allow-deny-ask / rewrite input / inject context / follow-up?
4. Implementation: script (default) or prompt hook?
5. Filter: only certain commands/tools?
6. Safety: fail open (default) or closed?

## Step 2: Choose the event (decision table)

| Goal | EVENT |
|------|-------|
| Block/approve/ask about shell commands | `beforeShellExecution` |
| Audit shell command output | `afterShellExecution` |
| Format/lint files after the agent edits | `afterFileEdit` |
| Block or rewrite a specific tool call (any tool) | `preToolUse` |
| Add context after a tool succeeds | `postToolUse` |
| React to tool failure | `postToolUseFailure` |
| Control whether subagents may run | `subagentStart` |
| Chain/continue after a subagent finishes | `subagentStop` |
| Check prompts for secrets/policy | `beforeSubmitPrompt` |
| Protect MCP tool calls | `beforeMCPExecution` (audit: `afterMCPExecution`) |
| Control file reads | `beforeReadFile` |
| Session setup/audit | `sessionStart` / `sessionEnd` |
| Agent finished | `stop` |
| Track responses/thoughts | `afterAgentResponse` / `afterAgentThought` |
| Observe context compaction | `preCompact` |
| Tab (inline completion) file access/edits | `beforeTabFileRead` / `afterTabFileEdit` |

Rewrite a tool call -> `preToolUse`. Gate only shell -> `beforeShellExecution`.

## Step 3: Locate and back up existing config

```bash
# project
ls -la .cursor/hooks.json .cursor/hooks 2>/dev/null
# user
ls -la ~/.cursor/hooks.json ~/.cursor/hooks 2>/dev/null

# if hooks.json exists, back it up (replace path)
cp .cursor/hooks.json .cursor/hooks.json.bak.$(date +%Y%m%d%H%M%S)
```

If `hooks.json` does not exist, create:

```json
{
  "version": 1,
  "hooks": {}
}
```

## Step 4: Write the hooks.json entry

Hook definition fields (all optional except `command` for command hooks / `prompt` for prompt hooks):

| Field | Meaning |
|-------|---------|
| `command` | script path or shell command (command hooks) |
| `type` | `"command"` (default) or `"prompt"` |
| `prompt` | text for prompt hooks; include `$ARGUMENTS` for the hook input |
| `timeout` | seconds |
| `matcher` | JS regex filter (see matcher table) |
| `failClosed` | block the action if hook crashes/times out/returns invalid JSON |
| `loop_limit` | for `stop` / `subagentStop` follow-up loops |

Matcher targets:

| Event | Matcher matches |
|-------|-----------------|
| `preToolUse`/`postToolUse`/`postToolUseFailure` | tool type: `Shell`, `Read`, `Write`, `Task`, MCP as `MCP: ...` |
| `subagentStart`/`subagentStop` | subagent type: `generalPurpose`, `explore`, `shell` ... |
| `beforeShellExecution`/`afterShellExecution` | the full shell command string |
| `beforeReadFile` | tool type: `Read`, `TabRead` |
| `afterFileEdit` | tool type: `Write`, `TabWrite` |
| `beforeSubmitPrompt` | the value `UserPromptSubmit` |

Entry shape (merge into the existing `hooks.<EVENT>` array; append, never replace):

```json
{
  "version": 1,
  "hooks": {
    "<EVENT>": [
      { "command": ".cursor/hooks/<name>.sh", "timeout": 10 }
    ]
  }
}
```

Validate JSON after editing:

```bash
python3 -c "import json,sys; json.load(open(sys.argv[1])); print('hooks.json OK')" .cursor/hooks.json
```

## Step 5: Know what the event may return

| Event | Allowed output fields |
|-------|-----------------------|
| `preToolUse` | `permission`, `user_message`, `agent_message`, `updated_input` |
| `postToolUse` | `additional_context`; for MCP tools also `updated_mcp_tool_output` |
| `subagentStart` | `permission`, `user_message` |
| `subagentStop` | `followup_message` |
| `beforeShellExecution` / `beforeMCPExecution` | `permission`, `user_message`, `agent_message` |

`permission` values: `"allow"`, `"deny"`, `"ask"`. Exit `0` = ok, exit `2` = block.
For events not in this table, output `{}` (or nothing) and use the hook only for side effects (logging, formatting).

## Step 6: Write the script (command hooks)

Always start with the **debug-capture** version first if you do not know the exact input JSON for this event:

```bash
#!/bin/bash
# .cursor/hooks/debug-input.sh  - saves the raw event JSON so you can see real field names
cat > /tmp/cursor-hook-input.json
echo '{ "permission": "allow" }'
exit 0
```

Then read `/tmp/cursor-hook-input.json` after triggering the event and write the real script against the real field names. Do not guess field names.

### Template A - gate shell commands (`beforeShellExecution`)

```bash
#!/bin/bash
input=$(cat)
command=$(echo "$input" | jq -r '.command // empty')

if [[ "$command" =~ (curl|wget|nc[[:space:]]) ]]; then
  echo '{
    "permission": "ask",
    "user_message": "This command may make a network request. Review before continuing.",
    "agent_message": "A hook flagged this shell command as a possible network call."
  }'
  exit 0
fi

echo '{ "permission": "allow" }'
exit 0
```

(Regex inside the **bash script** may use bash syntax. The `matcher` field in hooks.json may NOT.)

### Template B - format after edit (`afterFileEdit`)

```bash
#!/bin/bash
input=$(cat)
file=$(echo "$input" | jq -r '.file_path // empty')   # verify field name with debug-capture
[ -z "$file" ] && exit 0
case "$file" in
  *.ts|*.tsx|*.js|*.json|*.md) command -v npx >/dev/null && npx --no-install prettier --write "$file" >/dev/null 2>&1 ;;
esac
exit 0
```

### Template C - audit log (any event)

```bash
#!/bin/bash
mkdir -p "$HOME/.cursor/hook-logs"
cat >> "$HOME/.cursor/hook-logs/audit.jsonl"
echo >> "$HOME/.cursor/hook-logs/audit.jsonl"
exit 0
```

### Prompt hook alternative (KIND=prompt)

Only for fuzzy policy; prefer scripts when behavior must be exact/auditable.

```json
{
  "version": 1,
  "hooks": {
    "beforeShellExecution": [
      {
        "type": "prompt",
        "prompt": "Does this command look safe to execute? Only allow read-only operations. Here is the hook input: $ARGUMENTS",
        "timeout": 10
      }
    ]
  }
}
```

## Step 7: Make executable and check dependencies

```bash
chmod +x .cursor/hooks/<name>.sh          # user hooks: ~/.cursor/hooks/<name>.sh
head -n 1 .cursor/hooks/<name>.sh         # must show #!/bin/bash (or other valid shebang)
command -v jq || echo "jq MISSING - install it or rewrite using python3"
command -v python3 node 2>/dev/null
```

If `jq` is missing, use Python instead: `python3 -c 'import sys,json; print(json.load(sys.stdin).get("command",""))'`.

## Step 8: Test

1. Dry-run the script directly:

```bash
echo '{"command":"curl https://example.com"}' | .cursor/hooks/<name>.sh; echo "exit=$?"
echo '{"command":"ls"}' | .cursor/hooks/<name>.sh; echo "exit=$?"
```

Output must be valid JSON (or empty) and exit codes as intended.

2. Trigger the real event in Cursor (e.g. ask the agent to run `curl example.com`).
3. If it did not fire: open Cursor Settings -> **Hooks** tab, or the **Hooks** output channel. Cursor reloads `hooks.json` on save; if still not loaded, restart Cursor.
4. If you added a matcher and the hook stopped firing: remove the matcher, confirm it fires, then re-add a simpler one.

## Step 9: Report (template)

```
Hook created
- Config: <HOOKS_JSON> (event: <EVENT>, matcher: <none|...>, failClosed: <true|false>)
- Script: <path> (executable, deps: <jq/python3/...>)
- Behavior: <one line>
- Tested: <dry-run result> / <live trigger result or "needs live test">
- Debug: Cursor Settings -> Hooks tab or Hooks output channel
```

## Verification checklist

- [ ] Correct location (project vs user) and path style
- [ ] `hooks.json` valid JSON, `version: 1`, existing hooks preserved
- [ ] Narrowest event; matcher absent or simple JS regex
- [ ] Output uses only supported fields for that event
- [ ] Script executable, shebang present, dependencies exist
- [ ] Dry-run passes for both a matching and non-matching input
- [ ] `failClosed` set deliberately

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| Hook never runs | JSON invalid / wrong path base / bad matcher | Validate JSON; project paths from repo root, user paths from `~/.cursor/`; remove matcher; restart Cursor |
| "permission denied" | Script not executable | `chmod +x` |
| Hook silently ignored on error | Fail-open default | Set `"failClosed": true` if it must block |
| Agent ignores your decision | Returned unsupported fields or non-JSON text | Print only JSON, only allowed fields |
| `jq: command not found` | jq not installed | Install jq or use python3 snippet |
| Matcher works in grep, not in Cursor | POSIX syntax used | Use JS regex (`\s`) or drop the matcher and filter in the script |
