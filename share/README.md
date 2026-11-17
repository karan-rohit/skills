# share

Saves or backs up the current project online. It uses plain language and assumes you may not know git.

## Default: Cursor

Creates a Cursor-hosted repo (a saved, versioned copy that is **not public**) with the `origin` CLI. It needs a Cursor account. It works from any terminal, including VS Code.

## GitHub alternative

If you say "GitHub", or you use VS Code and want a normal GitHub backup, it runs `gh repo create <name> --private --source=. --remote=origin --push`. It defaults to **private**. It will not switch to GitHub unless you say yes.

| Situation | Result |
|-----------|--------|
| No host named | Cursor |
| "GitHub" | Private GitHub repo |
| `origin` cannot be set up | Asks if you want GitHub instead |
| Project already has a remote | Says it is already backed up; offers to save new changes |
| Gerrit remote | Creates nothing; reviews go to `refs/for/<branch>` |

## Safety

- Shows what will be saved and checks for secrets (`.env*`, keys) first.
- Never deletes repos or changes remotes.
- Never promises public links.
- Never merges for you.

## Related

- `origin` — install/sign in/repair the CLI.
- `new-repo` — same flow, with git vocabulary.

## Source

Adapted from `~/.cursor/skills-cursor/share/SKILL.md`.
