# GitHub auth + commit identity (shared)

Use this from any skill that calls `gh`, GitHub REST, or `git commit`/`git push` to GitHub.
Never print token values. Never `cat` / editor-Read `~/.bashrc`.

## 1. Load the PAT from bashrc

`GITHUB_TOKEN` in `~/.bashrc` is the **GitHub PAT**. Prefer it over `gh auth login`.

```bash
# Non-interactive shells often skip .bashrc
source ~/.bashrc >/dev/null 2>&1

# gh reads GH_TOKEN (or GITHUB_TOKEN); normalize once
if [ -n "${GITHUB_TOKEN:-}" ] && [ -z "${GH_TOKEN:-}" ]; then
  export GH_TOKEN="$GITHUB_TOKEN"
fi

# set/missing only — never echo the value
[ -n "${GITHUB_TOKEN:-}${GH_TOKEN:-}" ] && echo "GITHUB_TOKEN=set" || echo "GITHUB_TOKEN=missing"
```

If still missing:

```bash
source ~/agents/era-airavata-coding-agent/scripts/require-env.sh GITHUB_TOKEN
export GH_TOKEN="${GH_TOKEN:-$GITHUB_TOKEN}"
```

Still missing → ask the human to set `GITHUB_TOKEN` in `~/.bashrc`. Do **not** tell them to run `gh auth login` first.

Check (masks secrets):

```bash
gh auth status
```

Transport order: **`gh` with `$GITHUB_TOKEN`/`$GH_TOKEN`** → GitHub MCP if already usable → `curl -H "Authorization: Bearer $GITHUB_TOKEN" …` → ask human.

## 2. Commit author email (required)

Canaveral / Jenkins Gatekeeper resolves the commit author email to a GitHub user. Use:

| Field | Value |
|-------|--------|
| Email | `rohit.karan@nutanix.com` |
| Name | `karan-rohit` (or the existing local `user.name` if already set) |

**Do not** use `*.ubvm.nutanix.com` or other machine-local emails — Jenkins reports `This commit cannot be built`.

**Do not** run `git config --global` (or rewrite global git identity). Set identity **per commit** via env:

```bash
export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-karan-rohit}"
export GIT_AUTHOR_EMAIL="rohit.karan@nutanix.com"
export GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-karan-rohit}"
export GIT_COMMITTER_EMAIL="rohit.karan@nutanix.com"

git commit -m "$(cat <<'EOF'
…message…

EOF
)"
```

Verify before push:

```bash
git log -1 --format='%ae %ce %s'
# expect: rohit.karan@nutanix.com rohit.karan@nutanix.com …
```
