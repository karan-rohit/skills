---
name: origin
description: >-
  Install, sign in, update, or repair the `origin` CLI for repos hosted on
  Cursor (origin.cursor.com). Use when `origin` is missing or outdated, git
  push/pull fails to authenticate against origin.cursor.com, or the user asks to
  set up, clone, or configure Cursor-hosted repos. Cursor-hosted repos only; not
  for GitHub or Gerrit. Stepwise troubleshooting.
---

# origin — set up and repair the `origin` CLI

Cursor hosts git repos at `origin.cursor.com`. The `origin` CLI manages them. This skill only gets the CLI working. It does **not** decide whether to use Cursor-hosted repos.

**Cursor-only.** This is unrelated to GitHub (`gh`) and Gerrit (`refs/for/...`). If the user's repo is on GitHub or Gerrit, do not use this skill.

## Hard rules

1. Never run `origin repo delete` unless the user asked to delete that exact repo and confirmed its exact name.
2. Never replace or rewrite an existing git remote.
3. Never ask the user to paste a token in chat. Never print credentials.
4. Never reinstall a working installation.
5. Do not improvise a Windows install.

## Step 0 — Platform check

```bash
uname -s
```

| Output | Action |
|--------|--------|
| `Linux` or `Darwin` | Continue. |
| Linux inside WSL | Continue. |
| Native Windows (no `uname`, or `MINGW*`/`CYGWIN*`) | Say: "Origin repo operations are not supported on native Windows yet. Use WSL." **STOP.** |

## Step 1 — Detect the state

```bash
command -v origin || { test -x ~/.local/bin/origin && echo ~/.local/bin/origin; }
```

Then, using whichever path printed (call it `$ORIGIN`):

```bash
"$ORIGIN" auth status
```

| What you see | Next |
|--------------|------|
| Nothing printed from the first command | Step 2 (install), then Step 3 (login). |
| Path printed, `auth status` shows no session / errors | Step 3 (login). |
| Path printed, `auth status` shows a signed-in session | Done. Tell the user it already works. **STOP.** |

If `origin` is not on PATH but `~/.local/bin/origin` exists, use `~/.local/bin/origin` by absolute path. Optionally tell the user to add `export PATH="$HOME/.local/bin:$PATH"` to their shell profile. Do not edit the profile without asking.

## Step 2 — Install

```bash
curl -fsSL https://downloads.cursor.com/origin/install.sh | sh
```

The installer checks a checksum and links `~/.local/bin/origin`. Then verify:

```bash
~/.local/bin/origin --version
```

- Prints a version → Step 3.
- `curl` missing → tell the user to install `curl`. **STOP.**
- Network/proxy error → show the short error. Ask the user to fix network access. **STOP.** Do not try other download sources.

## Step 3 — Sign in

```bash
~/.local/bin/origin auth login
```

(Use `origin` if it is on PATH.)

- It opens the user's browser (their normal Cursor login). It also sets up the git credential helper for `origin.cursor.com`.
- Headless or SSH: it prints a URL. Show that URL to the user. Wait.
- **Wait for the command to finish.** Do not work around a pending login.

Verify:

```bash
~/.local/bin/origin auth status
```

Must show a signed-in session. If not, go to the table below.

## Step 4 — Troubleshooting (stepwise)

Find the symptom. Apply only that fix. Then retry the original command once.

| Symptom | Fix |
|---------|-----|
| `origin: command not found` | Run Step 1. If `~/.local/bin/origin` exists, use the absolute path. Otherwise Step 2. |
| `Authentication failed for 'https://origin.cursor.com/...'` on `git push` or `git pull` | `origin auth status` → `origin auth login` → retry the git command. |
| `origin auth login` never finishes | The browser step is not done. Ask the user to finish it, or re-run the command. Do not bypass. |
| Error about a **missing namespace** (`repo create` / `repo list`) | Relay the error in plain words. A team admin must set up the namespace at https://cursor.com/codebase. Do not retry this session. |
| **Not authorized** for a namespace | The team has Origin, but this account lacks access. A team admin can grant it. |
| CLI says it is outdated | `origin update`. If that fails, re-run the Step 2 installer. |
| Installer fails or file is corrupt | Re-run the Step 2 installer once. If it fails again, show the error. **STOP.** |
| Works in a terminal but not in the editor's git UI | The credential helper is set in git config. Run `git config --global --get-regexp credential` and show it. Do not change git config without asking. |

## Step 5 — Once it works

Run this before your **first other** `origin` command in a session:

```bash
origin agent prompt
```

It prints the commands for the installed version. Trust it over memory and over `gh` habits. `origin <command> --help` lists flags.

## Reply format

```text
origin: <installed vX | missing | repaired>
Auth: <signed in | needs login>
Next: <what you did or what the user must do>
```
