---
name: create-subagent
description: >-
  Creates custom subagent definition files (markdown with name + description
  frontmatter and a system-prompt body) such as code reviewers, debuggers, or
  domain specialists. Cursor location: .cursor/agents/ or ~/.cursor/agents/;
  includes a VS Code custom-agent mapping. Use when the user wants to create a
  new type of subagent, task-specific agent, or domain-specific assistant with
  a custom prompt.
disable-model-invocation: true
---

# Create Subagent

Create a specialized agent definition that runs in an isolated context with its own system prompt.
Follow **Steps 0 -> 7 in order**.

## When to use

- User asks to "create a subagent / custom agent / reviewer agent / debugger agent".
- A specialized, repeatable delegation emerged in the chat and should be reusable.

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| Reusable *instructions/workflow* the main agent follows | `create-skill` |
| Always-on guidance | `create-rule` |
| Event automation | `create-hook` |
| One-off delegation right now | Just delegate with your Task/subagent tool; no file needed |

## Hard rules

1. **File format is exactly**: YAML frontmatter with `name` and `description`, then the markdown system prompt body.
2. `name`: lowercase letters and hyphens only; must equal the filename (without `.md`).
3. **Description must say WHEN to delegate**, with trigger words. Add "Use proactively" only if the user wants auto-delegation.
4. **Never overwrite an existing agent file.** Check first (Step 2).
5. One focused job per subagent. If the request has two jobs, make two agents.
6. Do not add frontmatter fields beyond `name` and `description` unless the user explicitly asks (newer Cursor versions support more, e.g. model selection; verify current docs before using them).
7. Do not commit unless asked.

## Variables

```
SCOPE    = project | user
AGENT_NAME   = kebab-case
DESCRIPTION  = when to delegate to this agent (specific!)
AGENT_PATH   = see Step 1 table
```

## Step 0: Gather requirements

Infer from the conversation; ask only what is missing, in one message:

1. What job should the subagent do? (-> body)
2. Project (shared in repo) or personal (all projects)? (-> SCOPE)
3. Should it be delegated to automatically ("proactively") or only when asked?
4. Required output format? Constraints (read-only? no network?)

## Step 1: Choose location (decision table)

| Scope | Cursor path | Priority | Notes |
|-------|-------------|----------|-------|
| project | `.cursor/agents/<AGENT_NAME>.md` | higher | Commit to share with team. Read by Cursor app, CLI, cloud agents. |
| user | `~/.cursor/agents/<AGENT_NAME>.md` | lower | Read by the Cursor **desktop app** (and some self-hosted workers). **CLI and hosted cloud agents do NOT read it** -> use project scope there. |

If two agents share a name, the higher-priority (project) one wins.

**VS Code Copilot mapping (use when the user is in VS Code; verify against current VS Code docs if it does not load):**

| Scope | VS Code path | Format |
|-------|--------------|--------|
| project | `.github/agents/<AGENT_NAME>.agent.md` | frontmatter `description` (+ optional `name`, `tools`), body = instructions |
| Claude-style | `.claude/agents/<AGENT_NAME>.md` | frontmatter `name`, `description`, body = system prompt |

## Step 2: Check for collisions

```bash
mkdir -p .cursor/agents                       # or ~/.cursor/agents
ls .cursor/agents ~/.cursor/agents 2>/dev/null
test -e .cursor/agents/AGENT_NAME.md && echo "EXISTS - ask user" || echo "free"
```

## Step 3: Write the description

| Bad | Good |
|-----|------|
| "Helps with code" | "Expert code review specialist. Reviews code for quality, security, maintainability. Use immediately after writing or modifying code." |
| "Debugger" | "Debugging specialist for errors, test failures, unexpected behavior. Use proactively when encountering any issue." |

Pattern: `<Role>. <What it does>. Use when <triggers>.`

## Step 4: Write the file

Template (copy exactly, fill placeholders):

```markdown
---
name: <AGENT_NAME>
description: <DESCRIPTION>
---

You are a <role>.

When invoked:
1. <first concrete action, e.g. run `git diff`>
2. <second action>
3. <third action>

Checklist / process:
- <bullet>
- <bullet>

Output format:
- <section 1>
- <section 2>

Constraints:
- <e.g. do not modify files / only read-only commands>
```

### Reference example: code-reviewer

```markdown
---
name: code-reviewer
description: Expert code review specialist. Proactively reviews code for quality, security, and maintainability. Use immediately after writing or modifying code.
---

You are a senior code reviewer ensuring high standards of code quality and security.

When invoked:
1. Run git diff to see recent changes
2. Focus on modified files
3. Begin review immediately

Review checklist:
- Code is clear and readable
- Functions and variables are well-named
- No duplicated code
- Proper error handling
- No exposed secrets or API keys
- Input validation implemented
- Good test coverage
- Performance considerations addressed

Provide feedback organized by priority:
- Critical issues (must fix)
- Warnings (should fix)
- Suggestions (consider improving)

Include specific examples of how to fix issues.
```

### Reference example: debugger

```markdown
---
name: debugger
description: Debugging specialist for errors, test failures, and unexpected behavior. Use proactively when encountering any issues.
---

You are an expert debugger specializing in root cause analysis.

When invoked:
1. Capture error message and stack trace
2. Identify reproduction steps
3. Isolate the failure location
4. Implement minimal fix
5. Verify solution works

For each issue, provide:
- Root cause explanation
- Evidence supporting the diagnosis
- Specific code fix
- Testing approach
- Prevention recommendations

Focus on fixing the underlying issue, not the symptoms.
```

## Step 5: Validate

```bash
head -n 6 AGENT_PATH
python3 - AGENT_PATH <<'PY'
import re, sys, pathlib
p = pathlib.Path(sys.argv[1]).expanduser()
t = p.read_text(encoding="utf-8")
m = re.match(r"---\r?\n(.*?)\r?\n---\r?\n(.+)", t, re.S)
errs = []
if not m: errs.append("frontmatter missing or body empty")
else:
    fm = m.group(1)
    nm = re.search(r"^name:\s*(\S+)\s*$", fm, re.M)
    if not nm: errs.append("no name")
    elif nm.group(1) != p.stem.replace(".agent", ""): errs.append("name != filename")
    elif not re.fullmatch(r"[a-z]+(-[a-z]+)*", nm.group(1)): errs.append("name must be lowercase letters/hyphens")
    if not re.search(r"^description:", fm, re.M): errs.append("no description")
print("FAIL: " + "; ".join(errs) if errs else "OK")
PY
```

## Step 6: Test

Ask the main agent: `Use the <AGENT_NAME> subagent to <small concrete task>`.
If it is not found: see failure modes. Start a new chat after creating the file if the agent list was already loaded.

## Step 7: Report (template)

```
Created subagent: <AGENT_PATH>
Name: <AGENT_NAME>
Delegates when: <DESCRIPTION>
Scope: <project (shared) | user (personal; desktop app only)>
Test: Use the <AGENT_NAME> subagent to <task>
```

## Verification checklist

- [ ] File in the right directory, `.md` extension (`.agent.md` for VS Code)
- [ ] Frontmatter has valid `name` + `description`; name == filename
- [ ] Description states when to delegate
- [ ] Body has: invocation steps, process, output format, constraints
- [ ] Validator prints `OK`
- [ ] No existing agent overwritten

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| "Subagent not found" | Wrong dir, wrong extension, or invalid YAML | Re-check Step 1 path; `.md`; run Step 5 validator |
| Works in app, not in CLI/cloud | User-level agent not read there | Put it in project `.cursor/agents/` |
| Never delegated automatically | Vague description / no "Use proactively" | Add trigger words (+ "Use proactively" if wanted) |
| Agent does too many things | Not focused | Split into multiple agents |
| Shadowed by another agent | Same name at higher priority | Rename |
