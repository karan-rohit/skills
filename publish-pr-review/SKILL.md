---
name: publish-pr-review
description: >-
  Publishes checked PR review comments from a pr-review markdown artifact onto a
  GitHub pull request. Uses gh / GitHub REST when reachable; falls back to GitHub
  MCP on auth, proxy, or DNS failure. Handles multiline bodies, idempotency
  markers, and partial-failure freeze. Use when the user runs /publish-pr-review
  or asks to publish PR review comments. GitHub only (not Gerrit).
disable-model-invocation: true
---

# Publish PR Review

Companion to **pr-review**. Posts selected comments from the latest **unlocked** iteration of `pr-review.md` (under `$PR_REVIEWS_FOLDER_PATH/<JIRA>/`) to **GitHub**.

**Scope: GitHub pull requests only. Do not use this skill for Gerrit `refs/for` reviews.**

Follow **Steps 0 → 6 in order**. Do not skip auth (Step 0b).

---

## Step 0 — Inputs

```text
REVIEW_MD=
OWNER=
REPO=
PULL_NUMBER=
SKILL_DIR=   # directory containing this SKILL.md (…/publish-pr-review)
```

Find `REVIEW_MD` if missing: user tag → `$PR_REVIEWS_FOLDER_PATH/<JIRA>/pr-review.md` (source `~/.bashrc`) → legacy `*-PR-Review.md` under older `pr-reviews/` layouts → ask once.  
Read `<!-- PR_META -->` for OWNER/REPO/PULL_NUMBER.

```bash
# Agent without $0: set SKILL_DIR to this skill folder (cursor or agents copy).
SKILL_DIR="${HOME}/.cursor/skills/publish-pr-review"
# or: SKILL_DIR="${HOME}/.agents/skills/publish-pr-review"
SCRIPT_DIR="${SKILL_DIR}/scripts"
```

---

## Step 0b — Auth + connection (required)

Read and follow [auth.md](auth.md). Run:

```bash
bash "${SCRIPT_DIR}/probe-github-auth.sh"
# Expect last lines: PROBE_RESULT=… AUTH_METHOD=… PROXY_ISSUE=… USE_MCP=…
```

| Result | Publish transport |
|--------|-------------------|
| `PROBE_RESULT=AUTH_OK` and `USE_MCP=no` | Prefer `gh api` (Steps 3–4) |
| `USE_MCP=yes` (auth fail, proxy 403, DNS fail) | **MCP fallback** ([auth.md](auth.md) Step D) — do not abort |
| Both `gh` and MCP fail | Stop; ask user to refresh `GITHUB_TOKEN` in `~/.bashrc` |

Load **`GITHUB_TOKEN` from `~/.bashrc`** (GitHub PAT; also set `GH_TOKEN`) per [auth.md](auth.md) and [`../github-auth.md`](../github-auth.md) **without printing secrets**. Prefer that over `gh auth login`. SSH keys are for git clone/fetch only — they do **not** authorize PR review REST calls.

If the agent shell cannot start (`Failed to resolve Linux sandbox backend`), put commands in a `.sh` file and run `bash /path/to/script.sh`.

---

## Step 1 — Parse selection

1. Highest `## Iteration N` with `locked:false` (or no locked flag). If highest is `locked:true` → stop; tell user to run pr-review for N+1.  
2. Candidates: checkbox `- [x] Publish` AND `published: false`.  
3. Read metadata: `id`, `bucket`, `file`, `startLine`, `endLine`, `side`, `anchor`.  
4. Read BODY from the `~~~markdown` fence under **GitHub comment:**.  
5. Empty selection → stop and tell user to tick `- [x] Publish`.

If HTML metadata / fences were stripped from the file, restore them from the last known pr-review content before publishing. Do not invent new wording.

### Idempotency pre-check

Before posting, search existing PR comments for each id (via `gh` **or** MCP read tools):

```bash
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments?per_page=100" \
  --jq '.[].body' | grep -F "<!-- pr-review:id=${ID} -->" && echo "ALREADY_POSTED $ID"
gh api "repos/${OWNER}/${REPO}/issues/${PULL_NUMBER}/comments?per_page=100" \
  --jq '.[].body' | grep -F "<!-- pr-review:id=${ID} -->" && echo "ALREADY_POSTED $ID"
```

If `ALREADY_POSTED`: mark `published: true` / `- [x] Published`; remove from batch; do **not** post again.

---

## Step 2 — Resolve anchors

| anchor | Action |
|--------|--------|
| line | Line comment on file |
| file | File-level if possible; else ask |
| general | Issue comment |
| ask | Ask user before posting |

Line not in the PR diff → ask once: general or skip? Never silent-drop.

---

## Step 3 — Build bodies with markers (multiline-safe)

```bash
ID="iter2-blocking-example"
# Exact GitHub markdown from the fence (no local paths added)
"${SCRIPT_DIR}/wrap-body.sh" "$ID" < "/tmp/body-${ID}.md" > "/tmp/body-${ID}.wrapped.md"
```

Build JSON with `jq` only (never hand-escape):

```bash
BODY=$(cat "/tmp/body-${ID}.wrapped.md")
jq -n \
  --arg path "path/to/file.go" \
  --arg side "RIGHT" \
  --argjson line 42 \
  --arg body "$BODY" \
  '{path:$path, side:$side, line:$line, body:$body}' \
  > "/tmp/c-${ID}.json"

# Multi-line:
jq -n \
  --arg path "path/to/file.go" \
  --arg side "RIGHT" \
  --argjson start_line 10 \
  --argjson line 18 \
  --arg body "$BODY" \
  '{path:$path, side:$side, start_line:$start_line, start_side:"RIGHT", line:$line, body:$body}' \
  > "/tmp/c-${ID}.json"
```

---

## Step 4 — Publish

### 4.1 Event

- Any **Blocking** in this batch → ask user; default suggest `REQUEST_CHANGES`.  
- Else `COMMENT`.  
- Never `APPROVE` unless user explicitly asks.

### 4.2 Public review text (no local artifact paths)

On GitHub, never mention:

- `REVIEW_MD` or any local `pr-review.md` / `*-PR-Review.md` path  
- canvas / `.canvas.tsx` paths  
- local skill or scratch directories  

Use a short review summary only, for example: `PR review Iteration N`.

### 4.3 Line/file comments → one review (`gh`)

Skip this subsection when using MCP fallback (use [auth.md](auth.md) Step D instead).

```bash
HEAD_SHA=$(gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq .head.sha)

"${SCRIPT_DIR}/build-review-json.sh" \
  --commit-id "$HEAD_SHA" \
  --event "COMMENT" \
  --review-body "PR review Iteration N" \
  --comment /tmp/c-id1.json \
  --comment /tmp/c-id2.json \
  > /tmp/pr-review-create.json

gh api \
  --method POST \
  -H "Accept: application/vnd.github+json" \
  "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/reviews" \
  --input /tmp/pr-review-create.json \
  > /tmp/pr-review-create-result.json

jq -r '.html_url // empty' /tmp/pr-review-create-result.json
```

If **zero** line/file comments, skip 4.3.

If create-review **fails** (including proxy/DNS mid-flight):

1. Print error (no secrets).  
2. If connection/auth class failure → switch remaining work to MCP fallback once.  
3. Else ask user once: retry as general / fix lines / defer.  
4. Retry at most once after the answer.

### 4.4 General comments (`gh`)

```bash
BODY=$(cat "/tmp/body-${ID}.wrapped.md")
jq -n --arg body "$BODY" '{body:$body}' > /tmp/issue-comment.json
gh api \
  --method POST \
  -H "Accept: application/vnd.github+json" \
  "repos/${OWNER}/${REPO}/issues/${PULL_NUMBER}/comments" \
  --input /tmp/issue-comment.json
```

---

## Step 5 — Partial post + freeze policy

Classify every Step 1 candidate:

| Class | Meaning |
|-------|---------|
| **posted** | API/MCP succeeded, or idempotency pre-check already on GitHub |
| **failed** | Still failed after retry / fallback decision |
| **deferred** | User chose skip / defer / wait for line fix |

### Markdown updates for Iteration N

1. Set `<!-- iteration:N locked:true -->` **only if** at least one comment is **posted**.  
   - If nothing posted → leave `locked:false`.  
2. **posted**: `published: true`, `- [x] Published`.  
3. **failed**: `published: false`, `- [ ] Publish failed — fix and unlock via new iteration or ask agent to unlock`.  
4. **deferred**: `published: false`, `- [ ] Deferred`.  
5. After a successful partial publish, do **not** unlock N; leftover items go to Iteration N+1 via pr-review.  
6. Exception: user says “unlock iteration N to retry failed only” → `locked:false` for failed ids only; never re-post `published:true` ids.

---

## Step 6 — Verify and report

```bash
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments?per_page=50" \
  --jq '.[] | select(.body|contains("pr-review:id=")) | {path,line,body:.body[0:100]}'
```

(Or equivalent MCP read if `gh` is unavailable.)

Tell the user (chat only — not on GitHub):

- Review URL  
- Posted ids / failed ids / deferred ids  
- Whether Iteration N is locked  
- Absolute `REVIEW_MD` path  
- Which transport was used: `gh` or `MCP` (and `PROXY_ISSUE` if relevant)

---

## Hard rules for weak models

0. Preserve the human comment voice from the markdown fence exactly. Peer-facing prose **must** already comply with `~/skills/writing-skill/SKILL.md` from **pr-review**; this skill must not rewrite bodies to "improve" style.  
1. Always run Step 0b / `probe-github-auth.sh` before the first publish call.  
2. On connection/auth failure, fall back to GitHub MCP per [auth.md](auth.md) — do not give up after one `gh` failure.  
3. Always build JSON with `jq` + `scripts/build-review-json.sh` when using `gh`.  
4. Always append `<!-- pr-review:id=… -->` via `wrap-body.sh`.  
5. Never re-post when the marker already exists on the PR.  
6. Never change BODY meaning.  
7. Never put local markdown, canvas, or skill paths in GitHub review/comment bodies.  
8. Never print `GITHUB_TOKEN`, `GH_TOKEN`, `GIT_PASSWORD`, or raw SSH key material.  
9. GitHub only — refuse Gerrit publish with one sentence.  
10. Ask when confused about general vs line.
