---
name: update-cli-config
description: >-
  Views and modifies Cursor CLI configuration in ~/.cursor/cli-config.json
  (permissions allow/deny, approval mode, vim mode, display options, sandbox,
  network, attribution, web-fetch allowlist, subagent models). Cursor-CLI-only.
  Use when the user wants to change CLI settings, configure CLI permissions,
  switch approval mode, enable vim mode, toggle display options, or configure
  the CLI sandbox.
---

# Update Cursor CLI Config (Cursor CLI only)

Edit `~/.cursor/cli-config.json` safely. Follow **Steps 0 -> 7 in order**.

> **Cursor CLI only.** This file does nothing for VS Code or the Cursor IDE. For editor settings use `update-cursor-settings`. If the user is in VS Code, say this skill does not apply.

## When to use

- "Enable vim mode in the CLI", "show thinking blocks", "allow `Shell(git *)`", "turn on sandbox", "change CLI approval mode", "set CLI attribution", "allow web fetch for docs.github.com".

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| IDE/VS Code editor settings | `update-cursor-settings` |
| Cursor IDE attribution | UI: Cursor Settings > Agent > Attribution |
| Agent hooks | `create-hook` |

## Hard rules

1. **Read the file first; never overwrite from scratch.** Back it up before writing.
2. **Do not edit internal/cached fields**: `version`, `model`, `selectedModel`, `modelParameters`, `hasChangedDefaultModel`, `privacyCache`, `authInfo`, `showSandboxIntro`, `conversationClassificationScoredConversations`. If the user asks to change the model, tell them to use the CLI model picker.
3. **Keep `permissions` present** (it is required). Never delete it; only add/remove entries inside `allow`/`deny` arrays.
4. **Ask for explicit confirmation before any security-loosening change**: approving everything (`approvalMode` away from `"allowlist"`), adding broad allow patterns like `Shell(**)`, `webFetchDomainAllowlist: ["*"]`, `sandbox.networkAccess: "allow_all"`, disabling sandbox. Show the exact diff first.
5. **Do not guess enum values.** Use only values in the table below. For "Run Everything" approval mode, the exact stored value is not documented here: tell the user to use the CLI flag `--force`/`--yolo` for a session, or ask them to set it from the CLI UI and then read the file to see the value. Never invent it.
6. Never print `authInfo` or secrets in your answer.
7. The file is plain JSON (no comments): `json.load`/`json.dump` is safe.
8. Changes take effect after **restarting the CLI**.

## Variables

```
CFG   = ~/.cursor/cli-config.json
KEYPATH = dotted path, e.g. editor.vimMode or sandbox.mode
VALUE   = JSON value
```

## Step 0: Confirm the target

| Request | Target |
|---------|--------|
| Applies to all my CLI sessions | `~/.cursor/cli-config.json` |
| Applies only in this repo's CLI sessions | `<repo>/.cursor/cli.json` (project overrides: the CLI merges every `.cursor/cli.json` from git root down to cwd; deeper wins; session-only, never written to the home config) |

## Step 1: Read and show current state

```bash
test -f ~/.cursor/cli-config.json && python3 -c "
import json,os
d=json.load(open(os.path.expanduser('~/.cursor/cli-config.json')))
for k in ('permissions','editor','display','channel','maxMode','approvalMode','sandbox','network','attribution','webFetchDomainAllowlist','subagentModels','exploreSubagentModel','bedrock'):
    if k in d: print(k, '=', json.dumps(d[k]))
" || echo "no config file yet"
```

(This deliberately skips `authInfo`.) If the file is missing, tell the user to run the Cursor CLI once to create it; do not fabricate a full file (it needs `permissions`).

## Step 2: Settings reference (allowed keys and values)

| Key | Type / allowed values | Notes |
|-----|----------------------|-------|
| `permissions.allow` | string[] | e.g. `"Shell(**)"`, `"Mcp(server-name, tool-name)"` |
| `permissions.deny` | string[] | same pattern format |
| `editor.vimMode` | boolean | vim keybindings in CLI input |
| `editor.defaultBehavior` | `"ide"` \| `"agent"` | default mode |
| `display.showLineNumbers` | boolean (default false) | |
| `display.showThinkingBlocks` | boolean (default false) | |
| `display.showStatusIndicators` | boolean (default false) | |
| `channel` | `"prod"` \| `"lab"` \| `"static"` | release channel |
| `maxMode` | boolean (default false) | higher-quality responses |
| `subagentModels.explore` | `"default"` \| `"inherit"` \| `"disabled"` \| `{ "modelId": str, "parameters"?: [{"id": str, "value": str}], "maxMode"?: bool }` | |
| `exploreSubagentModel` | `"default"` \| `"inherit"` (legacy) | keep in sync: `"inherit"` if explore inherits, else `"default"`. `subagentModels.explore` wins if both set |
| `approvalMode` | `"allowlist"` (default) \| (Run Everything value; see Hard rule 5) | |
| `sandbox.mode` | `"disabled"` \| `"enabled"` (default `"disabled"`) | |
| `sandbox.networkAccess` | `"user_config_only"` \| `"user_config_with_defaults"` \| `"allow_all"` | |
| `sandbox.networkAllowlist` | string[] domains | |
| `network.useHttp1ForAgent` | boolean (default false) | HTTP/1.1 + SSE streaming |
| `bedrock.enabled` | boolean | |
| `bedrock.mode` | `"access-key"` \| `"team-role"` | |
| `bedrock.region` / `testModel` / `teamRoleArn` / `teamExternalId` | string | |
| `attribution.attributeCommitsToAgent` | boolean (default true) | |
| `attribution.attributePRsToAgent` | boolean (default true) | |
| `webFetchDomainAllowlist` | string[] e.g. `"docs.github.com"`, `"*.example.com"`, `"*"` | |

Any key not in this table: do not add it; tell the user it is not documented here.

## Step 3: Map the request (examples)

| User says | KEYPATH = VALUE |
|-----------|-----------------|
| "enable vim mode" | `editor.vimMode` = `true` |
| "show thinking" | `display.showThinkingBlocks` = `true` |
| "turn on sandbox" | `sandbox.mode` = `"enabled"` |
| "stop attributing commits to the agent" | `attribution.attributeCommitsToAgent` = `false` |
| "allow web fetch on docs.github.com" | append `"docs.github.com"` to `webFetchDomainAllowlist` (create the array if missing) |
| "allow git commands without asking" | append `"Shell(git *)"` to `permissions.allow` (confirm pattern with user; Hard rule 4 if broad) |
| "deny rm" | append `"Shell(rm *)"` to `permissions.deny` |
| "run everything" | Hard rule 5 + 4 |

For arrays: **append without duplicates**; do not replace.

## Step 4: Back up

```bash
cp ~/.cursor/cli-config.json ~/.cursor/cli-config.json.bak.$(date +%Y%m%d%H%M%S)
```

## Step 5: Apply

```bash
python3 - "$HOME/.cursor/cli-config.json" "KEYPATH" 'VALUE_AS_JSON' <<'PY'
import json, sys
path, keypath, raw = sys.argv[1], sys.argv[2], sys.argv[3]
val = json.loads(raw)
with open(path) as f: d = json.load(f)
cur = d
parts = keypath.split(".")
for k in parts[:-1]:
    cur = cur.setdefault(k, {})
last = parts[-1]
if isinstance(val, list) and isinstance(cur.get(last), list):   # array merge, no dupes
    for v in val:
        if v not in cur[last]: cur[last].append(v)
else:
    cur[last] = val
with open(path, "w") as f:
    json.dump(d, f, indent=2); f.write("\n")
print("updated", keypath, "=", json.dumps(cur[last]))
PY
```

Array append example: `... "webFetchDomainAllowlist" '["docs.github.com"]'`. String value example: `'"enabled"'`.

## Step 6: Verify

```bash
python3 -c "import json,os; d=json.load(open(os.path.expanduser('~/.cursor/cli-config.json'))); assert 'permissions' in d; print('OK, permissions present')"
```

- [ ] Valid JSON, `permissions` still present
- [ ] Only requested key changed (compare with backup: `diff <(python3 -m json.tool BACKUP) <(python3 -m json.tool ~/.cursor/cli-config.json)`)
- [ ] No internal fields touched

If verification fails: `cp <backup> ~/.cursor/cli-config.json`.

## Step 7: Report (template)

```
Updated ~/.cursor/cli-config.json
- <KEYPATH>: <old> -> <new>
Backup: <path>
Takes effect: after restarting the Cursor CLI
Undo: cp <backup> ~/.cursor/cli-config.json
```

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| CLI ignores change | Not restarted, or project `.cursor/cli.json` overrides it | Restart; check `.cursor/cli.json` files from git root to cwd |
| CLI errors on startup | Invalid enum value / deleted `permissions` | Restore backup |
| Model reverts | Edited managed model fields | Use model picker; revert |
| Wanted "run everything" and unsure of value | Value undocumented | Use `--force`/`--yolo` flag or set via CLI UI, then read file |
