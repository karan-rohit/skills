# Local checkout strategy (required before deep code review)

Bug/security passes need either a local tree or an explicit no-clone fallback. Follow this decision tree exactly.

## Decision tree

```text
Do you already have GIT_ROOT pointing at a clone of OWNER/REPO?
  YES → go to "A. Update existing clone"
  NO  → go to "B. Obtain a local checkout"
         If B fails → go to "C. No-clone review"
```

Print which path you used in the review intro: `Checkout: existing | gh-pr-checkout | fresh-clone | no-clone`.

---

## A. Update existing clone

```bash
cd "$GIT_ROOT"
git remote -v   # confirm it matches OWNER/REPO (or a fork that can fetch it)
git fetch origin "pull/${PULL_NUMBER}/head:pr-${PULL_NUMBER}" 2>/dev/null \
  || gh pr checkout "$PULL_NUMBER" --repo "${OWNER}/${REPO}"
# Prefer gh when fetch refspec fails:
gh pr checkout "$PULL_NUMBER" --repo "${OWNER}/${REPO}"
```

If `gh pr checkout` refuses because of local dirty files:

1. Tell the user.  
2. Ask: stash, discard, or use no-clone?  
3. Only stash after the user says yes:

```bash
git stash push -u -m "pr-review before checkout ${PULL_NUMBER}"
gh pr checkout "$PULL_NUMBER" --repo "${OWNER}/${REPO}"
```

---

## B. Obtain a local checkout (no GIT_ROOT yet)

Prefer a scratch dir **outside** the user’s dirty worktrees:

```bash
SCRATCH="${REVIEW_DIR:-/tmp}/src/${OWNER}/${REPO}"
mkdir -p "$(dirname "$SCRATCH")"
if [ ! -d "$SCRATCH/.git" ]; then
  gh repo clone "${OWNER}/${REPO}" "$SCRATCH" -- --depth 50
fi
cd "$SCRATCH"
gh pr checkout "$PULL_NUMBER" --repo "${OWNER}/${REPO}"
GIT_ROOT="$SCRATCH"
```

If clone is too large / blocked by auth / disk:

- Retry once with deeper fetch only for the PR head:

```bash
git init "$SCRATCH" && cd "$SCRATCH"
git remote add origin "https://github.com/${OWNER}/${REPO}.git"
git fetch --depth 1 origin "pull/${PULL_NUMBER}/head:pr-${PULL_NUMBER}"
git checkout pr-${PULL_NUMBER}
GIT_ROOT="$SCRATCH"
```

If that fails → **C. No-clone review**.

---

## C. No-clone review (allowed, but limited)

You may review without a local tree. You **must** still do bug + security passes using:

```bash
gh pr diff "$PULL_NUMBER" --repo "${OWNER}/${REPO}" > /tmp/pr.diff
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/files?per_page=100" > /tmp/pr-files.json
```

For each changed file that you need surrounding context for:

```bash
# HEAD file contents at the PR head SHA
HEAD_SHA=$(gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq .head.sha)
# Encode path: use raw URL or contents API
gh api "repos/${OWNER}/${REPO}/contents/<path>?ref=${HEAD_SHA}" --jq .content | base64 -d > "/tmp/pr-file-$(basename <path>)"
```

Limits to state in the intro when using no-clone:

- `Checkout: no-clone`  
- Note that cross-file call-graph confidence is lower. Prefer **Question** over speculative **Blocking** when context is incomplete.

---

## Hard rules

1. Never destroy user local changes without explicit permission.  
2. Never require Cursor-specific roots.  
3. Always set `GIT_ROOT` when a checkout exists; leave empty only for no-clone.  
4. Bugbot/security subagents need a real `GIT_ROOT` — if no-clone, do **in-place** passes on `/tmp/pr.diff` + fetched file contents.
