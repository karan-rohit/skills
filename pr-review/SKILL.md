---
name: pr-review
description: >-
  Structured GitHub PR review that validates JIRA linkage, PR description accuracy,
  code quality, tests, docs, and stacked-PR context, then writes an iteration review
  artifact (markdown, optional Cursor canvas) with Blocking/Non-Blocking/Nit/Question
  findings and GitHub-pasteable comments. Use when the user asks to review a PR,
  /pr-review, or review a pull request. GitHub PRs only (not Gerrit). Also has a local-branch
  mode that self-reviews a branch before any PR exists (no GitHub reads or posts). Works in any
  harness (Cursor or not). Companion: publish-pr-review.
disable-model-invocation: true
---

# PR Review

Follow **Steps 0 → 8 in order**. Do not skip. Do not post comments to GitHub (that is **publish-pr-review**).

**Platform scope: GitHub pull requests only.** Do not use this skill to review or publish on Gerrit (`refs/for/...`). If the user pastes a Gerrit change, say this skill is GitHub-only and stop after offering high-level offline review notes if they still want them (no Gerrit publish).


This skill is **harness-agnostic**. Prefer plain shell + `gh` + files. Do not require Cursor MCP, Cursor canvas, or any IDE-only tool. If a nicer optional tool exists (Cursor canvas, Bugbot subagent), use it **in addition** to the required markdown artifact — never instead of it.

---

## Step 0 — Copy these variables

Fill every line before continuing. If a value is unknown, stop and ask the user once.

```text
PR_URL=
OWNER=                  # e.g. nutanix-enterprise
REPO=                   # e.g. nutanix-era-airavata
PULL_NUMBER=            # e.g. 29149
GIT_ROOT=               # absolute path to local clone of REPO (ask if missing)
JIRA_KEY=               # filled in Step 3 after reading the PR (or UNKNOWN)
REVIEW_DIR=             # filled in Step 1
REVIEW_MD=              # filled in Step 1: $REVIEW_DIR/${JIRA_KEY}-PR-Review.md
ITERATION=              # filled in Step 5
```

Parse `PR_URL` if given:

```bash
# Example: https://github.com/OWNER/REPO/pull/123
OWNER=$(echo "$PR_URL" | sed -E 's|https://github.com/([^/]+)/.*|\1|')
REPO=$(echo "$PR_URL" | sed -E 's|https://github.com/[^/]+/([^/]+)/.*|\1|')
PULL_NUMBER=$(echo "$PR_URL" | sed -E 's|.*/pull/([0-9]+).*|\1|')
```

If `PR_URL` / `OWNER`+`REPO`+`PULL_NUMBER` is missing → ask the user. Do not guess.
(Exception: local-branch mode, next section, needs no PR.)

---

## Local-branch mode (self-review before a PR exists)

Use when the caller (for example `era-airavata-coding-agent` phase 50) sets `LOCAL_MODE=1`. Same
review bar, same artifact format, but the input is a local diff and nothing touches GitHub.

```text
LOCAL_MODE=1
GIT_ROOT=               # local clone or worktree (required)
BASE_REF=origin/master  # or the lower stacked branch
HEAD_REF=               # branch under review
JIRA_KEY=               # required
REVIEW_DIR=             # given by the caller (e.g. ~/agents-metadata/<KEY>/self-review); else Step 1 rules
PR_BODY_FILE=           # optional draft PR body; enables the description checks
```

Overrides, step by step (everything not listed runs as normal):

| Step | In local mode |
|------|---------------|
| 0 / 0b | Skip PR URL parsing and the draft/WIP gate. |
| 0c | Skip checkout; review `GIT_ROOT` as is (`git -C $GIT_ROOT switch $HEAD_REF` only if the tree is clean). |
| 1 | Use the caller's `REVIEW_DIR` (mkdir -p). `REVIEW_MD=$REVIEW_DIR/${JIRA_KEY}-PR-Review.md`. |
| 3 | Replace all `gh` calls with: `git -C $GIT_ROOT diff $BASE_REF...$HEAD_REF > /tmp/pr.diff`, `git -C $GIT_ROOT diff --stat $BASE_REF...$HEAD_REF > /tmp/pr-files.txt`, `git -C $GIT_ROOT log --format='%h %s' $BASE_REF..$HEAD_REF > /tmp/pr-commits.txt`. Title = first commit subject; body = `PR_BODY_FILE` content if given. No comments to load. Stack = the caller's statement, if any. |
| 5 | Iterations work the same (append `## Iteration N`); the delta table compares with the previous local iteration. |
| 6.1 | If `PR_BODY_FILE` is empty, mark items 1-10 `N/A (no PR body yet)`; still check commit messages carry `JIRA_KEY`. Otherwise run them against the draft body. |
| 6.4 | Size: `git -C $GIT_ROOT diff --shortstat $BASE_REF...$HEAD_REF`. |
| 7 | Header: write `PR: local branch $HEAD_REF (no PR yet)` and `Repo: <repo name> (local)`. Mark every comment `published: false`; GitHub fences are still written (they become self-fix notes). No canvas. |
| 7b | Skip the overall reviewer note. |
| 8 | Print `REVIEW_MD`, counts per bucket, Blocking titles, and next action: "Fix Blocking findings (and chosen Non-Blocking), then re-run local mode." Never suggest publish-pr-review in local mode. |

Hard rule: in local mode never call `gh`, never post, never run publish-pr-review.

---

## Step 0b — Draft / WIP gate

From `/tmp/pr.json` (fetch in Step 3 if you must reorder: at minimum run `gh api repos/$OWNER/$REPO/pulls/$PULL_NUMBER --jq '{draft,title,body}'` early):

1. If `draft: true` OR title/body has `WIP` / `[WIP]` / `DO NOT REVIEW` / `PNRO` → **ask the user** once: continue full review anyway, or stop with a short note only?  
2. Default if user unavailable: produce the markdown artifact but mark Introduction with `Status: draft/WIP — comments may be premature` and prefer **Question** over **Blocking** for incomplete work.  
3. Do not publish (publish-pr-review) to a draft unless the user explicitly asks.

## Step 0c — Local checkout (before deep code reads)

Follow [checkout.md](checkout.md) now (or right after Step 3 once PR metadata exists). Set `GIT_ROOT` or accept `Checkout: no-clone`. Print the checkout mode in the eventual Introduction.

## Step 1 — Resolve REVIEW_DIR (where to save the review)

Run these checks **in order**. Stop at the first success. Create the directory if it does not exist (`mkdir -p`).

### 1.1 User override

If the user named a folder, or env/`{{PR_REVIEW_CANVAS_DIR}}` is set and writable:

```bash
REVIEW_DIR="<that path>"
mkdir -p "$REVIEW_DIR"
```

### 1.2 Cursor canvases folder (optional bonus location)

Only if this path exists or can be created and you are in Cursor:

```bash
# Replace <workspace> with the current workspace folder name under ~/.cursor/projects/
CANDIDATE="$HOME/.cursor/projects/<workspace>/canvases"
if [ -d "$HOME/.cursor/projects" ]; then
  # pick the workspace that contains GIT_ROOT or the current workspace
  ...
fi
```

If you use this directory, you may **also** write a Cursor `.canvas.tsx` later (Step 7 optional). You **must still** write the markdown file in Step 7.

### 1.3 Sibling `pr-reviews` next to `nutanix-era-airavata`

```bash
# Find airavata near GIT_ROOT / home / common parents
AIRAVATA=$(find "$(dirname "$GIT_ROOT")" "$HOME" -maxdepth 3 -type d -name 'nutanix-era-airavata' 2>/dev/null | head -1)
# Prefer: parent of GIT_ROOT if that parent contains nutanix-era-airavata
PARENT="$(dirname "$GIT_ROOT")"
if [ -d "$PARENT/nutanix-era-airavata" ]; then
  AIRAVATA="$PARENT/nutanix-era-airavata"
fi
if [ -n "$AIRAVATA" ] && [ -d "$AIRAVATA" ]; then
  REVIEW_DIR="$(dirname "$AIRAVATA")/pr-reviews"
  mkdir -p "$REVIEW_DIR"
fi
```

### 1.4 Sibling `pr-reviews` next to the repo under review

```bash
if [ -z "$REVIEW_DIR" ] && [ -n "$GIT_ROOT" ] && [ -d "$GIT_ROOT" ]; then
  REVIEW_DIR="$(dirname "$GIT_ROOT")/pr-reviews"
  mkdir -p "$REVIEW_DIR"
fi
```

### 1.5 Last resort

```bash
if [ -z "$REVIEW_DIR" ]; then
  REVIEW_DIR="$(pwd)/pr-reviews"
  mkdir -p "$REVIEW_DIR"
fi
```

**Required:** print `REVIEW_DIR=...` to the user.  
After `JIRA_KEY` is known (Step 3), set:

```text
REVIEW_MD=$REVIEW_DIR/${JIRA_KEY}-PR-Review.md
```

If `JIRA_KEY` is unknown, use `NOJIRA-${OWNER}-${REPO}-${PULL_NUMBER}-PR-Review.md`.

---

## Step 2 — Load repo guidance (do not invent rules)

From `GIT_ROOT`, read whatever exists (skip missing files quietly):

```bash
cd "$GIT_ROOT"
ls AGENTS.md CONTRIBUTING.md README.md 2>/dev/null
find .cursor/skills .cursor/rules -name 'SKILL.md' -o -name '*.mdc' 2>/dev/null | head -50
# Also look for Developer Guide / style guides
find . -maxdepth 4 \( -iname '*developer*guide*' -o -iname 'go-style*' -o -iname '*coding*standard*' \) 2>/dev/null | head -20
```

Rules:

- Prefer **repo** style rules over this skill when they conflict.
- If Bugbot / Security skills exist on disk, read them and follow them in Step 6:
  - `~/.cursor/skills-cursor/review-bugbot/SKILL.md`
  - `~/.cursor/skills-cursor/review-security/SKILL.md`
- Subagents are preferred when the harness offers `bugbot` / `security-review`.
- If skills/subagents are **not** available, you **must still perform the same work yourself** in-place (Step 6.2). This is not optional and is not a skip — you are the Bugbot/Security reviewer. Follow [bug-security-pass.md](bug-security-pass.md). In the review intro write `Bugbot: in-place agent pass` / `Security: in-place agent pass` (never claim a subagent ran; never write "skipped").

---

## Step 3 — Load the PR with `gh` (required)

Do **not** depend on GitHub MCP. Use `gh`:

```bash
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" > /tmp/pr.json
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/files?per_page=100" > /tmp/pr-files.json
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/commits?per_page=100" > /tmp/pr-commits.json
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/comments?per_page=100" > /tmp/pr-review-comments.json
gh api "repos/${OWNER}/${REPO}/issues/${PULL_NUMBER}/comments?per_page=100" > /tmp/pr-issue-comments.json
gh pr diff "$PULL_NUMBER" --repo "${OWNER}/${REPO}" > /tmp/pr.diff
```

Extract title, body, base branch, head branch, head SHA from `/tmp/pr.json`.

Set `JIRA_KEY` from title/body with pattern `[A-Z][A-Z0-9]+-[0-9]+` (first match). If none → `JIRA_KEY=UNKNOWN` and plan a **Blocking** finding for missing JIRA.

Set `REVIEW_MD` now (see Step 1).

### Stacked PRs

If base branch looks like another PR branch, or body mentions `Depends-On`, `stacked`, or `based on #N`:

```bash
gh api "repos/${OWNER}/${REPO}/pulls?state=open&per_page=50" --jq '.[] | "\(.number) \(.head.ref) \(.base.ref)"'
```

List the stack bottom → top. Fetch each stacked PR’s title/body/diff summary. Review **this** PR with that context. Do not re-flag behavior that only exists in a base PR unless this PR makes it worse.

**Stack ownership rules (cheap-model checklist):**

1. If a Blocking issue is **introduced in a lower PR** and only shows up because this PR sits on top → comment as **Question** or Non-Blocking note: “Belongs to base PR #X — fix there before/with this stack.” Do not demand a fix solely in the top PR if the owning change is below.  
2. If this PR **worsens** a base issue → **Blocking** on this PR, and mention the base PR link.  
3. If merge order matters (migrations, API before client) → Blocking/Non-Blocking on description: “State merge order: #A then #B.”  
4. Always list the stack URLs in the artifact Introduction / Stack section.

---

## Step 4 — Severity rules (memorize)

Assign **exactly one** bucket per finding:

| Bucket | When |
|--------|------|
| Blocking | Bug; security; false claim in PR body; missing/invalid JIRA; missing Test Summary; undisclosed side effect; critical test gap; missing prerequisite/cross-repo PR callout; data-loss race |
| Non-Blocking | Real improvement that need not block merge alone |
| Nit | Style / tiny polish |
| Question | Intent unclear — ask before asserting a defect |

Unsure Blocking vs Non-Blocking → **Non-Blocking**. Unsure if defect → **Question**.

---

## Step 5 — Decide ITERATION number

```bash
if [ -f "$REVIEW_MD" ]; then
  # highest "## Iteration N" in the file
  ITERATION=$(( $(grep -E '^## Iteration [0-9]+' "$REVIEW_MD" | sed -E 's/.*Iteration ([0-9]+)/\1/' | sort -n | tail -1) + 1 ))
else
  ITERATION=1
fi
```

If `ITERATION > 1`:

1. Read previous iterations in `$REVIEW_MD`.  
2. Re-read GitHub review + issue comments from Step 3.  
3. Follow [re-review.md](re-review.md): build the **Delta from Iteration N-1** table (**Resolved / Outdated / Still open / Regressed / Disputed**) **before** writing new comment blocks.  
4. Only emit full comment blocks for Still open, Regressed, and new findings.

---

## Step 6 — Run every checklist item

Open [checklist.md](checklist.md). For **each** numbered item, mark Pass / Fail / N/A with one line of evidence (file:line or PR body quote).

### 6.1 PR description (mandatory)

1. JIRA number present  
2. JIRA browse **link** present and **well-formed**:
   - Must be an `http://` or `https://` URL (not just the key).  
   - Path must contain the same `JIRA_KEY` (example pattern: `/browse/ERA-123` or issue URL that includes `ERA-123`).  
   - Host should look like a Jira host (contains `jira` / `atlassian` / your org’s known Jira host). If host is odd → **Question** or Non-Blocking “confirm JIRA link”.  
   - Number-only or `ERA-123` without URL → **Blocking** (missing link).  
3. Validate JIRA if possible:

```bash
# Prefer Atlassian/Jira CLI or API if configured. Example with curl if JIRA_BASE + token exist:
# curl -s -u "$JIRA_USER:$JIRA_TOKEN" "$JIRA_BASE/rest/api/2/issue/${JIRA_KEY}"
```

If you cannot validate → finding: could not validate JIRA (Non-Blocking unless number/link missing → Blocking).  
If Jira tools/MCP exist in the harness, you may use them; they are optional.

4. JIRA text matches the PR’s actual problem  
5. Objective summarized  
6. Code changes summarized accurately  
7. Test Summary with tests + results  
8. No false claims vs diff  
9. Side effects disclosed  
10. Prerequisite / cross-repo PRs linked when needed  

### 6.2 Bugs + security (required — never skip)

Do **both** passes. Prefer dedicated skills/subagents when present; otherwise **you** perform an equivalent in-place review. Same quality bar either way. Details: [bug-security-pass.md](bug-security-pass.md).

**Bugs (Bugbot-equivalent)**

1. If `review-bugbot` skill + `bugbot` subagent are available → follow that skill.  
2. Otherwise, in this same turn, review `/tmp/pr.diff` and the changed files under `GIT_ROOT` yourself:
   - Look for logic bugs, nil/null crashes, wrong conditions, broken error handling, off-by-one, race bugs, incorrect API contracts, test bugs that hide failures.  
   - Read surrounding code when the hunk is not enough.  
   - Produce findings as Severity / Location (`file:line`) / Finding.  
   - If none: record `Bugbot-equivalent: no bugs found`.  
3. Fold every finding into the review artifact with the right severity bucket (usually **Blocking** for real bugs).

**Security (Security-review-equivalent)**

1. If `review-security` skill + `security-review` subagent are available → follow that skill.  
2. Otherwise, in this same turn, review the same diff/files yourself for:
   - Injection, XSS, SSRF, path traversal, insecure deserialization  
   - AuthN/AuthZ gaps or bypasses  
   - Secrets / credentials / keys / tokens in code or tests  
   - Unsafe crypto, TLS verification skipped, weak randomness  
   - Sensitive data in logs, overly broad permissions, command injection  
3. If none: record `Security-equivalent: no issues found`.  
4. Fold findings into the artifact (usually **Blocking**).

Intro lines to use:

- Subagent used: `Bugbot: subagent` / `Security: subagent`  
- You did the work: `Bugbot: in-place agent pass` / `Security: in-place agent pass`  
- Never write `skipped` for these passes.

### 6.3 Anti-noise filter (before writing findings)

Apply [anti-noise.md](anti-noise.md). Drop comments on generated/vendor/lockfile-only/pure formatting unless those rules say otherwise. Collapse duplicate nits into one.

### 6.4 PR size / scope heuristic

```bash
# rough size
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}" --jq '{additions,deletions,changed_files}'
```

| Signal | Action |
|--------|--------|
| Very large (e.g. >400 changed files or >3000 +/- without generated noise) | Add **Non-Blocking** or **Question**: split into smaller PRs |
| Mixed concerns (feature + unrelated refactor + config + formatting) | **Non-Blocking**/**Question**: ask to split or explicitly justify in description |
| Description claims narrow fix but diff is wide | **Blocking** false-claim / scope |

### 6.5 Special surfaces

If files touch APIs/protos/OpenAPI/migrations/feature flags/Helm/auth — run [special-surfaces.md](special-surfaces.md) checks.

### 6.6 Code / tests / docs / general

Complete remaining items in [checklist.md](checklist.md). Use [reviewer-patterns.md](reviewer-patterns.md) as extra smells.

Language naming:

- Go → Google Go conventions  
- Java → google-java-format / repo Java style  
- Else → repo conventions  

Cyclomatic complexity target for changed functions: **≤ 10**.

---

## Step 7 — Write the review artifact (REQUIRED)

**Always** write/update markdown at `$REVIEW_MD` using the exact structure in [artifact-guide.md](artifact-guide.md).

Rules:

1. Keep all previous iterations. Append `## Iteration ${ITERATION}`.  
2. Inside the iteration, section order: **Blocking → Non-Blocking → Questions → Nit**.  
3. Omit empty sections.  
4. Every finding uses the comment block template from [artifact-guide.md](artifact-guide.md) (metadata + checkbox + reviewer fields + GitHub paste fence). The **GitHub comment** fence must follow [comment-voice.md](comment-voice.md) — human prose, few parentheses, backticks for code.  
5. Header must include OWNER, REPO, PULL_NUMBER, PR URL, JIRA, REVIEW_DIR, date.  
6. Introduction: 2–5 sentences on what the PR aims to fix/add.  

### Optional Cursor canvas

**Only if** you resolved a Cursor `canvases/` directory in Step 1.2 **and** the Cursor canvas skill/SDK is available:

- Also write `$REVIEW_DIR/${JIRA_KEY}-PR-Review.canvas.tsx` (or the Cursor canvases path) mirroring the same findings.  
- Read Cursor canvas docs first if present.  
- If anything about canvas is unclear or fails → **ignore canvas**; markdown alone is success.

If not in Cursor / canvas unavailable → skip silently. Markdown is the source of truth for **publish-pr-review**.

---

## Step 7b — Overall review note

Add one **general** comment candidate summarizing the iteration the way a human reviewer would:

- What you could or could not run locally.
- Open questions that are not tied to one line (ordering, live evidence, CI).
- On re-review: what is resolved vs still open.

Use Non-Blocking or Question unless something merge-blocking remains unanswered.

## Step 8 — Tell the user (chat/stdout)

Print exactly these sections:

1. `REVIEW_MD=<absolute path>` (and canvas path if written)  
2. One-sentence PR aim  
3. Counts: Blocking / Non-Blocking / Nit / Question  
4. Bullet list of Blocking issue titles only  
5. Next action: “Edit checkboxes (`- [ ]` → `- [x]`) on Iteration ${ITERATION} in the markdown file, then run **publish-pr-review**.”

Do not publish to GitHub from this skill.

---

## GitHub paste template (human voice)

**Mandatory before writing fences:** [comment-voice.md](comment-voice.md).

Severity tag on line 1. Rest is natural prose. Do **not** put bold `Issue` / `Description` / `Suggestion` headings in the GitHub body.

```markdown
**[Blocking]**

The Test Summary only points at #29056, but this PR already adds unit tests for `ResolveDataDurability` and the mappers.

Please list what you ran on this PR and the results. Keep #29056 for the workflow/e2e coverage.
```

Questions:

```markdown
**[Question]**

Can you explain why this mutex is essential? Who contends with `AddUnary` during startup?
```

More shapes: [comment-template.md](comment-template.md), [examples.md](examples.md).

---

## Hard rules for weak models / harnesses

1. Execute Steps 0→8 in order. After each step, confirm its outputs exist before the next.  
2. Required tools: shell, `gh`, file read/write. Everything else is optional.  
3. Never invent JIRA/API results.  
4. Never claim a Bugbot/Security **subagent** ran if you did the in-place pass — label it `in-place agent pass`. Never skip these passes.  
5. Prefer fewer high-confidence findings over many guesses.  
6. If line vs general comment is unclear → set `anchor: ask` in metadata and ask the user before publish.  
7. If `REVIEW_DIR` resolution fails, create `pr-reviews` beside `nutanix-era-airavata` when found, else beside `GIT_ROOT`, else under `pwd` (Step 1).  
8. Markdown artifact is mandatory. Cursor canvas is optional.
9. GitHub only — do not publish to Gerrit via these skills. Local-branch mode never publishes anywhere.
10. Run anti-noise filters before finalizing findings.
11. On Iteration 2+, finish the re-review delta table before new comment blocks.
12. GitHub fences follow [comment-voice.md](comment-voice.md): human prose, few parentheses, backticks/fences for code.
13. Cross-check PR description claims against the diff (metrics, logs, Helm, tests, log-level promises).
14. Prefer concrete asks and repo style cites (`go-style.mdc`, `go-testing.mdc`) over generic advice.


## Additional resources

- [checklist.md](checklist.md)
- [artifact-guide.md](artifact-guide.md)
- [comment-template.md](comment-template.md)
- [comment-voice.md](comment-voice.md)
- [reviewer-patterns.md](reviewer-patterns.md)
- [examples.md](examples.md)
- [special-surfaces.md](special-surfaces.md)
- [re-review.md](re-review.md)
- [anti-noise.md](anti-noise.md)
- [checkout.md](checkout.md)
