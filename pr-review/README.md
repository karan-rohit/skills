# pr-review

Structured review of a **GitHub pull request** that produces a markdown review artifact. It does **not** post anything to GitHub. Use `publish-pr-review` for that.

## Use it when

You say "review this PR", `/pr-review`, or paste a GitHub PR URL. It is explicit-invocation only (`disable-model-invocation: true`).

GitHub PRs only. For a Gerrit change it says so and stops (offering offline notes at most).

## Local-branch mode

Set `LOCAL_MODE=1` with `GIT_ROOT`, `BASE_REF`, `HEAD_REF` and `JIRA_KEY` to self-review a branch
before a PR exists. It reads the diff with `git` (no `gh`), runs the same checklist and bug and
security passes, writes the same artifact to the caller's `REVIEW_DIR`, and never publishes. The
`era-airavata-coding-agent` runs it in a loop until no Blocking findings remain. Pass
`PR_BODY_FILE` to also check a draft PR description.

## What it checks

- JIRA linkage and whether the PR description matches the diff.
- Bugs and security (a required pass that is never skipped).
- Code quality, tests, docs, special surfaces, and stacked-PR context.
- An anti-noise filter drops low-confidence findings.

## Output

A markdown file `<JIRA>-PR-Review.md` in a resolved `pr-reviews` folder, with one `## Iteration N` block per review round. Findings are bucketed **Blocking / Non-Blocking / Questions / Nit**. Each has a checkbox and a GitHub-ready comment in a human voice.

Edit the checkboxes (`- [ ]` to `- [x]`), then run `publish-pr-review`.

Optional extras (Cursor canvas, Bugbot-style pass) are added on top, never instead of the markdown.

## Flow (Steps 0–8)

variables → draft/WIP gate → local checkout → pick `REVIEW_DIR` → load repo guidance → load PR with `gh` → severity rules → iteration number → checklist → write artifact → overall note → tell you the path, counts, blocking titles, and next action.

## Needs

- `gh` signed in, shell, and file access. A local clone is preferred (`checkout.md`).

## Companion files in this folder

`checklist.md`, `artifact-guide.md`, `comment-template.md`, `comment-voice.md`, `reviewer-patterns.md`, `examples.md`, `special-surfaces.md`, `re-review.md`, `anti-noise.md`, `checkout.md`, `bug-security-pass.md`, `canvas-guide.md`.

## Rules to know

- Never posts to GitHub or approves anything.
- Draft/WIP PRs: it asks before a full review.
- Unsure Blocking vs Non-Blocking means Non-Blocking. Unsure it is a defect means Question.
