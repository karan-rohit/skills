# Review artifact guide (markdown = source of truth)

Every harness must produce this markdown file. Cursor `.canvas.tsx` is optional and never required for publishing.

## File location

```text
$PR_REVIEWS_FOLDER_PATH/<JIRA-TICKET-ID>/pr-review.md
```

Equivalent variables after Step 1 / Step 3:

```text
REVIEW_DIR=$PR_REVIEWS_FOLDER_PATH/$JIRA_KEY
REVIEW_MD=$REVIEW_DIR/pr-review.md
```

`PR_REVIEWS_FOLDER_PATH` comes from `~/.bashrc` (override → bashrc export → fallback beside repo / `./pr-reviews`). Each JIRA ticket gets its own subfolder; unknown JIRA uses `NOJIRA-OWNER-REPO-PULL`.

## Full file skeleton

Copy this skeleton. Keep prior iterations when updating.

```markdown
<!-- PR_META
owner: OWNER
repo: REPO
pull: PULL_NUMBER
jira: JIRA_KEY
jira_url: https://...
pr_url: https://github.com/OWNER/REPO/pull/PULL_NUMBER
git_root: /absolute/path/to/repo
review_dir: /absolute/path/to/pr-reviews/JIRA_KEY
-->

# JIRA_KEY PR Review

- **PR:** [title](pr_url)
- **Repo:** OWNER/REPO#PULL_NUMBER
- **JIRA:** [JIRA_KEY](jira_url) (or UNKNOWN)
- **Review dir:** review_dir
- **Date:** YYYY-MM-DD

## Introduction

Two to five sentences: what this PR aims to fix or add.

Also record tooling lines, for example:

- `Bugbot: in-place agent pass` / `Security: in-place agent pass`
- `Aleksander: skill pass` / `Aleksander: in-place agent pass`
- `Implementation: in-place agent pass`
- `High-signal probes: completed` or `High-signal probes: N/A (no matching surfaces)`
- `Evidence/depth: completed`
- `NDB product checks: …` or `N/A`
- Checkout mode; related open PRs (or none found)

## Stack (optional)

- #123 → #456 → #PULL_NUMBER (bottom to top)

## Change map and reading order

| # | File | Role | Risk | Why read it |
|---|------|------|------|-------------|
| 1 | `path` | core logic | High | … |

Generated/vendor listed as not reviewed. Prioritization note if the PR is large.

## Logic / scenario matrix

| # | Scenario | Expected | Actual (path:line) | OK? | Test |
|---|----------|----------|--------------------|-----|------|
| 1 | Happy path | … | … | Y/N | … |

Or one line: `N/A (docs/YAML-only)`.

## Verification ledger

| # | Check | Method | Evidence | Result |
|---|-------|--------|----------|--------|
| 1 | … | `go test …` | exit 0 / key line | Pass |

**Not verified:** … (with reason)

## Design / Jira alignment

| ID | Item | Status | Evidence | Notes |
|----|------|--------|----------|-------|
| R1 | … | Implemented | path:line | … |

Or `N/A (no design/Jira beyond key)` / ask in Questions if non-trivial.

## Iteration 1

<!-- iteration:1 locked:false -->

### Blocking

#### Comment: iter1-blocking-short-slug

<!--
id: iter1-blocking-short-slug
iteration: 1
bucket: Blocking
file: path/to/file.go
startLine: 10
endLine: 18
side: RIGHT
anchor: line
published: false
-->

- [ ] Publish

**File:** `path/to/file.go`

**Lines:** 10-18

**Issue:** Short title

**Description:** What is wrong.

*Suggestion:* What to change.

<details>
<summary>Explanation for the reviewer</summary>

**In-depth explanation:** Technical, crisp detail for the human reviewer (not pasted to GitHub): root cause, failing path, invariants broken, and why the suggested fix is correct.

**Easy to understand explanation:** Same issue in plain language a non-engineer can follow: what breaks, who/what is affected, and what “fixed” looks like, in a short easy-to-follow flow.

**Summary:** Very brief takeaway of the issue. Must apply `~/skills/writing-skill/SKILL.md` (tight, natural, no slogan-y padding).

</details>

**GitHub comment:**

~~~markdown
**[Blocking]**

Short observation with `code` in backticks.

Why it matters, in plain sentences.

*Suggestion:* What you want changed.
~~~

The GitHub fence must follow [comment-voice.md](comment-voice.md) and **must** apply `~/skills/writing-skill/SKILL.md`. For Blocking / Non-Blocking / Nit, end with an italic `*Suggestion:*` subheading. Do not use bold `Issue` / `Description` / `Suggestion` headings in that fence.

### Non-Blocking

(same comment shape; bucket Non-Blocking; GitHub fence ends with `*Suggestion:* …`)

### Questions

#### Comment: iter1-question-short-slug

<!--
id: iter1-question-short-slug
iteration: 1
bucket: Question
file: path/to/file.go
startLine: 5
endLine: 5
side: RIGHT
anchor: line
published: false
-->

- [ ] Publish

**File:** `path/to/file.go`

**Lines:** 5

**Question:** Clear question for the author.

<details>
<summary>Explanation for the reviewer</summary>

**In-depth explanation:** Technical, crisp detail on why this question matters (not pasted to GitHub).

**Easy to understand explanation:** Plain-language version a non-engineer can follow.

**Summary:** Very brief takeaway. Must apply `~/skills/writing-skill/SKILL.md`.

</details>

**GitHub comment:**

~~~markdown
**[Question]**

Clear question for the author.
~~~

### Nit

(same as Blocking shape; bucket Nit; GitHub fence ends with `*Suggestion:* …`)
```

## Field rules

| Field | Rule |
|-------|------|
| `id` | `iter{N}-{bucket}-{short-slug}` using bucket token `blocking` / `non-blocking` / `nit` / `question` |
| `file` | Repo-relative path, or `null` for general PR thread |
| `anchor` | `line` \| `file` \| `general` \| `ask` |
| `side` | Usually `RIGHT` |
| Checkbox | `- [ ] Publish` until user selects; user changes to `- [x] Publish` to select |
| GitHub comment | Exact text publish-pr-review will post; fenced with `~~~markdown` |

General PR-thread comment: set `file: null`, `startLine: null`, `endLine: null`, `anchor: general`.

## Section order inside each iteration

1. Blocking  
2. Non-Blocking  
3. Questions  
4. Nit  

Omit a section if it has zero comments.

After the buckets (still inside the iteration, or once at the end of Iteration 1):

```markdown
### Pre-existing (FYI)

- `path:line` — short note (not introduced by this diff)

### Dropped in skeptic pass

- Short title — reason (false positive / already guarded / not introduced)
```

Every Blocking finding’s internal notes should include confidence (`verified` | `likely`)
and skeptic result (`confirmed` | `question` | `false positive`) when
[evidence-depth.md](evidence-depth.md) §G ran.

## Locked iterations (after publish-pr-review)

When Iteration N is published/frozen, rewrite its header to:

```markdown
## Iteration N

<!-- iteration:N locked:true -->
```

For each comment in that iteration:

- If posted: `- [x] Published` and `published: true` in the HTML metadata comment  
- If not posted: `- [ ] Locked (not published)` and leave `published: false`  
- Do not allow further checkbox edits on locked iterations (publish skill must refuse)

## Optional Cursor canvas

If (and only if) writing `.canvas.tsx`:

- Mirror the same findings and ids  
- Checkboxes must reflect the same selected/published/locked semantics  
- Failure to write canvas is OK if markdown exists  

Publish always reads **markdown first**.


## Iteration 2+ delta block

After `## Iteration N`, before findings, include the delta table from [re-review.md](re-review.md).

## Keep reviews out of git (recommended)

Prefer `PR_REVIEWS_FOLDER_PATH` **outside** the repo worktree (e.g. `~/pr-reviews`). If a fallback lands inside a repo, add that folder to `.gitignore` or warn the user not to commit review markdown.
