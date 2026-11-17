---
name: publish-pr-review
description: >-
  Publishes checked PR review comments from a pr-review markdown artifact onto a
  GitHub pull request using the gh CLI / GitHub REST API only. Handles multiline
  bodies safely, idempotency markers, partial-failure freeze policy. Use when the
  user runs /publish-pr-review or asks to publish PR review comments. GitHub only
  (not Gerrit). Works in any harness.
disable-model-invocation: true
---

# Publish PR Review

Companion to **pr-review**. Posts selected comments from the latest **unlocked** iteration of `*-PR-Review.md` to **GitHub** using `gh` + the scripts in `scripts/`.

**Scope: GitHub pull requests only. Do not use this skill for Gerrit `refs/for` reviews.**  
**No GitHub MCP.**

Follow **Steps 0 → 6 in order**.

---

## Step 0 — Inputs

```text
REVIEW_MD=
OWNER=
REPO=
PULL_NUMBER=
SKILL_DIR=   # directory containing this SKILL.md (…/publish-pr-review)
```

Find `REVIEW_MD` if missing: user tag → `pr-reviews/` heuristics from pr-review → ask once.  
Read `<!-- PR_META -->` for OWNER/REPO/PULL_NUMBER.

Set:

```bash
SKILL_DIR="$(cd "$(dirname "$0")" 2>/dev/null; pwd)"
# If running as an agent without $0, use the absolute path of this skill folder:
# SKILL_DIR="$HOME/.cursor/skills/publish-pr-review"
SCRIPT_DIR="${SKILL_DIR}/scripts"
```

---

## Step 1 — Parse selection

1. Highest `## Iteration N` with `locked:false` (or no locked flag). If highest is `locked:true` → stop; tell user to run pr-review for N+1.  
2. Candidates: checkbox `- [x] Publish` AND `published: false`.  
3. Read metadata: `id`, `bucket`, `file`, `startLine`, `endLine`, `side`, `anchor`.  
4. Read BODY from the `~~~markdown` fence under **GitHub comment:**.  
5. Empty selection → stop and tell user to tick `- [x] Publish`.

### Idempotency pre-check

Before posting, search existing PR comments for each id:

```bash
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments?per_page=100" \
  --jq '.[].body' | grep -F "<!-- pr-review:id=${ID} -->" && echo "ALREADY_POSTED $ID"
gh api "repos/${OWNER}/${REPO}/issues/${PULL_NUMBER}/comments?per_page=100" \
  --jq '.[].body' | grep -F "<!-- pr-review:id=${ID} -->" && echo "ALREADY_POSTED $ID"
```

If `ALREADY_POSTED`:

- Do **not** post again.  
- Mark that comment `published: true` / `- [x] Published` in markdown.  
- Remove it from the post batch.

---

## Step 2 — Resolve anchors

| anchor | Action |
|--------|--------|
| line | Line comment on file |
| file | File-level if possible; else ask |
| general | Issue comment |
| ask | Ask user before posting |

Line not in diff → ask: general or skip? Never silent-drop.

---

## Step 3 — Build bodies with markers (multiline-safe)

For each comment to post, write BODY to a file and wrap with idempotency marker:

```bash
ID="iter2-blocking-example"
# Paste exact GitHub markdown into /tmp/body-$ID.md (keep fences/backticks intact)
"${SCRIPT_DIR}/wrap-body.sh" "$ID" < "/tmp/body-${ID}.md" > "/tmp/body-${ID}.wrapped.md"
```

Build per-comment JSON with `jq` (never hand-escape quotes):

```bash
# Line comment example
BODY=$(cat "/tmp/body-${ID}.wrapped.md")
jq -n \
  --arg path "path/to/file.go" \
  --arg side "RIGHT" \
  --argjson line 42 \
  --arg body "$BODY" \
  '{path:$path, side:$side, line:$line, body:$body}' \
  > "/tmp/c-${ID}.json"

# Multi-line example (start_line + line)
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

## Step 4 — Publish with `gh`

### 4.1 Event

- Any **Blocking** in this batch → ask user; default suggest `REQUEST_CHANGES`.  
- Else `COMMENT`.  
- Never `APPROVE` unless user explicitly asks.

### 4.2 Line/file comments → one review

```bash
HEAD_SHA=$(gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq .head.sha)

"${SCRIPT_DIR}/build-review-json.sh" \
  --commit-id "$HEAD_SHA" \
  --event "COMMENT" \
  --review-body "PR review Iteration N — publish from ${REVIEW_MD}" \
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

If **zero** line/file comments, skip 4.2.

If create-review **fails**:

1. Print error.  
2. Those line comments are **failed** (not published).  
3. Ask user once: retry as general / fix lines / defer.  
4. Retry at most once after the answer.

### 4.3 General comments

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

## Step 5 — Partial post + freeze policy (read carefully)

After the publish attempt, classify every candidate from Step 1 into exactly one:

| Class | Meaning |
|-------|---------|
| **posted** | API succeeded (or idempotency pre-check already on GitHub) |
| **failed** | API failed even after retry decision |
| **deferred** | User chose skip / defer / wait for line fix |

### Markdown updates for Iteration N

1. Set `<!-- iteration:N locked:true -->` **only if** at least one comment is **posted**.  
   - If **nothing** posted (all failed/deferred) → leave `locked:false` so the user can fix and retry.  
2. For **posted**: `published: true`, checkbox `- [x] Published`.  
3. For **failed**: `published: false`, checkbox `- [ ] Publish failed — fix and unlock via new iteration or ask agent to unlock`.  
4. For **deferred**: `published: false`, checkbox `- [ ] Deferred`.  
5. If iteration was locked and there remain failed/deferred items: tell the user they will be picked up in **Iteration N+1** by pr-review (copy into delta as Still open). Do **not** unlock N after a successful partial publish.  
6. Exception: if the user explicitly says “unlock iteration N to retry failed only”, you may set `locked:false` **only for retrying failed ids**, without re-posting `published:true` ones (idempotency markers protect duplicates).

---

## Step 6 — Verify and report

```bash
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments?per_page=50" \
  --jq '.[] | select(.body|contains("pr-review:id=")) | {path,line,body:.body[0:100]}'
```

Tell the user:

- Review URL  
- Posted ids / failed ids / deferred ids  
- Whether Iteration N is locked  
- Absolute `REVIEW_MD` path  

---

## Hard rules for weak models

0. Preserve the human comment voice from the markdown fence exactly.

1. Always build JSON with `jq` + `scripts/build-review-json.sh`. Never assemble review JSON by string concatenation.  
2. Always append `<!-- pr-review:id=… -->` via `wrap-body.sh`.  
3. Never re-post when the marker already exists on the PR.  
4. Never change BODY meaning.  
5. GitHub only — refuse Gerrit publish requests with one sentence pointing to Gerrit review flow.  
6. Ask when confused about general vs line.
