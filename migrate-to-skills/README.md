# migrate-to-skills

## What it does
Converts Cursor "Applied intelligently" rules (`.cursor/rules/*.mdc` with a description, no globs, not always-on) and slash commands (`.cursor/commands/*.md`) into Agent Skills (`.cursor/skills/<name>/SKILL.md`). Uses a bundled Python script (`scripts/migrate_to_skills.py`) so body text is copied byte-for-byte, shows a dry-run plan first, moves originals to a timestamped backup, and supports undo.

## When to invoke
- You're moving away from Cursor-style rules/commands to skills.
- You want your `/commands` available as skills.

## Auto-invocation cases
Not auto-invoked — call by name.

## How to invoke
- `/migrate-to-skills`
- `/migrate-to-skills user commands only` (model should pass `--scope user`)
- Manual: `python3 ~/.agents/skills/migrate-to-skills/scripts/migrate_to_skills.py --root . --scope both` (dry run), add `--apply` to write, `--undo <manifest.json>` to restore.

## Inputs / outputs
- Input: workspace root, scope (project/user/both).
- Output: new `SKILL.md` files, originals moved to `~/.cursor/migrate-to-skills-backup/<timestamp>/` with `manifest.json`, a summary and undo instructions. Nothing committed.

## Limitations
- Source formats are Cursor-specific; Python 3 required for the script.
- Frontmatter parsing handles simple `key: value` and indented continuation lines (e.g. `>-`), not exotic YAML.
- Rules with `globs` or `alwaysApply: true` are intentionally not migrated.
- Ignores `~/.cursor/worktrees` and `~/.cursor/skills-cursor`.
