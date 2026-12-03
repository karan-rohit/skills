---
name: resolve-comments
description: >-
  Triages GitHub PR review comments into a ticket folder under ~/pr-reviews,
  drafts per-comment issue summaries and intended actions, iterates on the
  user's boxed inputs (analyze loops), locks decisions plus intended replies,
  then on reply: applies code changes, verifies they are error-free, tests,
  commits, pushes, and posts replies. Use when the user says resolve-comments,
  /resolve-comments, resolve PR comments, make the changes commit push and
  reply, or pastes a PR link to work through reviewer comments. GitHub PRs
  only. Must apply writing-skill for summaries and replies.
disable-model-invocation: true
---

# Resolve comments

Walk a GitHub PR's review comments with the user until each one has a locked
decision and a reply, then post the replies. Follow **Steps 0 → 8 in order**
for the active mode. Do not skip. Do not invent comments.

**Must** read and apply `~/skills/writing-skill/SKILL.md` before writing any
**Issue summary**, **Summary of intended action**, **Locked Decision**, or
**Intended Reply**.

Templates: copy blocks from [templates.md](templates.md). Do not freestyle
markers.

## When to use

- User pastes a PR URL and wants to resolve / triage review comments
- User says `/resolve-comments`, `resolve-comments`, or `resolve PR comments`
- Follow-ups: `analyze`, `good to go` / `lock`, `reply` (apply → verify → test → commit → push → post), `new iteration`

## When NOT to use

| Situation | Use instead |
|-----------|-------------|
| Reviewing someone else's PR and writing findings | `pr-review` |
| Publishing a `pr-review` artifact | `publish-pr-review` |
| Autopilot merge-ready loop on your own PR | `autopilot` |
| Gerrit change (`refs/for/...`) | Stop; this skill is GitHub-only |

## Hard rules

1. GitHub PRs only. Refuse Gerrit with one sentence.
2. Never print `GITHUB_TOKEN`, `GH_TOKEN`, or other secrets.
3. Never `cat` / editor-Read `~/.bashrc`. Load tokens via `source` only.
4. **Must** apply `~/skills/writing-skill/SKILL.md` on every summary and reply.
5. Artifact root is always `$HOME/pr-reviews/<TICKET>/`. Do not use other review folders.
6. One markdown file per ticket: `<TICKET>-resolve-comments.md`. Append iterations; never delete prior iterations.
7. Only edit the **current** open iteration unless the user names another.
8. On `analyze`, only touch comments whose `INPUT_OPEN` box has non-empty user text. Leave empty boxes alone.
9. After `analyze`, prior user input must be plain text under `INPUT_CLOSED` — never leave answered input inside a text box.
10. Post to GitHub **only** in REPLY mode when the user asks. Post the exact final text inside each `REPLY_BODY` fence.
11. In REPLY mode, for fix-class decisions run this order with no skips: apply code → error-free check → test → commit → push → post replies. Do not post a fix-claiming reply before the change is pushed (unless defend/no-code).
12. Prefer root review comments (`in_reply_to_id == null`). Skip bots listed in Step 1 unless the user asks otherwise.
13. Never mark `published:true` unless the reply API call succeeded.
14. Never force-push. Set commit author via env per `~/skills/github-auth.md` (do not rewrite global git config). Gerrit remotes: stop — this skill is GitHub-only.

## Variables

Fill before acting. Ask once if a required value is missing.

```text
MODE=                 # INIT | ANALYZE | LOCK | REPLY | NEW_ITERATION
PR_URL=
OWNER=
REPO=
PULL_NUMBER=
TICKET=               # JIRA-like KEY from PR title/body, or NOJIRA-<PULL_NUMBER>
HEAD_SHA=
GIT_ROOT=               # local clone of OWNER/REPO on the PR branch (ask if missing)
RESOLVE_ROOT=$HOME/pr-reviews
RESOLVE_DIR=$RESOLVE_ROOT/$TICKET
RESOLVE_MD=$RESOLVE_DIR/${TICKET}-resolve-comments.md
ITERATION=            # integer; current open iteration
```

## Mode detection (run first every turn)

| User message signals | MODE |
|----------------------|------|
| PR URL / `resolve-comments` / `/resolve-comments` and `RESOLVE_MD` does **not** exist | `INIT` |
| PR URL / resolve-comments and `RESOLVE_MD` **exists** | `NEW_ITERATION` (append) |
| `analyze` / `analyse` / `re-analyze` | `ANALYZE` |
| `good to go` / `lock` / `finalize` / `we are good` / `locked decision` | `LOCK` |
| `reply` / `post replies` / `make the discussed changes and then post the reply` / `make the changes. Commit and push to remote. Then reply` / `apply and reply` | `REPLY` |
| `new iteration` (explicit) | `NEW_ITERATION` |

If both a PR URL and `analyze` appear, prefer `ANALYZE` when `RESOLVE_MD` exists and Iteration is open; otherwise ask which mode.

Then jump to the matching step block below (still run Step 0 auth before any `gh` call).

---

## Step 0 — Auth + parse PR URL

```bash
source ~/.bashrc >/dev/null 2>&1
if [ -n "${GITHUB_TOKEN:-}" ] && [ -z "${GH_TOKEN:-}" ]; then
  export GH_TOKEN="$GITHUB_TOKEN"
fi
[ -n "${GITHUB_TOKEN:-}${GH_TOKEN:-}" ] && echo "GITHUB_TOKEN=set" || echo "GITHUB_TOKEN=missing"
```

If missing → ask user to set `GITHUB_TOKEN` in `~/.bashrc`. Do not suggest `gh auth login` first.

Parse URL (example `https://github.com/OWNER/REPO/pull/123`):

```bash
PR_URL="<paste>"
OWNER=$(echo "$PR_URL" | sed -E 's|https://github.com/([^/]+)/.*|\1|')
REPO=$(echo "$PR_URL" | sed -E 's|https://github.com/[^/]+/([^/]+)/.*|\1|')
PULL_NUMBER=$(echo "$PR_URL" | sed -E 's|.*/pull/([0-9]+).*|\1|')
echo "$OWNER $REPO $PULL_NUMBER"
```

If `MODE` is `ANALYZE` / `LOCK` / `REPLY` and there is no URL this turn, read `OWNER` `REPO` `PULL_NUMBER` `TICKET` from the HTML comment at the top of `RESOLVE_MD`.

```bash
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq "{title,.head.sha,.html_url}"
```

Set `HEAD_SHA` from `.head.sha`.

Extract `TICKET`:

```bash
TITLE=$(gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq .title)
BODY=$(gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq '.body // ""')
TICKET=$(printf '%s\n%s\n' "$TITLE" "$BODY" | grep -oE '[A-Z][A-Z0-9]+-[0-9]+' | head -1)
[ -n "$TICKET" ] || TICKET="NOJIRA-${PULL_NUMBER}"
echo "TICKET=$TICKET"
```

Set paths:

```bash
RESOLVE_ROOT="$HOME/pr-reviews"
RESOLVE_DIR="$RESOLVE_ROOT/$TICKET"
RESOLVE_MD="$RESOLVE_DIR/${TICKET}-resolve-comments.md"
```

---

## Step 1 — INIT (first document)

Only when `MODE=INIT`.

```bash
mkdir -p "$RESOLVE_DIR"
```

Fetch comments:

```bash
gh api --paginate "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments" > /tmp/resolve-comments-all.json
python3 - <<'PY'
import json
from pathlib import Path
raw = Path("/tmp/resolve-comments-all.json").read_text()
data = json.loads(raw)
# gh --paginate may yield one array, or NDJSON of arrays; normalize
if isinstance(data, dict):
    flat = [data]
elif data and isinstance(data, list) and data and isinstance(data[0], list):
    flat = [c for page in data for c in page]
else:
    flat = data
skip = {
    "github-actions[bot]", "codecov[bot]", "dependabot[bot]",
    "cursor[bot]", "copilot-pull-request-reviewer[bot]",
}
roots = [
    c for c in flat
    if c.get("in_reply_to_id") is None
    and (c.get("user") or {}).get("login") not in skip
]
out = [{
    "id": c["id"],
    "html_url": c.get("html_url"),
    "login": (c.get("user") or {}).get("login"),
    "path": c.get("path"),
    "line": c.get("line") or c.get("original_line"),
    "diff_hunk": c.get("diff_hunk") or "(none)",
    "body": c.get("body") or "",
} for c in roots]
Path("/tmp/resolve-comments.json").write_text(json.dumps(out, indent=2))
print(f"root_comments={len(out)}")
PY
```

Set `ITERATION=1`.

Write `RESOLVE_MD` using the **Document header** + **Iteration heading** + one **Comment block — first pass** per comment from [templates.md](templates.md).

For each comment:

1. Use `diff_hunk` as the tagged code (or `(none)`).
2. Write **Issue summary** (writing-skill).
3. Write **What I intend to do** (concrete: fix / defend / ask / defer — with the actual plan).
4. Write **Summary of intended action** (writing-skill).
5. Leave an empty **Your input** open box (`INPUT_OPEN`).

Tell the user the absolute `RESOLVE_MD` path and comment count. Ask them to fill **Your input** boxes for any comment they want to steer, then say `analyze` (or say `good to go` if the first-pass plan is already fine).

Stop. Do not analyze or lock in the same turn unless the user already said so.

---

## Step 2 — NEW_ITERATION (append)

Only when `MODE=NEW_ITERATION`.

```bash
test -f "$RESOLVE_MD" || { echo "missing RESOLVE_MD"; exit 1; }
ITERATION=$(grep -E '^## Iteration [0-9]+' "$RESOLVE_MD" | sed -E 's/^## Iteration ([0-9]+)/\1/' | sort -n | tail -1)
ITERATION=$((ITERATION + 1))
echo "ITERATION=$ITERATION"
```

Re-fetch comments with the same commands as Step 1.

Append to `RESOLVE_MD` (do not rewrite earlier iterations):

- New `## Iteration <N>` heading (`status:open`)
- Fresh first-pass comment blocks for current root comments

Optional filter: if the user said "only unresolved" / "only new", skip comment ids that already have `locked:true` in any prior iteration. Default = include all current root comments.

Then stop and ask for inputs / `analyze` / `good to go`, same as INIT.

---

## Step 3 — ANALYZE

Only when `MODE=ANALYZE`.

1. Open `RESOLVE_MD`. Find the latest `## Iteration N` with `status:open`. If none open, ask whether to unlock or start `NEW_ITERATION`.
2. For **each** `### Comment` section in that iteration:
   - Find the last `<!-- INPUT_OPEN id=... -->` … `<!-- /INPUT_OPEN -->` block.
   - Read text inside the fenced `text` code box.
   - Trim whitespace. If empty → **skip** this comment.
   - If non-empty → this comment needs a new round.
3. For each comment that needs a round:
   - Let `R` = (number of existing `INPUT_CLOSED` for that id in this iteration) + 1.
   - Replace the open input block with an `INPUT_CLOSED` block (plain paragraphs; no text fence; preserve the user's words).
   - Read all prior `INPUT_CLOSED` texts + the original comment + prior intend sections.
   - Append **What I intend to do (considering your input)** + **Summary of intended action** (writing-skill) + a new empty `INPUT_OPEN` box.
4. Do **not** remove earlier intend sections. History stays.
5. Tell the user which comment ids were updated and which still have empty open inputs.

Stop. Wait for more inputs + `analyze`, or `good to go`.

### Decision table — who gets a new round

| Open input box content | Action |
|------------------------|--------|
| empty / whitespace only | leave comment unchanged |
| any non-empty text | close input → new intend + summary + new empty input |
| comment already has `locked:true` | skip; say it is locked |

---

## Step 4 — LOCK

Only when `MODE=LOCK`.

For **every** comment section in the current open iteration:

1. Take the latest **What I intend to do** section (last one in that comment).
2. Incorporate all `INPUT_CLOSED` texts for that comment.
3. Append the **Lock footer** from [templates.md](templates.md):
   - **Locked Decision** (writing-skill)
   - **Intended Reply** inside `REPLY_BODY` (writing-skill; this is what will be posted)
   - **Things to note while replying** (`(none)` or leftover instructions)
   - Marker `locked:true published:false`
4. Remove any trailing empty `INPUT_OPEN` box on that comment (lock ends the back-and-forth).
5. Set iteration marker to `status:locked`.

Tell the user they may edit **Intended Reply** and **Things to note** in the markdown, then say `reply` (or `make the changes. Commit and push to remote. Then reply`) when ready.

If a comment already has `locked:true`, do not rewrite it unless the user says `relock <COMMENT_ID>`.

---

## Step 5 — REPLY (apply → verify → test → commit → push → post)

Only when `MODE=REPLY`.

Triggers include: `reply`, `post replies`, `make the discussed changes and then post the reply`, `make the changes. Commit and push to remote. Then reply`, `apply and reply`.

Order is fixed for any fix-class work: **5.1 → 5.2 → 5.3 → 5.4 → 5.5**. Stop on failure; do not post fix-claiming replies for unfinished work. Reply-only comments may jump to 5.5.

### 5.0 Resolve `GIT_ROOT`

If unset, ask once. Check out the PR head:

```bash
test -d "$GIT_ROOT" || { echo "GIT_ROOT missing"; exit 1; }
cd "$GIT_ROOT"
HEAD_REF=$(gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq .head.ref)
git fetch origin
git switch "$HEAD_REF" 2>/dev/null || git switch -c "$HEAD_REF" --track "origin/$HEAD_REF"
git status -sb
```

### 5.1 Apply code changes from Locked Decisions

For each comment with `locked:true` and `published:false`:

| Locked Decision class | Action in `GIT_ROOT` |
|-----------------------|----------------------|
| fix / change code / add test / rename / etc. | Make the surgical edit now |
| defend / dismiss / no code change / reply-only | Skip code; reply only (5.5) |
| ask reviewer / need more info | Skip code; reply only (5.5) |
| blocked / cannot do yet | Skip code; do **not** post a done-sounding reply — report blocker |

Apply all fix-class edits. `git diff --stat`. If a fix-class edit failed, stop and ask.

### 5.2 Error-free check

If there is no code diff after 5.1, skip to 5.5.

Otherwise run the lightest checks that prove the touched code builds/parses. Prefer repo-standard commands if documented; else:

| Stack signals in `GIT_ROOT` | Run |
|-----------------------------|-----|
| `go.mod` | `go build ./...` and `go vet` on changed packages |
| `package.json` with lint script | `npm test` is Step 5.3; here `npm run lint` if present, else `npx tsc --noEmit` when `tsconfig` exists |
| `pyproject.toml` / `requirements.txt` | `python -m compileall` on changed paths |
| unknown | Ask once for the project's compile/lint command |

On failure: fix or stop. Do not commit, push, or post fix-claiming replies.

### 5.3 Test the code

If there is no code diff, skip.

Run the smallest relevant tests for the change (package/module tests, not necessarily the full suite). Prefer commands from repo docs/`Makefile`/`package.json`. Examples:

| Stack | Default |
|-------|---------|
| Go | `go test` on changed packages |
| JS/TS | `npm test` / `pnpm test` scoped if possible |
| Python | `pytest` on touched paths |

On failure: fix or stop. Do not commit/push/post for those fix-class comments.

Record what you ran and pass/fail in the chat report.

### 5.4 Commit and push

Only if there is a code diff and 5.2 + 5.3 passed.

Follow `~/skills/github-auth.md` (author env; never print tokens):

```bash
cd "$GIT_ROOT"
git status -sb
git diff --stat
git log -5 --oneline
# stage only files you changed for these Locked Decisions — never git add .
export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-karan-rohit}"
export GIT_AUTHOR_EMAIL="rohit.karan@nutanix.com"
export GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-karan-rohit}"
export GIT_COMMITTER_EMAIL="rohit.karan@nutanix.com"
git commit -m "$(cat <<EOF
${TICKET}: address PR review comments

EOF
)"
git log -1 --format='%ae %ce %s'
git push -u origin HEAD
```

Never `--force` / `--force-with-lease` unless the user explicitly demanded it this turn. If push fails, stop before 5.5 for fix-class comments.

### 5.5 Post replies

For each comment with `locked:true` and `published:false` that is allowed to post:

1. Read exact text in `<!-- REPLY_BODY id=ID -->` … `<!-- /REPLY_BODY -->` (user edits win).
2. Write body to `/tmp/reply-$COMMENT_ID.md` and post:

```bash
COMMENT_ID=<ID>
jq -n --rawfile body /tmp/reply-${COMMENT_ID}.md '{body:$body}' > /tmp/reply-${COMMENT_ID}.json
gh api   --method POST   -H "Accept: application/vnd.github+json"   "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments/${COMMENT_ID}/replies"   --input /tmp/reply-${COMMENT_ID}.json
```

`/replies` failure fallback (`in_reply_to`):

```bash
jq -n --rawfile body /tmp/reply-${COMMENT_ID}.md   --argjson reply_to "$COMMENT_ID"   '{body:$body, in_reply_to:$reply_to}' > /tmp/reply-fallback-${COMMENT_ID}.json
gh api   --method POST   -H "Accept: application/vnd.github+json"   "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments"   --input /tmp/reply-fallback-${COMMENT_ID}.json
```

On success → `published:true`. On failure → leave `published:false`, print error (no secrets), continue others.

Report: files changed, checks/tests run, commit SHA, push result, posted/failed/skipped ids.

---

## Step 6 — Writing requirements (every summary/reply)

Before drafting or revising peer-facing lines:

1. Read `~/skills/writing-skill/SKILL.md`.
2. Apply its editing procedure.
3. Keep replies short, concrete, and human. Use backticks for code identifiers.
4. Do not put local paths (`RESOLVE_MD`, skill paths) in GitHub reply bodies.

---

## Step 7 — Verification checklist

- [ ] `RESOLVE_DIR` is `$HOME/pr-reviews/<TICKET>/`
- [ ] `RESOLVE_MD` exists and uses Iteration headings
- [ ] INIT/NEW_ITERATION produced one section per root comment with empty `INPUT_OPEN`
- [ ] ANALYZE closed only non-empty inputs and appended a new intend round
- [ ] Closed inputs are plain text (no text box)
- [ ] LOCK wrote Locked Decision + Intended Reply + Things to note
- [ ] REPLY applied fix-class Locked Decisions in `GIT_ROOT`
- [ ] REPLY error-free check and tests passed (or skipped when no code diff)
- [ ] REPLY committed and pushed before posting fix-class replies
- [ ] REPLY posted exact `REPLY_BODY` text and flipped `published:true` only on success
- [ ] writing-skill applied to summaries and replies

---

## Step 8 — Report to user (every mode)

Always print:

```text
MODE=
TICKET=
RESOLVE_MD=
ITERATION=
updated_comment_ids=
next=
```

`next` examples:

- INIT/NEW_ITERATION → `Fill Your input boxes, then say analyze (or good to go)`
- ANALYZE → `Edit new input boxes and say analyze, or say good to go`
- LOCK → `Edit Intended Reply if needed, then say reply`
- REPLY → `Done` (apply+verify+test+commit+push+posts) or `Fix failures and say reply again`

---

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| `GITHUB_TOKEN=missing` | bashrc not sourced / unset | `source ~/.bashrc`; set PAT; retry |
| `gh` 401/403 | Token lacks repo scope | Fix PAT scopes; retry |
| No comments found | Only replies/bots, or none yet | Confirm with user; optional include bots |
| ANALYZE changed nothing | All open inputs empty | Tell user which boxes to fill |
| `/replies` 404 | Old API / permission | Use `in_reply_to` fallback |
| Wrong ticket folder | PR title missing KEY | User override `TICKET=...` then move/rename if needed |
| Edited wrong iteration | Multiple iterations | Only edit latest `status:open` (or unlock on request) |
| Code apply failed mid-REPLY | Ambiguous Locked Decision / wrong branch | Fix branch or decision; re-run REPLY; do not mark published |
| Build/lint/test failed | Regressions from the edit | Fix or stop; no commit/push/post for those fixes |
| Push rejected | Auth / protection / non-fast-forward | Fix remote; never force unless user demands; delay 5.5 |
| Reply posted but code missing | Skipped 5.1–5.4 | Treat as bug; apply, verify, test, commit, push; update reply if needed |

## Example flow

```text
User: /resolve-comments https://github.com/org/repo/pull/123
Agent: INIT → ~/pr-reviews/ERA-123/ERA-123-resolve-comments.md (Iteration 1)
User: (fills two input boxes) analyze
Agent: ANALYZE → closes those inputs, new intend rounds + empty boxes
User: good to go
Agent: LOCK → Locked Decision + Intended Reply per comment
User: (edits one Intended Reply) make the changes. Commit and push to remote. Then reply
Agent: REPLY → apply → verify → test → commit → push → post REPLY_BODY texts
```
