# GitHub auth + connection ladder (publish-pr-review)

Cheap models: follow this file **top to bottom**. Do not invent credentials. **Never print** token or password values.

## What each secret is for

| Name / source | Use for publish? | Notes |
|---------------|------------------|-------|
| `GITHUB_TOKEN` in `~/.bashrc` (also `GH_TOKEN`) | **Yes — preferred** | GitHub PAT. Load via `source ~/.bashrc`; set `GH_TOKEN="$GITHUB_TOKEN"`. See [`../github-auth.md`](../github-auth.md). |
| `GIT_PASSWORD` | **Maybe** | Often a PAT used for HTTPS git. Use only if it looks like a PAT (`ghp_…` / `github_pat_…`). |
| `GIT_USERNAME` / git user | No (alone) | Pair with PAT for HTTPS git; not enough for API alone. |
| SSH keys (`~/.ssh/id_*`, `ssh-agent`) | **No for REST** | Good for `git fetch`/`clone` over `git@github.com`. **Cannot** create PR reviews via API. |
| `gh auth login` / `~/.config/gh/hosts.yml` | Fallback only | Prefer bashrc `GITHUB_TOKEN` first; ask human to refresh that PAT before interactive login. |
| GitHub MCP (`user-github`, etc.) | **Yes (fallback)** | Use when shell/`gh` cannot reach `api.github.com`. |

## Step A — Probe (required before first `gh api`)

Run from this skill directory:

```bash
SCRIPT_DIR="<path-to>/publish-pr-review/scripts"
bash "${SCRIPT_DIR}/probe-github-auth.sh"
```

Read the last lines of output. They look like:

```text
PROBE_RESULT=AUTH_OK
AUTH_METHOD=env_GH_TOKEN
PROXY_ISSUE=no
USE_MCP=no
```

or:

```text
PROBE_RESULT=AUTH_FAIL
AUTH_METHOD=none
PROXY_ISSUE=yes
USE_MCP=yes
```

### How to act on the probe

| PROBE_RESULT | USE_MCP | What to do |
|--------------|---------|------------|
| `AUTH_OK` | `no` | Publish with `gh api` (main skill steps). |
| `AUTH_OK` | `no` but later `gh` fails with proxy/DNS | Re-run probe; if `USE_MCP=yes`, switch to MCP fallback. |
| `AUTH_FAIL` | `yes` | Use **MCP fallback** below. Do not stop the publish. |
| `AUTH_FAIL` | `yes` and MCP also fails | Stop. Ask user to refresh `GITHUB_TOKEN` in `~/.bashrc`. |

## Step B — Load secrets without printing them

If probe says tokens are missing, load from bashrc **without echoing values** (see also [`../github-auth.md`](../github-auth.md)):

```bash
source ~/.bashrc >/dev/null 2>&1

# Prefer already-exported env. Only then eval named export lines (never cat the whole rc into chat).
if [ -z "${GITHUB_TOKEN:-}${GH_TOKEN:-}" ]; then
  for f in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.zshrc" "$HOME/.profile"; do
    [ -f "$f" ] || continue
    eval "$(grep -E '^export (GITHUB_TOKEN|GH_TOKEN|GIT_PASSWORD)=' "$f" | tail -n 20)" || true
  done
fi

# gh CLI reads GH_TOKEN; bashrc defines GITHUB_TOKEN as the PAT
if [ -n "${GITHUB_TOKEN:-}" ] && [ -z "${GH_TOKEN:-}" ]; then
  export GH_TOKEN="$GITHUB_TOKEN"
fi

# GIT_PASSWORD may be a PAT — use only if it looks like one
if [ -z "${GH_TOKEN:-}" ] && [ -n "${GIT_PASSWORD:-}" ]; then
  case "$GIT_PASSWORD" in
    ghp_*|github_pat_*) export GH_TOKEN="$GIT_PASSWORD" ;;
  esac
fi
```

Then re-run `probe-github-auth.sh`.

**Never** `echo`, `printf`, or log the raw token/password. Reporting `TOKEN_LEN` or `prefix=ghp_` is OK.

## Step C — Proxy / DNS failure patterns

Treat these as **connection** problems, not “user refused publish”:

| Symptom | Meaning | Next |
|---------|---------|------|
| `Received HTTP code 403 from proxy after CONNECT` | Corporate proxy blocked `api.github.com` | Set `USE_MCP=yes` → MCP fallback |
| `Could not resolve host: api.github.com` | DNS / sandbox / no network | Retry outside broken sandbox (write a `.sh` and `bash` it), or MCP fallback |
| `Forbidden` / `Bad credentials` / HTTP 401 from GitHub | Bad or expired token | Load another secret source; else ask user to refresh PAT |
| `gh` works for some hosts but not GitHub | Auth host mismatch | `unset GH_HOST` or check `gh auth status` |
| Sandbox: `Failed to resolve Linux sandbox backend` | Agent shell cannot start sandbox | Put commands in a script file and `bash /path/script.sh` (often allowlisted) |

Do **not** unset all proxies blindly as the first step if the site needs the proxy for DNS. Prefer: (1) try with current env + token, (2) MCP fallback, (3) ask user.

## Step D — MCP fallback (publish without working `gh`)

When `USE_MCP=yes` or `gh api` cannot reach GitHub after the ladder:

1. Discover tools in the GitHub MCP namespace (often `user-github`).
2. Idempotency: read existing review + issue comments; skip ids that already contain `<!-- pr-review:id=ID -->`.
3. Line/file comments:
   - `pull_request_review_write` method `create` **without** `event` (pending review), pass `commitID` = PR head SHA.
   - `add_comment_to_pending_review` once per line/file comment (`subjectType=LINE` or `FILE`).
   - `pull_request_review_write` method `submit_pending` with `event` = `COMMENT` or `REQUEST_CHANGES`.
4. General comments: `add_issue_comment` with `issue_number` = pull number.
5. Review summary body for submit: `PR review Iteration N` only — **no** local paths, markdown filenames, or canvas paths.
6. If a line anchor file is **not** in the PR diff, ask once: post as general or skip. Never silent-drop.

If MCP auth fails (`needsAuth`), run the namespace `mcp_auth` flow once, then retry.

## Step E — What not to confuse

- SSH agent unlocked ≠ API auth for reviews.
- Success cloning via SSH does not mean `gh api` works.
- GitHub MCP success does not require printing `GITHUB_TOKEN`.
- Fixing auth mid-publish: finish remaining comments with the working method; mark posted/failed correctly.

## Quick decision tree

```text
probe-github-auth.sh
  ├─ AUTH_OK → gh api publish
  │     └─ mid-flight proxy/DNS fail → MCP fallback for remainder
  └─ AUTH_FAIL
        ├─ load rc tokens / GIT_PASSWORD-as-PAT → re-probe
        ├─ still fail → MCP fallback
        └─ MCP fail → ask user to refresh GITHUB_TOKEN in ~/.bashrc
```
