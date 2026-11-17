---
name: create-rule
description: >-
  Creates persistent AI guidance rule files: Cursor rules in
  .cursor/rules/*.mdc (always-apply, glob-scoped, agent-requested, or manual),
  plus VS Code/Copilot equivalents (.github/copilot-instructions.md,
  .github/instructions/*.instructions.md) and AGENTS.md. Use when the user asks
  to create a rule, add coding standards or project conventions, set
  file-specific patterns, write RULE.md or .mdc files, or asks about
  .cursor/rules/, AGENTS.md, or copilot-instructions.
---

# Create Rule

Write a small, concrete rule file that gives the AI persistent guidance.
Follow **Steps 0 -> 7 in order**. Do not skip steps.

## When to use

- User says: "create a rule", "add a rule", "make this a convention", "always do X in this repo", "for `*.ts` files do Y".
- User asks about `.cursor/rules/`, `.mdc`, `AGENTS.md`, `copilot-instructions.md`.
- Earlier chat established a repeated preference that should persist.

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| User wants a multi-step workflow / procedure the AI runs on demand | `create-skill` |
| User wants a specialized delegate agent | `create-subagent` |
| User wants to run a script on an event (before shell, after edit) | `create-hook` |
| User wants to change editor settings (font, theme) | `update-cursor-settings` |
| User wants to convert existing rules/commands to skills | `migrate-to-skills` |

## Hard rules

1. **Never overwrite an existing rule file.** If the path exists, read it and ask: "Edit the existing rule, or create a new one with a different name?"
2. **One concern per rule file.** If the request has 2+ unrelated topics, create 2+ files.
3. **Keep rule body under 50 lines** (hard cap 500). Cut explanations; keep imperative bullets and BAD/GOOD examples.
4. **Do not guess globs.** If the user says "for TypeScript files" and gave no pattern, propose `**/*.ts` AND ask them to confirm.
5. **Do not put YAML comments on the same line as a value** in a real rule file (no `globs: **/*.ts  # comment`).
6. File names are lowercase kebab-case: `typescript-standards.mdc`.
7. Never write into `~/.cursor/skills-cursor/` (reserved, managed by Cursor).
8. Do not invent frontmatter fields. Cursor `.mdc` uses ONLY: `description`, `globs`, `alwaysApply`.

## Variables (fill these in during Steps 0-2)

```
HARNESS     = cursor | vscode | agents-md | multiple
SCOPE       = always | glob | agent-requested | manual
GLOBS       = e.g. **/*.ts            (only when SCOPE=glob)
RULE_NAME   = kebab-case, no extension
DESCRIPTION = one sentence: what the rule enforces
RULE_PATH   = see Step 4 table
```

---

## Step 0: Pick the harness (where the rule must work)

| Signal | HARNESS |
|--------|---------|
| User is in Cursor, or repo has `.cursor/` | `cursor` |
| User is in VS Code (Copilot), or repo has `.github/copilot-instructions.md` | `vscode` |
| User says "works everywhere" / unknown / team uses several tools | `agents-md` (and optionally also write the harness-specific file) |
| User says "both" | `multiple` -> do Step 4 once per harness |

Check with:

```bash
ls -d .cursor/rules .github/instructions .github/copilot-instructions.md AGENTS.md 2>/dev/null
```

If still unclear, ask: "Should this rule be for Cursor, VS Code Copilot, or a generic `AGENTS.md`?"

## Step 1: Gather requirements

First **infer from the conversation**. Only ask what is still missing, in ONE message.

Questions (ask only the missing ones):

1. "What should this rule enforce or teach?" (-> DESCRIPTION + body)
2. "Should it always apply, or only when working with specific files?" (-> SCOPE)
3. If files: "Which file patterns? (e.g. `**/*.ts`, `backend/**/*.py`)" (-> GLOBS)

If the user already answered, do **not** re-ask.

## Step 2: Choose the rule type (decision table)

| User intent | SCOPE | Cursor `.mdc` frontmatter |
|-------------|-------|---------------------------|
| Applies to every conversation (core standards, safety rules) | `always` | `alwaysApply: true` (+ description) |
| Applies when certain files are involved | `glob` | `globs: <pattern>` + `alwaysApply: false` |
| AI decides based on relevance (topic-specific guidance) | `agent-requested` | `description: ...` (specific!) + `alwaysApply: false`, NO globs |
| Only when user @-mentions it | `manual` | no globs, `alwaysApply: false`, may omit description |

Default when user is vague: `agent-requested` for topic rules; ask if it should be `always`.

## Step 3: Check for existing rules and duplicates

```bash
ls .cursor/rules 2>/dev/null
ls .github/instructions 2>/dev/null
# look for overlap on the topic keyword (replace KEYWORD)
rg -il "KEYWORD" .cursor/rules .github/instructions .github/copilot-instructions.md AGENTS.md 2>/dev/null
```

- Overlap found -> tell the user and propose editing the existing file instead.
- `mkdir -p .cursor/rules` (Cursor) before writing.

## Step 4: Decide RULE_PATH

| HARNESS | RULE_PATH | Format |
|---------|-----------|--------|
| cursor (project) | `.cursor/rules/<RULE_NAME>.mdc` | `.mdc` with frontmatter (Step 5A) |
| vscode, SCOPE=always | `.github/copilot-instructions.md` | plain markdown, **no frontmatter** (append a section if file exists) |
| vscode, SCOPE=glob | `.github/instructions/<RULE_NAME>.instructions.md` | frontmatter `applyTo` (Step 5B) |
| agents-md | `AGENTS.md` at repo root | plain markdown (append a section if exists) |

Nested rules: Cursor also reads `.cursor/rules/` in subdirectories; use the nested dir only if the user wants the rule scoped to a sub-project.

## Step 5: Write the file

### 5A. Cursor `.mdc` templates (copy exactly, fill the placeholders)

Always apply:

```markdown
---
description: <DESCRIPTION>
alwaysApply: true
---

# <Title>

- <imperative rule 1>
- <imperative rule 2>
```

File-specific:

```markdown
---
description: <DESCRIPTION>
globs: <GLOBS>
alwaysApply: false
---

# <Title>

- <imperative rule 1>
```

Agent-requested (no globs):

```markdown
---
description: <Specific sentence saying WHEN this is relevant, with trigger words>
alwaysApply: false
---

# <Title>

- <imperative rule 1>
```

### 5B. VS Code path-specific instructions

```markdown
---
applyTo: "<GLOBS>"
---

# <Title>

- <imperative rule 1>
```

(`copilot-instructions.md` and `AGENTS.md`: no frontmatter, just markdown headings + bullets.)

### 5C. Body writing rules

- Imperative bullets: "Use X", "Never Y". No essays.
- Add one BAD/GOOD example if the rule is about code shape:

```
// BAD
try { await fetchData(); } catch (e) {}
// GOOD
try { await fetchData(); } catch (e) { logger.error('fetch failed', { error: e }); throw e; }
```

- Use the same term everywhere (do not mix "route"/"endpoint"/"path").
- Do not restate things any model already knows (e.g. "write clean code").

## Step 6: Verify (run these)

```bash
head -n 8 RULE_PATH          # frontmatter is first, delimited by --- lines
wc -l RULE_PATH              # must be < 500, aim < 50
# if SCOPE=glob: confirm the glob matches real files (replace the pattern)
git ls-files ':(glob)**/*.ts' | head -n 5
```

Verification checklist:

- [ ] File is in the correct directory and has the correct extension (`.mdc` for Cursor)
- [ ] Frontmatter starts at line 1, uses only allowed fields
- [ ] `alwaysApply` is `true` only for SCOPE=always
- [ ] `globs` present only for SCOPE=glob, and matches at least one real file (or user confirmed it is for future files)
- [ ] Single concern, body < 50 lines
- [ ] No existing file was overwritten

## Step 7: Report (use this template)

```
Created rule: <RULE_PATH>
Type: <always | file-specific (<GLOBS>) | agent-requested | manual>
Summary: <one line of what it enforces>
Note: <e.g. "Start a new chat for the rule to load" / "Not committed">
```

Do not commit unless the user asks.

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| Rule never triggers (glob type) | Glob wrong or YAML broken | Re-check Step 6 `git ls-files` test; remove inline comments; keep frontmatter at line 1 |
| Rule always loads when it should not | `alwaysApply: true` set by mistake | Set `false` |
| Agent-requested rule never picked | Vague description | Rewrite description with concrete trigger words |
| File ignored in VS Code | Wrong path/extension | Must be `.github/instructions/*.instructions.md` with `applyTo` |
| Rule too long, ignored in practice | Over 50 lines / multiple concerns | Split into several files |
