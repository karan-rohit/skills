# split-to-prs

Splits one pile of work (dirty tree, branch, chat changes, or an oversized PR) into a few **small, reviewable GitHub PRs**.

## Use it when

**Must** use `writing-skill` on every PR title and body.

You say "split this into smaller PRs", "split my branch", or "split this PR". It is **explicit-invocation only** (`disable-model-invocation: true`), so ask for it by name.

GitHub only. If the remote is Gerrit-only (`refs/for/...`), the skill stops.

## Defaults

- **Independent PRs** off the default branch.
- **Stacked PRs only when truly necessary** (for example, PR2 cannot compile without PR1 and no safe shim exists).
- Size targets: about 300 changed lines or fewer per PR, 15 files or fewer, one concern each. Over about 500 lines needs your OK.

## Flow

1. Fill variables (`gh` auth, default branch, source ref, optional existing PR).
2. Read the current state (read-only).
3. Find natural slices.
4. **Propose a split plan and wait for your approval.** Nothing is created before that.
5. Save a recoverable snapshot of any uncommitted work before touching anything.
6. For each approved slice: new branch, stage **named files only**, commit, push, `gh pr create`.
7. Report PR URLs and the backup ref.

## Hard rules

- No branches, commits, pushes, or PRs before plan approval.
- Never discard work. No `reset --hard`, `clean -fdx`, branch deletion, or history rewrite without your explicit approval.
- Never `git add .` or `git add -A`.
- Never merge PRs. Never update git config.
- Force-push only with your OK, and only `--force-with-lease`.

## Needs

- `git`, `gh` (signed in), and a clone of the repo.

## Pairs well with

- `autopilot` — drive each resulting PR to merge-ready.
