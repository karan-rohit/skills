# new-repo

Creates a **Cursor-hosted repo** (`origin.cursor.com`) for the current project and pushes it, using the `origin` CLI.

## Cursor-only by default

| You say | The skill does |
|---------|----------------|
| "create a repo on Cursor" / no host named | Cursor flow |
| "GitHub instead" | GitHub fallback (`gh repo create`) |
| "Gerrit" | Refuses to create a repo; reminds you to push reviews to `refs/for/<branch>` |

GitHub is used **only** when you ask for it (for example when `origin` is unavailable and you say yes to GitHub). It is never chosen silently.

## Steps in short

1. `git remote -v`. If a remote exists, stop and offer to commit/push instead.
2. Show what would be committed. Check `.gitignore` and secrets. `git init -b main` and make an initial commit if needed.
3. Ensure `origin` works (see the `origin` skill), then:
   - `origin repo create <name>`
   - `git remote add origin <url>`
   - `git push -u origin main`
4. Report `https://cursor.com/codebase/<org>/<name>`.

## Safety

- Never creates a second repo when a remote exists.
- Never deletes repos or changes remotes.
- Repos are not public. It will not promise link sharing.
- GitHub fallback defaults to **private**.

## Related

- `origin` — install/sign in/repair the CLI.
- `share` — same flow in plain language, for backups.

## Source

Adapted from `~/.cursor/skills-cursor/new-repo/SKILL.md`.
