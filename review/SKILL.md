---
name: review
description: >-
  Choose Bugbot or Security Review for local code changes. Use when the user
  says /review, review my changes, or asks which review to run. Does not replace
  pr-review (GitHub PR structured review).
disable-model-invocation: true
---

# Review (router)

Pick **exactly one** review mode, then run that skill once. Do not run both unless the user asks for both.

## Step 0 — Ask which review

Ask with a single-select question (AskQuestion tool if available; otherwise plain text):

```text
Which review should I run?
A) bugbot — correctness / bug findings on the local diff
B) security — security findings on the local diff
```

Wait for the answer. Map:

| User says | Run skill |
|-----------|-----------|
| A / bugbot / bugs / correctness | `review-bugbot` |
| B / security / sec | `review-security` |
| both | Run bugbot first, then security, separately |
| unclear | Ask once more; if still unclear, default to **bugbot** and say so |

## Step 1 — Run the chosen skill

1. Read and follow `/home/rohit.karan/.agents/skills/review-bugbot/SKILL.md` **or** `.../review-security/SKILL.md` (whichever was chosen). If this workspace relocates skills, resolve the sibling folder next to this file.
2. Do not invent a third review mode here.
3. Do not fix code unless the user asks after findings are shown.

## Step 2 — Report

Return only the chosen skill's output table/status. Prefix with one line: `Review mode: bugbot|security`.

## When NOT to use

- Full GitHub PR review with JIRA / description checks → use **pr-review**
- Publishing comments to GitHub → use **publish-pr-review**
