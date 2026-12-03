---
name: era-pr-description
description: >-
  Writes the title and body for a nutanix-era-airavata (or sibling repo) pull request in the
  house format: Jira link, Change Summary with What/Why/How, stack and cross-repo dependencies,
  optional deep-dive sections, and a Test Summary with real commands, results and redacted log
  lines. Use when drafting or rewriting a PR description for an ERA ticket.
disable-model-invocation: true
---

# ERA PR description

**Must** read and apply `~/skills/writing-skill/SKILL.md` on every peer-facing draft (editing procedure) **before** preview or publish. Format/audience guides below still apply; this skill governs how the prose reads.

Format rules (single source): `~/agents/era-airavata-coding-agent/standards/pr-description.md`.
Skeleton: `~/agents/era-airavata-coding-agent/templates/pr-body.md`.
Voice: `~/agents/era-airavata-coding-agent/standards/writing-voice.md`.

## Inputs

```text
KEY=            # ticket key for this PR
REPO=           # nutanix-era-airavata | ntnx-api-era-airavata | ntnx-api-ndb-adonis | nutanix-era-umbrella-chart
GIT_ROOT=       # local clone
BASE=origin/master   # or the lower stacked branch
HEAD=           # PR branch
M=              # metadata folder if the coding agent is used (~/agents-metadata/<KEY or EPIC>), else empty
OUT=            # where to write the body, e.g. $M/pr-body-$REPO.md
```

## Steps

0. Read `~/skills/writing-skill/SKILL.md`. After the body is drafted from
   facts and templates, run its editing procedure on the full title and body before
   showing the preview.


1. **Collect facts** (do not write from memory):
   ```bash
   git -C "$GIT_ROOT" log --format='%h %s' $BASE..$HEAD
   git -C "$GIT_ROOT" diff --stat $BASE...$HEAD
   git -C "$GIT_ROOT" diff $BASE...$HEAD          # read it
   ```
   If `M` is set, also read: the approved plan revision (`$M/plan.md`), `decisions.md`,
   `test-summary.md` (local checks + latest passing cluster run), `links.md` (related PRs, stack,
   epic).
   JIRA summary: `~/agents/era-airavata-coding-agent/scripts/jira.sh field $KEY summary`.
2. **Title:** `<KEY>: <imperative summary>`, matching the commit style.
3. **Repo template check:** `nutanix-era-umbrella-chart` has `pull_request_template.md`; use it
   there. Other repos use the house format.
4. **Body:** fill the skeleton in this order:
   1. `### Jira ticket link: [<KEY>](https://jira.nutanix.com/browse/<KEY>)`
   2. Context lines only if true: Parent epic, PR stack (with merged/open state), Depends on,
      Related catalog/chart change.
   3. `### Change Summary` with **What** (sentence + per-component bullets), **Why**, **How**.
      For large or stacked work use `### Overview` with the same content.
   4. Deep-dive sections only when a reviewer needs evidence or a mechanism explained.
   5. `### Test Summary`: unit coverage bullets, "Run locally" commands, the cluster test
      (environment, command in a `bash` fence, result, 5-20 redacted log lines in a `text`
      fence), and what was not tested and why.
5. **Verify every claim** against the diff and test evidence. Remove anything you cannot point to.
   No tool footers, no AI mentions, no internal references.
6. Write to `$OUT` and show it in full. Publishing (`gh pr create` / `gh pr edit`) is done by the
   caller after approval. Caller must load `GITHUB_TOKEN` from `~/.bashrc` (`export
   GH_TOKEN="$GITHUB_TOKEN"`) per [`../github-auth.md`](../github-auth.md); do not lead with
   `gh auth login`.

## Example (shape, from a merged PR)

```markdown
### Jira ticket link: [ERA-68971](https://jira.nutanix.com/browse/ERA-68971)

### Related catalog change
Adonis error **40016** message is broadened in **`ntnx-api-era-airavata`** so the client-facing text also names leftover external networks and container network profiles (same error code; no new code).

### Change Summary

**What:**
Block Kubernetes cluster deregister when user-created external networks or non-system container network profiles still reference the cluster.

- **db_lcm:** add internal `CountClusterNetworkingDependencies` RPC that counts external networks and non-system network profiles for a cluster.
- **Primus:** before starting the Hermes deregister workflow, call that count. If non-zero, fail with the existing AppError **40016** (`FAILED_PRECONDITION`).

**Why:**
Deregister could succeed while external networks and container network profiles still pointed at the deleted cluster, leaving orphaned config.

**How:**
Fail closed at the Primus `Delete` pre-check (same pattern as the database gate) and reuse the existing `40016` AppError.

### Test Summary

Unit tests cover:
- db_lcm count service (external vs internal networks; user vs system profiles)
- Primus `Delete` blocks when networking leftovers exist and still expects **40016**

Run locally:
- `services/db_lcm_service`: network configuration service and cluster networking handler tests
- `services/primus_service`: `./internal/services/` and `./internal/handlers/` cluster delete cases
```

A cluster-test block would follow "Run locally" with the command and log lines.
