---
name: new-repo
description: >-
  Create a Cursor-hosted repo (origin.cursor.com) for the current project and
  push it, using the `origin` CLI. Use when a project has no git remote and the
  user asks to create a repo on Cursor, push to Cursor, or set up a
  Cursor-hosted remote. Cursor-only by default. If the user wants GitHub
  instead, use the GitHub fallback section (`gh repo create`).
---

# new-repo — create a repo and push it

**This skill creates Cursor-hosted repos.** That is its only default.

| User said | Do |
|-----------|----|
| "on Cursor", "Cursor repo", "origin", or just "create a repo / push this" with no host named | Cursor flow (Steps 1–4). |
| "on GitHub", "gh repo create", "github.com" | GitHub fallback section at the end. |
| "Gerrit" | **Do not create a repo.** Say Gerrit repos are made by the Gerrit admin. For review pushes use `git push <remote> HEAD:refs/for/<branch>`. STOP. |
| Another host (GitLab etc.) | Say this skill does not cover it. STOP. |

If the host is unclear, ask: "Cursor-hosted repo or GitHub?" and wait.

Only use the GitHub fallback when the user **explicitly says they want GitHub**, or when the user says `origin` is unavailable and then picks GitHub. Never switch to GitHub silently.

## Hard rules

1. Never create a repo if the project already has a remote.
2. Never delete repos. Never change an existing remote.
3. Never stage and push blindly (see Step 2).
4. Never promise public visibility. Cursor-hosted repos are not public.
5. Never merge anything.

## Step 1 — Inspect (always first)

```bash
git rev-parse --is-inside-work-tree 2>/dev/null
git remote -v
```

| Result | Action |
|--------|--------|
| A remote exists | Say which remote. Offer to commit/push instead. **STOP.** If the remote is Gerrit, remind: review pushes go to `refs/for/<branch>`, never straight to `refs/heads/<branch>`. |
| Not a git repo | Continue. Step 2 runs `git init`. |
| Git repo, no remote | Continue. |

Repo name: the project folder name, lowercase, dashes. Strip every character except letters, digits, and dashes. Ask only if the name is truly ambiguous.

## Step 2 — Prepare

List what would be committed:

```bash
git status --porcelain
git ls-files -o --exclude-standard
```

Check `.gitignore` covers dependency folders (`node_modules/`, `.venv/`, `dist/`, ...) and secrets (`.env*`, `*.pem`, `*.key`, credential files). If anything looks like a secret would be staged, **ask before including it**.

```bash
git init -b main                                  # only if not already a repo
git add -A && git commit -m "Initial commit"      # only if nothing is committed yet
```

(`git add -A` is fine here only after the review above, for a brand-new first commit.)

## Step 3 — Create and push (Cursor)

1. Check the CLI:

```bash
command -v origin || { test -x ~/.local/bin/origin && echo ~/.local/bin/origin; }
origin auth status
```

2. If `origin` is missing, not signed in, or outdated → follow the `origin` skill (`~/.agents/skills/origin/SKILL.md`). Then return here.

3. Create and push:

```bash
origin repo create <name>
git remote add origin <clone URL printed by create>
git push -u origin main
```

- No org prefix is needed. The CLI picks the account namespace.
- Name taken → retry **once** with a close variant (add a word, not random digits). Fails again → ask the user.
- Namespace or access error → use the `origin` skill's troubleshooting table. Tell the user in plain words that a team admin may need to enable it.

## Step 4 — Report

```text
Repo: https://cursor.com/codebase/<org>/<name>
Remote: origin -> <clone URL>
Pushed: main
Visibility: not public (access is managed on the repo page)
```

`<org>/<name>` is printed by `origin repo create`.

## If `origin` cannot be used

If the `origin` skill ends in STOP (unsupported platform, no namespace, no network):

1. Tell the user why, in one sentence.
2. Ask: "Do you want a GitHub repo instead?" Do **not** assume yes.
3. Only on a clear yes → GitHub fallback below.

## GitHub fallback (only when the user wants GitHub)

Prerequisites:

```bash
gh auth status
```

Not signed in → tell the user to run `gh auth login`. Wait. Do not ask for tokens.

Ask for visibility if not stated: **private (default)** or public. Never choose public on your own.

```bash
gh repo create <name> --private --source=. --remote=origin --push
# public only if the user explicitly asked: replace --private with --public
# for an org:   gh repo create <org>/<name> --private --source=. --remote=origin --push
```

If a remote named `origin` already exists you should have stopped in Step 1. If the user wants a different remote name, use `--remote=<name>`.

Report: `gh repo view --web --json url -q .url` (or the URL `gh` printed).

Note: for GitHub the workflow is PRs. Push work to a branch and open a PR. Do not merge it for the user.

## Reply format

```text
Host: Cursor | GitHub
Repo: <url>
Branch pushed: main
Notes: <secrets skipped, namespace issue, etc.>
```
