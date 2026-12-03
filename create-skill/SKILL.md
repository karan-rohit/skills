---
name: create-skill
description: >-
  Creates Agent Skills (a directory with SKILL.md + YAML frontmatter) for
  Cursor, VS Code Copilot, or any harness that reads ~/.agents/skills. Use when
  the user wants to author a new skill, asks about SKILL.md structure, or says
  "make this a skill" or "turn this workflow into a skill".
---

# Create Skill

Author a new Agent Skill that a **weak/cheap model can follow without guessing**.
Follow **Steps 0 -> 8 in order**.

## When to use

- "Create a skill for ...", "make this workflow a skill", "write a SKILL.md".
- A workflow from the current chat should be reusable.

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| Always-on short guidance ("always use pnpm") | `create-rule` |
| Event-driven script (before shell, after edit) | `create-hook` |
| Isolated specialist agent with own system prompt | `create-subagent` |
| Convert existing rules/commands into skills | `migrate-to-skills` |

## Hard rules

1. **Never create skills in `~/.cursor/skills-cursor/`** (reserved for Cursor built-ins).
2. **Never overwrite an existing skill directory.** Check first (Step 3). To change one, edit it, do not recreate it.
3. `name`: lowercase letters, digits, hyphens only; <= 64 chars; **must equal the directory name**.
4. `description`: non-empty, <= 1024 chars, **third person** ("Creates ...", not "I can ..."), includes WHAT and WHEN (trigger words).
5. **Default to `disable-model-invocation: true`.** Omit it ONLY when the skill must auto-load from ambient user text; then the description must contain the trigger phrases.
6. If the user gave exact wording for the skill, copy it **verbatim**. Do not paraphrase or add headings around it.
7. `SKILL.md` stays **under 500 lines**. Put long reference material in sibling files, linked directly from `SKILL.md` (one level deep only).
8. Use forward-slash paths only (`scripts/run.sh`).
9. Do not commit unless asked.
10. If the new skill drafts text that will be **sent or published** for peers to read (JIRA, GitHub comments/PRs, design docs, proposals, reviewer replies), its `SKILL.md` **must** explicitly require loading and applying `~/skills/writing-skill/SKILL.md` before preview/publish. State that requirement with the word **must**.

## Variables

```
SKILL_NAME   = kebab-case
SKILL_ROOT   = personal or project skills directory (Step 1)
SKILL_DIR    = SKILL_ROOT/SKILL_NAME
INVOKE_MODE  = manual-only (disable-model-invocation: true) | auto
```

## Step 0: Gather requirements

Infer from the conversation first. Ask ONLY what is missing, in one message:

1. Purpose: what task does it do?
2. Where: personal (all projects) or project (shared in repo)?
3. Trigger: manual `/name` only, or auto-load on certain phrases?
4. Domain knowledge the model would not already know (internal URLs, commands, formats)?
5. Required output format/template?
6. Existing examples/conventions to follow?

If you have an ask-question tool, use it; otherwise ask in plain text.

## Step 1: Choose SKILL_ROOT (decision table)

| Harness / intent | SKILL_ROOT |
|------------------|-----------|
| **Default for this user: personal, works across tools** | `~/skills/` (symlinked to `~/.agents/skills`, `~/.cursor/skills`, `~/.copilot/skills`, `~/.config/opencode/skills`, `~/.claude/skills` via `~/agents/install.sh`) |
| Cursor only, personal | `~/.cursor/skills/` |
| Cursor only, project (shared with team) | `<repo>/.cursor/skills/` |
| VS Code Copilot, project | `<repo>/.github/skills/` (also `<repo>/.agents/skills/`, `<repo>/.claude/skills/`) |
| VS Code Copilot, personal | `~/.copilot/skills/` (also `~/.agents/skills/`, `~/.claude/skills/`) |
| OpenCode, personal | `~/.config/opencode/skills/` (also `~/.agents/skills/`, `~/.claude/skills/`) |

If a skill is not discovered after creation, re-check the harness docs for the current skills directory list (these locations can change). When in doubt, put it in `~/skills/` (or `~/.agents/skills/`) and tell the user. Run `~/agents/install.sh --check` if a harness path looks missing.

## Step 2: Choose name, INVOKE_MODE

- Name pattern (regex): `^[a-z0-9]+(-[a-z0-9]+)*$`. Prefer a verb-noun that is specific: `reviewing-prs`, `create-rule`. Avoid `helper`, `utils`, `tools`.
- INVOKE_MODE:

| User wants | Frontmatter |
|-----------|-------------|
| Only when they type `/name` or name it (DEFAULT) | `disable-model-invocation: true` |
| Auto-load from ambient phrases | omit the field; put triggers in `description` |

## Step 3: Check for collisions

```bash
SKILL_DIR="$HOME/.agents/skills/SKILL_NAME"   # replace root and name
test -e "$SKILL_DIR" && echo "EXISTS - stop and ask user" || echo "free"
ls ~/.agents/skills ~/.cursor/skills 2>/dev/null
```

## Step 4: Write the description

Template: `<Verb>s <what> ... Use when <trigger phrases>. <Constraints, e.g. "Harness-agnostic: git + gh only.">`

| Bad | Good |
|-----|------|
| "Helps with documents" | "Extracts text and tables from PDF files, fills forms. Use when the user mentions PDFs or forms." |
| "I can review code" | "Reviews code for bugs and security following team standards. Use when asked for a code review." |

## Step 5: Write SKILL.md using this skeleton (cheap-model style)

```markdown
---
name: <SKILL_NAME>
description: >-
  <third-person WHAT + WHEN>
disable-model-invocation: true
---

# <Title>

<One sentence goal.> Follow Steps 0 -> N in order. Do not skip.

## When to use
- <bullet triggers>

## When NOT to use
| Situation | Use instead |

## Hard rules
1. <numbered, absolute, testable rules>
2. If this skill publishes peer-facing prose: must apply ~/skills/writing-skill/SKILL.md

## Variables
<fill-in variables the model must set, in a code block>

## Step 0: <name>
<exact commands in fenced bash blocks; expected output; what to do on failure>

## Step 1: ...

## Decision table
| If | Then |

## Output template
<fenced template with <placeholders>>

## Verification checklist
- [ ] ...

## Failure modes
| Symptom | Cause | Fix |
```

Authoring rules for cheap-model reliability:

- One action per step. Give **exact commands**, not "figure out how".
- Use decision tables instead of prose branching.
- Mark harness-specific steps clearly: `**Cursor-only:** ...`.
- Prefer plain `git` / `gh` / shell / file edits. Avoid tool names only one app has; if unavoidable, add a fallback line ("if tool X is missing, do Y").
- Give 1 concrete example per non-obvious format.
- Do not explain basics. Do not include time-sensitive info ("before Aug 2026").
- Pick ONE default tool/approach; mention an escape hatch only when truly needed.

## Step 6: Supporting files (optional)

```
SKILL_NAME/
  SKILL.md          required
  README.md         human docs (not loaded by the model)
  reference.md      optional, linked from SKILL.md
  scripts/          optional; say whether the model should EXECUTE or READ them
```

Link from SKILL.md like: `For field details see [reference.md](reference.md).` Never chain reference -> reference.

## Step 7: Validate (run this)

```bash
SKILL_DIR="$HOME/.agents/skills/SKILL_NAME"   # replace
python3 - "$SKILL_DIR" <<'PY'
import re, sys, pathlib
d = pathlib.Path(sys.argv[1]).expanduser()
f = d / "SKILL.md"
errs = []
if not f.exists():
    sys.exit("FAIL: SKILL.md missing")
t = f.read_text(encoding="utf-8")
m = re.match(r"---\r?\n(.*?)\r?\n---\r?\n", t, re.S)
if not m:
    sys.exit("FAIL: frontmatter must start at line 1 and end with ---")
fm = m.group(1)
nm = re.search(r"^name:\s*(\S+)\s*$", fm, re.M)
if not nm: errs.append("no name:")
else:
    n = nm.group(1)
    if n != d.name: errs.append(f"name {n!r} != dir {d.name!r}")
    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", n) or len(n) > 64: errs.append("bad name format/length")
if not re.search(r"^description:", fm, re.M): errs.append("no description:")
lines = t.count("\n") + 1
if lines >= 500: errs.append(f"{lines} lines (>= 500)")
print("lines:", lines)
print("FAIL: " + "; ".join(errs) if errs else "OK")
PY
```

Verification checklist:

- [ ] Validator prints `OK`
- [ ] Description is third person, has WHAT and WHEN, <= 1024 chars
- [ ] `disable-model-invocation` matches INVOKE_MODE
- [ ] Has: When to use / When not to use / Hard rules / numbered Steps / Verification / Failure modes
- [ ] Commands are exact and copy-pasteable; no placeholders left except documented variables
- [ ] Any user-supplied verbatim text is unchanged
- [ ] All linked files exist, one level deep
- [ ] Not under `~/.cursor/skills-cursor/`

## Step 8: Report (template)

```
Created skill: <SKILL_DIR>/SKILL.md
Invocation: <manual only: /<name> | auto: triggers = ...>
Files: <list>
Validation: OK (<N> lines)
Next: start a new chat/session so the skill list refreshes, then try: /<name> <example>
```

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| Skill not listed | Wrong directory or name != dir | Re-run Step 7; check harness skill paths (Step 1) |
| Model never auto-uses it | `disable-model-invocation: true` or weak description | Omit the field if auto is intended; add trigger phrases |
| Model auto-uses it too often | Description too broad | Narrow it or set `disable-model-invocation: true` |
| Weak model skips steps | Steps vague/prose | Rewrite as numbered steps with exact commands + tables |
| YAML parse error | Unquoted `:` in description | Use folded block `description: >-` as in the skeleton |
