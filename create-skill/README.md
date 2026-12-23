# create-skill

## What it does
Guides an AI through authoring a new Agent Skill (`<name>/SKILL.md` with YAML frontmatter), choosing the right directory, writing a good description, using a cheap-model-friendly skeleton (steps, hard rules, tables, checklists), and validating the result with a Python snippet.

## When to invoke
- You want to turn a repeated workflow into a reusable skill.
- You want to know the SKILL.md structure / where skills live in Cursor vs VS Code.

## Auto-invocation cases
Auto-invoked (no `disable-model-invocation`). Triggers from the description: "create a skill", "author a new skill", "SKILL.md structure", "make this a skill", "turn this workflow into a skill".

## How to invoke
- `/create-skill a skill that drafts release notes from git log`
- `Make this workflow a skill and save it in ~/skills`

## Inputs / outputs
- Input: purpose, location (default `~/skills/`, symlinked to Cursor / Copilot / OpenCode / Claude paths via `~/agents/install.sh`), manual vs auto invocation, optional verbatim text.
- Output: `<root>/<name>/SKILL.md` (+ optional README.md/reference files), validator result, short report.

## Peer-facing text skills

If the new skill drafts text that peers will read (JIRA, GitHub, design docs), its `SKILL.md` **must** require `writing-skill`.

## Limitations
- Harness skill paths (`.github/skills`, `~/.copilot/skills`, `~/.config/opencode/skills`, etc.) may change; verify in current docs if a skill does not appear. Run `~/agents/install.sh --check` if a symlink looks missing.
- Never writes to `~/.cursor/skills-cursor/`.
- Does not commit or publish the skill.
