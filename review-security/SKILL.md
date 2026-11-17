---
name: review-security
description: >-
  Review local code changes for security issues using the Security Review
  subagent when available, otherwise an in-place structured security review.
  Use when the user says /review-security or asks for a security review of the diff.
---

# Review Security

Find **security issues** in a local git diff. Do **not** fix unless the user asks after findings.

## Step 0 — Variables

```text
GIT_ROOT=
DIFF_MODE=branch changes   # or uncommitted changes
BASE_BRANCH=               # optional
CUSTOM_INSTRUCTIONS=       # optional
```

```bash
cd "${GIT_ROOT:-.}" && git rev-parse --show-toplevel
```

Checkout a named PR/branch first if the user requested one (ask before stash).

## Step 1 — Choose path

| Condition | Path |
|-----------|------|
| Task/Subagent tool exists AND `security-review` in enum AND this run is NOT already Security Review | **Launch subagent** (Step 2A) |
| Otherwise | **In-place security review** (Step 2B) |

Already-in-review shape:

```text
Full Repository Path: ...
Diff: branch changes|uncommitted changes
```

## Step 2A — Launch security-review subagent

Exactly one `security-review` subagent:

- `run_in_background: false` unless asked otherwise
- `description: "Security Review"`
- `subagent_type: "security-review"`
- Prompt:

```text
Full Repository Path: <absolute repository path>
Diff: <branch changes|uncommitted changes>
Base Branch: <only if known non-default base>
Custom Instructions: <only if user gave extra instructions>
```

On failure: fix prompt and retry once; then stop with error. Then Step 3.

## Step 2B — In-place security review (any harness)

1. Collect diff (same commands as review-bugbot Step 2B). Empty → no diff; stop.

2. Prioritize:

- Injection (SQL/command/template), XSS, SSRF, path traversal
- Authn/authz bypass, IDOR, missing permission checks
- Secret leakage (tokens, keys, PII in logs)
- Insecure deserialization, weak crypto, hardcoded credentials
- Dangerous default configs, open CORS, debug endpoints
- Supply-chain / unsafe subprocess with user input

3. For each finding: cite the `file:line` and the concrete exploit/fail path. No speculative scanner noise.

4. Severity:

| Severity | Meaning |
|----------|---------|
| Critical | Direct exploit or secret exposure likely |
| High | Clear security defect on a reachable path |
| Medium | Defense-in-depth gap with plausible abuse |
| Low | Hardening nit with limited impact |

## Step 3 — Output format

No issues: `Security review found no issues`

Else table, severity descending, exact columns:

| Severity | Location (file:line) | Finding |
|----------|----------------------|---------|
| High | path:line | <crisp issue + impact> |

Preface optional: `Security review found N findings`.

## Hard rules

1. Do not fix or re-run unless asked.
2. Never print live secrets you discover; redact and point to the location.
3. Do not expand into a full product pentest — stay inside the diff.
4. For GitHub PR process/JIRA review use **pr-review**, not this skill.
