---
name: share
description: >-
  Save, back up, or share the current project online. Default is a Cursor-hosted
  repo (a saved, versioned copy that is not public) via the `origin` CLI. If the
  user is on VS Code or wants GitHub, offer a private GitHub backup via `gh`.
  Use when the user asks to save, back up, publish, or share their project, or
  asks how not to lose it. Plain language, no git jargon.
---

# share — save this project somewhere safe

The user may not know git. Use plain words: "save", "back up", "online copy that is not public". Do not say "push to remote".

## Why Cursor-only by default

Cursor-hosted repos live in the user's Cursor account and need the `origin` CLI. That works from any terminal, including VS Code's. But some users prefer GitHub. So:

| User situation | Do |
|----------------|----|
| Wants it on Cursor, or did not say | Cursor flow (Steps 1–4). |
| Says GitHub, or is in VS Code and wants a normal GitHub backup | GitHub backup section. |
| `origin` cannot be set up (unsupported platform, no namespace) | Explain in one sentence, ask "Back it up on GitHub instead?" Wait for a yes. |
| Project already has a remote | Step 1 (already backed up). |
| Gerrit remote | Do not create anything. Review pushes go to `refs/for/<branch>`. Explain simply: "your team's review system holds this." |

Never switch hosts without the user's yes.

## Hard rules

1. Never create a repo if the project already has a remote.
2. Never delete repos. Never change existing remotes.
3. Never promise public visibility or that a link will work for others.
4. Never include secrets: check first (Step 3).
5. No git jargon in messages to the user.
6. Never merge anything for the user.

## Step 1 — Look before you speak

```bash
git rev-parse --is-inside-work-tree 2>/dev/null
git remote -v
```

- **Remote exists** → say: "This project is already backed up at <remote>." Offer to save the newest changes (commit + push). **STOP** otherwise. Do not create a second copy.
- No git → fine, set it up in Step 3.

## Step 2 — One-line explanation

Say this, then continue:

> "I'll put this project in a repo, which is a saved, versioned copy you can restore or share later. It won't be public."

Repo name: project folder name, lowercase, dashes, only letters/digits/dashes.

## Step 3 — Prepare and save

List what would be saved:

```bash
git status --porcelain
git ls-files -o --exclude-standard
```

Make sure `.gitignore` covers dependency folders and secrets (`.env*`, `*.pem`, `*.key`, credential files). If something looks like a secret, **ask before including it**.

```bash
git init -b main                                  # only if not already a repo
git add -A && git commit -m "Initial commit"      # only if nothing is committed yet
```

Then, for Cursor:

1. Check the CLI: `command -v origin || test -x ~/.local/bin/origin`.
2. Missing, not signed in, or outdated → say "Setting up Cursor's repo tool first. You'll see each step. Sign-in opens your browser." Then follow the `origin` skill (`~/.agents/skills/origin/SKILL.md`).
3. Create and save:

```bash
origin repo create <name>
git remote add origin <clone URL printed by create>
git push -u origin main
```

If create fails with a namespace or access error, nothing is lost. Say: "Your team's admin has to switch this on." Then offer GitHub backup (ask first).

## Step 4 — Close the loop

Tell the user:

- Where it is saved: `https://cursor.com/codebase/<org>/<name>` (from the create output).
- It is **not public**. On a team, teammates in the team space can also see it. Access is managed from the repo page.
- They can ask you to "save again" any time after changes.

If the goal was to show someone else: the link alone may not work for them. Point them to the repo page to manage access. Do not promise anything more.

## GitHub backup (VS Code or GitHub user)

Only when the user asked for GitHub (or said yes to the offer).

```bash
gh auth status
```

Not signed in → tell the user to run `gh auth login` and wait. Never ask for tokens.

Default is **private**. Public only if the user explicitly says so.

```bash
gh repo create <name> --private --source=. --remote=origin --push
```

Tell the user in plain words: "Saved as a private repo on GitHub: <url>. Only you (and people you invite) can see it." Get the URL from the `gh` output.

If the user later wants to share code changes for review on GitHub, that is a pull request. Create one only if asked. Do not merge it for them.

## Reply format

```text
Saved to: Cursor | GitHub
Where: <url>
Public: no
You can ask me to "save again" after you make changes.
```
