# origin

Installs, signs in, updates, or repairs the **`origin` CLI** for repos hosted on **Cursor** (`origin.cursor.com`).

## Use it when

- `origin` is missing, outdated, or not signed in.
- `git push` / `git pull` fails with `Authentication failed for 'https://origin.cursor.com/...'`.
- You are asked to set up or clone a Cursor-hosted repo.

## Cursor-only

This skill does nothing for GitHub or Gerrit. For GitHub, use `gh`. For Gerrit, push to `refs/for/<branch>`.

## What it does

1. Checks the platform (macOS, Linux, WSL only).
2. Detects whether the CLI exists and whether you are signed in.
3. Installs with `curl -fsSL https://downloads.cursor.com/origin/install.sh | sh`.
4. Signs in with `origin auth login` (browser; prints a URL on headless/SSH).
5. Maps known errors to one fix each.
6. Runs `origin agent prompt` once so later commands match the installed version.

## Safety

- Never deletes repos without an explicit, exact-name confirmation.
- Never rewrites remotes.
- Never asks for tokens in chat.

## Related skills

- `new-repo` — create a Cursor-hosted repo and push.
- `share` — same flow in plain language for backups.

## Source

Adapted from `~/.cursor/skills-cursor/origin/SKILL.md`.
