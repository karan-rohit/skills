---
name: pr-review
description: >-
  Structured GitHub PR review that validates JIRA linkage, PR description accuracy,
  bugs/security, a mandatory implementation deep-dive (failure cases, inefficiencies,
  dead code, stricter tests, decision/blast-radius challenges, rationale vs mechanism maps,
  exhaustive registry tests), code quality, docs, stacked-PR and related open-PR cohort
  context, then writes an iteration review artifact (markdown, optional Cursor canvas) with
  Blocking/Non-Blocking/Nit/Question findings and GitHub-pasteable comments. Use when the
  user asks to review a PR, /pr-review, or review a pull request. GitHub PRs only (not
  Gerrit). Also has a local-branch mode that self-reviews a branch before any PR exists
  (no GitHub reads or posts). Works in any harness (Cursor or not). Companion: publish-pr-review.
disable-model-invocation: true
---

# PR Review

Follow **Steps 0 → 8 in order**. Do not skip. Do not post comments to GitHub (that is **publish-pr-review**).

**Platform scope: GitHub pull requests only.** Do not use this skill to review or publish on Gerrit (`refs/for/...`). If the user pastes a Gerrit change, say this skill is GitHub-only and stop after offering high-level offline review notes if they still want them (no Gerrit publish).

**Must** read and apply `~/skills/writing-skill/SKILL.md` on every peer-facing draft (editing procedure) **before** preview or publish. Format/audience guides below still apply; this skill governs how the prose reads.
GitHub comment fences still follow [comment-voice.md](comment-voice.md) for shape; `writing-skill` is mandatory for the prose itself.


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

### GitHub auth (before any `gh` call)

Follow [`../github-auth.md`](../github-auth.md):

```bash
source ~/.bashrc >/dev/null 2>&1
export GH_TOKEN="${GH_TOKEN:-$GITHUB_TOKEN}"
[ -n "${GH_TOKEN:-}" ] || { echo "GITHUB_TOKEN missing — set it in ~/.bashrc"; exit 1; }
```

`GITHUB_TOKEN` is the GitHub PAT. Do not print it. Prefer it over `gh auth login`.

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
| 3 | Replace all `gh` calls with: `git -C $GIT_ROOT diff $BASE_REF...$HEAD_REF > /tmp/pr.diff`, `git -C $GIT_ROOT diff --stat $BASE_REF...$HEAD_REF > /tmp/pr-files.txt`, `git -C $GIT_ROOT log --format='%h %s' $BASE_REF..$HEAD_REF > /tmp/pr-commits.txt`. Title = first commit subject; body = `PR_BODY_FILE` content if given. No comments to load. Stack = the caller's statement, if any. Related open-PR cohort = N/A unless the caller supplies sibling PR numbers/URLs. |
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

### Related open-PR cohort (beyond the stack)

Stacked-base ownership is not enough when this PR owns a **cross-cutting control surface**
(mode gate, shared drain/admission, shared interceptor/registry) **or** the body/JIRA links
sibling work.

```bash
# Same epic / JIRA key in open PR titles/bodies (adjust jq as needed)
gh api "repos/${OWNER}/${REPO}/pulls?state=open&per_page=50"   --jq --arg k "$JIRA_KEY" '.[] | select((.title + " " + (.body // "")) | test($k;"i")) | "\(.number) \(.title)"'
# Also scan body for explicit related PR links: #12345
```

For each related open PR (title/body/key files — skim, do not full-review):

1. Does it start background loops or writers against state this PR claims to freeze/drain/guard?  
2. If yes → **Question** or Non-Blocking: name the gap and which PR should own the fix/docs.  
3. Record the cohort URLs in the artifact Introduction (even when N/A: `Related open PRs: none found`).

Do **not** require a fix in this PR when ownership clearly sits in the sibling — but do not
silently ignore the interaction.

---

## Step 4 — Severity rules (memorize)

Assign **exactly one** bucket per finding:

| Bucket | When |
|--------|------|
| Blocking | Bug; security; false claim in PR body; missing/invalid JIRA; missing Test Summary; undisclosed side effect; critical test gap; missing prerequisite/cross-repo PR callout; data-loss race; false ready/drained/zero or dishonest timeout on lifecycle signals; snapshot-then-act TOCTOU; incomplete drain + resume skip with no late-exit replacement; cancel path / mocks that only honor `Is(Canceled)` while prod returns nil; new lifecycle API without hang/timeout + interleave / late-exit tests; clear implementation failure-path defects ([implementation-pass.md](implementation-pass.md) §A); safety-critical gate/list with only partial / non-registry coverage; unrelated `go.mod`/`go.sum`/lockfile drift when the ticket does not own a dep change |
| Non-Blocking | Real improvement that need not block merge alone; dead/unused registration; reuse misses; widespread author-introduced blank/import/comment noise; wrong/ambiguous rationale after mechanism map; non-critical weak registry tests |
| Nit | Style / tiny polish; line-length on added lines; over-signaled atomics; collapsed blank-line / import-only / comment-noise hygiene; over-constrained test asserts |
| Question | Intent unclear — ask before asserting a defect; gate blast-radius / design-owned decisions; sibling open-PR ownership of a gap |

Unsure Blocking vs Non-Blocking → **Non-Blocking**, **except** for concurrency/lifecycle honesty
probes, **clear §A implementation failure-path hits**, and **module-file drift** in
[bug-security-pass.md](bug-security-pass.md) / [implementation-pass.md](implementation-pass.md) /
[anti-noise.md](anti-noise.md): when those probes fire and the defect is clear, prefer
**Blocking**. Do not recommend merge (and in local mode do not treat the review as clean) while
any such Blocking remains. Unsure if defect → **Question**.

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
3. Validate JIRA if possible (live ticket, not Glean):

```bash
J=~/agents/era-airavata-coding-agent/scripts/jira.sh
$J get "${JIRA_KEY}"    # loads JIRA_PERSONAL_TOKEN from ~/.bashrc if needed
```

If Atlassian MCP is `needsAuth`, do not call `mcp_auth` — use `$J` immediately.  
If you cannot validate → finding: could not validate JIRA (Non-Blocking unless number/link missing → Blocking).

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
   - When the diff touches pause/drain/stop + resume/restart + counts, run the **holistic lifecycle loop** in [bug-security-pass.md](bug-security-pass.md) (honesty → TOCTOU → leftover late-exit replacement → **cancel-signal / mock–prod fidelity** → adversarial tests). Green tests that mock `Canceled` while production returns nil are **Blocking**, not Pass.  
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

### 6.2b Implementation deep-dive (required — never skip)

Bugbot-clean is **not** enough. Run [implementation-pass.md](implementation-pass.md) on every
changed executable path — the holistic loop fills gaps the Bugbot/Security and checklist
passes often skim: failure/partial inputs, collapsed error codes, Start/Stop/seal
idempotency, validation holes, count under-counts, dead/unused registration, wrong-layer
reuse, unbounded fan-out, tests that prove **behavior** (not wrapper types), **decision
challenge** for new gates/lists (§F), **rationale/mechanism truth** with a holistic mechanism
map — not cite-only (§G), exhaustive registry vs partial coverage tests, and sync
over/under-signaling. Intro line: `Implementation: in-place agent pass`. Fold findings with
that file’s severity cheat sheet. Also use [reviewer-patterns.md](reviewer-patterns.md) as
the smell catalog.

### 6.3 Anti-noise + diff hygiene (before writing findings)

Apply [anti-noise.md](anti-noise.md) for **both** jobs:

1. **Drop** over-comments on generated/vendor/lockfile-only / CI-mandated format unless those rules say otherwise. Collapse duplicate nits into one.  
2. **Flag** author-introduced noise: blank-line-only hunks, import blank/grouping with no package change, comment reflow/duplication, drive-by renames — one collapsed **Nit** (or **Non-Blocking** if widespread / hides logic).  
3. **Module-file drift (hard):** if `go.mod`/`go.sum` (or npm/yarn/pnpm locks) change and the ticket does **not** own a dependency change → **Blocking**; restore to base. `go mod tidy` side effects are not ownership.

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

If the PR changes `.proto` / IDL / OpenAPI sources **or** adds call sites that need new
generated symbols — also run [generated-artifacts.md](generated-artifacts.md) **before**
any Blocking about missing `*.pb.go` / `*_pb2.py` / committed stubs. Classify
generate-on-build (gitignored + Makefile/CI regen) vs commit-generated. Local compile
failures against stale gitignored stubs are reviewer setup, not PR defects.

### 6.6 Code / tests / docs / general

Complete remaining items in [checklist.md](checklist.md) (including 13b / 15b / 16b / 17b /
18b / 18c / 27b / 28c / 28d / 33b / 49).
Confirm the Step 6.2b implementation pass was actually run — do not mark Pass by default.

Language naming: Go → Google Go; Java → google-java-format / repo Java; else repo.
Cyclomatic complexity target for changed functions: **≤ 10**.

**Style scan of added lines:** using repo style loaded in Step 2 (`go-style.mdc` or
equivalent), check wrap/line-length on lines **this PR adds**. Emit one collapsed **Nit**
listing every offender with a style-doc cite (do not stop at the first long line).

**Related open-PR cohort:** if Step 3 marked the trigger, ensure findings or an explicit
`Related open PRs: …` / `N/A` note landed in the artifact.

---

## Step 7 — Write the review artifact (REQUIRED)

**Always** write/update markdown at `$REVIEW_MD` using the exact structure in [artifact-guide.md](artifact-guide.md).

Rules:

1. Keep all previous iterations. Append `## Iteration ${ITERATION}`.  
2. Inside the iteration, section order: **Blocking → Non-Blocking → Questions → Nit**.  
3. Omit empty sections.  
4. Every finding uses the comment block template from [artifact-guide.md](artifact-guide.md) (metadata + checkbox + reviewer fields + GitHub paste fence). The **GitHub comment** fence must follow [comment-voice.md](comment-voice.md) — human prose, few parentheses, backticks for code, and an italic `*Suggestion:*` subheading for Blocking / Non-Blocking / Nit.  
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

**Mandatory before writing fences:** [comment-voice.md](comment-voice.md) **and** `~/skills/writing-skill/SKILL.md` (run the editing procedure on every GitHub fence).

Severity tag on line 1. Then short prose. For Blocking / Non-Blocking / Nit, end with an italic `*Suggestion:*` subheading. Do **not** put bold `Issue` / `Description` / `Suggestion` headings in the GitHub body.

```markdown
**[Blocking]**

The Test Summary only points at #29056, but this PR already adds unit tests for `ResolveDataDurability` and the mappers.

*Suggestion:* List what you ran on this PR and the results. Keep #29056 for the workflow/e2e coverage.
```

Questions (no Suggestion line):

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
4. Never claim a Bugbot/Security **subagent** ran if you did the in-place pass — label it `in-place agent pass`. Never skip Bugbot, Security, or the **implementation** pass (6.2b).  
5. Prefer fewer high-confidence findings over many guesses — but do **not** drop clear §A failure-path or inefficiency hits to stay quiet.  
6. If line vs general comment is unclear → set `anchor: ask` in metadata and ask the user before publish.  
7. If `REVIEW_DIR` resolution fails, create `pr-reviews` beside `nutanix-era-airavata` when found, else beside `GIT_ROOT`, else under `pwd` (Step 1).  
8. Markdown artifact is mandatory. Cursor canvas is optional.
9. GitHub only — do not publish to Gerrit via these skills. Local-branch mode never publishes anywhere.
10. Run anti-noise + diff-hygiene filters before finalizing findings (drop generated/vendor noise; flag author-introduced blank/import/comment churn; **Blocking** on unrelated module/lock drift).  
10b. Lifecycle reviews: prove cancel via production contract + ctx (not error-only `Is(Canceled)`); mocks must match prod (including nil). Failures are **Blocking** — no clean/merge-ready claim while open.
11. On Iteration 2+, finish the re-review delta table before new comment blocks.
12. GitHub fences follow [comment-voice.md](comment-voice.md) **and** `~/skills/writing-skill/SKILL.md`: human prose, few parentheses, backticks/fences for code, and `*Suggestion:*` for Blocking / Non-Blocking / Nit.
13. Cross-check PR description claims against the diff (metrics, logs, Helm, tests, log-level promises).
14. Prefer concrete asks and repo style cites (`go-style.mdc`, `go-testing.mdc`) over generic advice.
15. Before Blocking on "missing generated stubs", run [generated-artifacts.md](generated-artifacts.md): `git check-ignore` + Makefile/CI regen. Gitignored generate-on-build trees must not be demanded in the PR; do not trust local compile or Bugbot alone on this.
16. Implementation deep-dive is mandatory ([implementation-pass.md](implementation-pass.md)): failure cases, dead code, reuse, stricter tests, decision challenge (§F), rationale/mechanism truth with a holistic mechanism map (§G), exhaustive registry tests, sync over/under-signaling. `Implementation: in-place agent pass` in the intro.
17. When triggered, run the related open-PR cohort scan (Step 3) — stack ownership alone is not enough for cross-cutting gates/drains/registries.
18. Do not trust cited `file:line` alone when verifying comments/PR claims — map the real mechanism (providers, stages, registration, seal, runtime) first.
19. Style wrap: scan **added** lines against repo style; one Nit listing all offenders.

## Additional resources

- [checklist.md](checklist.md), [implementation-pass.md](implementation-pass.md), [bug-security-pass.md](bug-security-pass.md)
- [artifact-guide.md](artifact-guide.md), [comment-template.md](comment-template.md), [comment-voice.md](comment-voice.md)
- [reviewer-patterns.md](reviewer-patterns.md), [examples.md](examples.md), [special-surfaces.md](special-surfaces.md)
- [generated-artifacts.md](generated-artifacts.md), [re-review.md](re-review.md), [anti-noise.md](anti-noise.md), [checkout.md](checkout.md)
