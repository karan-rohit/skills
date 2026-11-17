# Re-review delta (Iteration 2+)

When `$REVIEW_MD` already has Iteration N-1, do **not** blindly restate findings. Build a delta table first.

## Step 1 — Collect previous findings

From the previous iteration(s) in `$REVIEW_MD`, list each comment `id`, `bucket`, `file`, `lines`, one-line issue.

## Step 2 — For each previous finding, classify

| Status | Meaning | Action now |
|--------|---------|------------|
| **Resolved** | Code/PR body fixed the issue | Do not re-comment. Optionally one line under “Resolved since last iteration”. |
| **Outdated** | File/lines moved or issue no longer applies | Do not re-comment. |
| **Still open** | Still present | Re-add as a finding; start Issue with `Still open:` and keep same concern. Prefer same `id` suffix. |
| **Regressed** | Was fixed, now broken again | Re-add as **Blocking** (usually); start Issue with `Regressed:`. |
| **Disputed** | Author disagreed; still unclear | Prefer **Question** or note “Open dispute — …” |

Use GitHub threads from Step 3 of the main skill (`/tmp/pr-review-comments.json`) to see author replies and resolves.

## Step 3 — Write the delta into the new iteration

At the top of `## Iteration N`, include:

```markdown
### Delta from Iteration N-1

| ID | Status | Notes |
|----|--------|-------|
| iter1-blocking-foo | Resolved | Author added nil check |
| iter1-nit-imports | Still open | Still wrong group |
| iter1-question-ha | Resolved | Explained in reply |
```

Then only create full comment blocks for: **Still open**, **Regressed**, and **new** findings.

## Step 4 — New findings

Anything not in the previous iteration is “new”. Mark in Explanation: `New in Iteration N`.

## Hard rules

1. Never spam GitHub with identical comments that were already published and still accurate — mark Still open in the artifact; user may choose whether to publish again.  
2. If publishing a Still open item again, say so in the GitHub body first line: `Follow-up (still open): …`  
3. Cheap models: finish the delta table **before** writing new comment blocks.
