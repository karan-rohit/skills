---
name: migrate-to-skills
description: >-
  Converts "Applied intelligently" Cursor rules (.cursor/rules/*.mdc with a
  description but no globs and no alwaysApply) and slash commands
  (.cursor/commands/*.md) into Agent Skills (.cursor/skills/<name>/SKILL.md),
  copying bodies verbatim, with a backup and undo. Cursor-specific source
  formats. Use when the user wants to migrate rules or commands to skills,
  convert .mdc rules to SKILL.md, or consolidate commands into skills.
disable-model-invocation: true
---

# Migrate Rules and Commands to Skills

**Cursor-specific source formats** (`.cursor/rules/*.mdc`, `.cursor/commands/*.md`). The output (SKILL.md) is portable.
Follow **Steps 0 -> 7 in order**.

> **CRITICAL: bodies are copied byte-for-byte. Never reformat, fix typos, or "improve" them.** The bundled script does this deterministically; **use the script, not hand-retyping**, unless it cannot run.

## When to use

- "Migrate my rules/commands to skills", "convert .mdc to SKILL.md", "turn my slash commands into skills".

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| Create a brand-new skill | `create-skill` |
| Create a brand-new rule | `create-rule` |
| Rule has `globs` or `alwaysApply: true` | Leave it as a rule (script skips these) |

## Hard rules

1. **Dry-run first. Show the user the plan. Apply only after the user says yes** (they invoked migration, but deletion of originals still needs a visible plan).
2. Only migrate rules with `description` AND no `globs` AND not `alwaysApply: true`. Migrate **all** commands.
3. Body content is verbatim. No edits.
4. Ignore `~/.cursor/worktrees/**` and `~/.cursor/skills-cursor/**` (the script already ignores them).
5. Never overwrite an existing `SKILL.md`; the script skips on collision. Report skips.
6. Originals are **moved to a backup** (not destroyed) so undo is possible: `~/.cursor/migrate-to-skills-backup/<timestamp>/`.
7. Skill `name` = filename stem, lowercase letters/digits/hyphens. If sanitized, tell the user.
8. Commands get `disable-model-invocation: true`. Rules do not.
9. Do not commit. Tell the user how to undo.

## Where things go

| Level | Source | Destination |
|-------|--------|-------------|
| Project | `<dir>/.cursor/rules/*.mdc` (any nesting depth) | `<dir>/.cursor/skills/<name>/SKILL.md` |
| Project | `<dir>/.cursor/commands/*.md` | `<dir>/.cursor/skills/<name>/SKILL.md` |
| User | `~/.cursor/commands/*.md` | `~/.cursor/skills/<name>/SKILL.md` |

## Conversion rules (what the script does)

Rule `.mdc` -> `SKILL.md`: add `name`, keep the original `description` lines as-is, drop `globs`/`alwaysApply`, body unchanged.

```
---                                  ---
description: X          ==>          name: my-rule
globs:                               description: X
alwaysApply: false                   ---
---                                  # Title (body, verbatim)
# Title
```

Command `.md` -> `SKILL.md`: add frontmatter (`name`, `description` = first heading text, `disable-model-invocation: true`), blank line, then the original file **verbatim**.

## Variables

```
SCRIPT = ~/.agents/skills/migrate-to-skills/scripts/migrate_to_skills.py
ROOT   = absolute path of the workspace (git root or cwd)
SCOPE  = project | user | both        (default both)
```

## Step 0: Prepare

```bash
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"; echo "$ROOT"
python3 --version
test -f ~/.agents/skills/migrate-to-skills/scripts/migrate_to_skills.py && echo script-ok
```

## Step 1: Dry run (no changes)

```bash
python3 ~/.agents/skills/migrate-to-skills/scripts/migrate_to_skills.py --root "$ROOT" --scope both
```

Output columns: `KIND STATUS SOURCE -> DEST`. Statuses:

| STATUS | Meaning | Action |
|--------|---------|--------|
| `migrate` | will convert | include in plan |
| `skip: has globs (file-scoped rule)` | rule is glob-scoped | leave as rule |
| `skip: alwaysApply true` | always-on rule | leave as rule |
| `skip: no description` / `no frontmatter` | not "applied intelligently" | leave |
| `skip: destination exists` | skill already exists | tell user; do not overwrite |

If `0 to migrate`: report "nothing to migrate" and stop.

## Step 2: Show the plan, ask to proceed

Use this message:

```
Found <N> item(s) to migrate (<R> rules, <C> commands); <S> skipped.
<table of SOURCE -> DEST>
Originals will be moved to ~/.cursor/migrate-to-skills-backup/<timestamp>/ (undo available).
Proceed? (yes/no)
```

Do not continue without a yes.

## Step 3: Apply

```bash
python3 ~/.agents/skills/migrate-to-skills/scripts/migrate_to_skills.py --root "$ROOT" --scope both --apply
```

Optional safer variant (keep originals in place too): add `--keep-originals`.
Save the printed `Undo with:` line; it contains the manifest path.

## Step 4: Verify

```bash
# for each migrated DEST path printed above:
head -n 8 "<DEST>"
# confirm originals gone (unless --keep-originals) and backup exists
ls ~/.cursor/migrate-to-skills-backup/*/files | tail
# verbatim check for one rule: diff body of backup vs new (body = after 2nd '---' line)
```

Checklist:

- [ ] Each `SKILL.md` starts with `---`, has `name` equal to its directory name
- [ ] Commands have `disable-model-invocation: true`; rules do not
- [ ] Bodies unchanged (spot-check one with `diff`)
- [ ] Backup manifest exists

## Step 5: Fallback if Python is unavailable

For each item: read the original; create `<skills_root>/<name>/SKILL.md` with the frontmatter above + body copied exactly (file-edit tool, not retyping from memory); copy the original to a backup folder; then delete the original. Never alter the body.

## Step 6: Undo (when user asks)

```bash
python3 ~/.agents/skills/migrate-to-skills/scripts/migrate_to_skills.py --undo ~/.cursor/migrate-to-skills-backup/<timestamp>/manifest.json
```

This restores every original (byte-identical) and removes the generated SKILL.md files.

## Step 7: Report (template)

```
Migrated <N> item(s):
- <original path> -> <skill path>
Skipped <S>: <path> (<reason>)
Backup + undo: ~/.cursor/migrate-to-skills-backup/<timestamp>/ ; to undo ask me, or run:
  python3 <SCRIPT> --undo <manifest path>
Not committed.
```

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| `0 to migrate` but rules exist | Rules have globs/alwaysApply | Expected; they stay rules |
| Skill not appearing in Cursor | Cursor needs a refresh | Start a new chat / reload window |
| `skip: destination exists` | A skill with that name exists | Rename source manually or leave; never overwrite |
| Description YAML broken | Original description had odd YAML | Script copies it verbatim; fix by hand and tell user |
| Script crawls forever | `--root` set to `/` or huge dir | Use the repo root |
