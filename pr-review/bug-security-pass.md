# Bug + security pass (subagent or in-place)

Both passes are **mandatory** on every PR review. Prefer Cursor Bugbot / Security Review subagents when the harness provides them. If not, **the agent performs the same review itself** — do not skip, do not stub, do not only write "skipped".

## Decision tree

```text
Is bugbot subagent + review-bugbot skill available?
  YES → follow ~/.cursor/skills-cursor/review-bugbot/SKILL.md
  NO  → do "In-place Bugbot-equivalent" below in this turn

Is security-review subagent + review-security skill available?
  YES → follow ~/.cursor/skills-cursor/review-security/SKILL.md
  NO  → do "In-place Security-equivalent" below in this turn
```

## Shared setup

Use the PR diff already fetched (`/tmp/pr.diff`) and changed file list (`/tmp/pr-files.json`). When a local checkout exists:

```bash
cd "$GIT_ROOT"
# optional: ensure you can read the changed files
gh api "repos/${OWNER}/${REPO}/pulls/${PULL_NUMBER}/files?per_page=100" --jq '.[].filename'
```

Read each changed file hunk **and** enough surrounding code to understand call sites. Do not review only the diff text if the bug depends on callers/callees.

## In-place Bugbot-equivalent

Goal: find real defects that would break behavior, data, or tests.

Check at least:

1. Null/nil unchecked dereferences; missing error checks (`err != nil`, exceptions).  
2. Wrong boolean logic; inverted conditions; off-by-one.  
3. Broken control flow (early return missing cleanup; unreachable required path).  
4. Incorrect use of APIs / SDKs vs existing call patterns in the repo.  
5. Concurrency: races, deadlocks, misuse of mutexes/channels.  
6. Resource leaks (files, connections, goroutines) on success and error paths.  
7. Tests that cannot fail, assert the wrong thing, or call the wrong helper.  
8. Behavior that contradicts comments, PR description, or adjacent functions.

Output table (keep for your notes, then fold into the review artifact):

```markdown
| Severity | Location | Finding |
|----------|----------|---------|
| HIGH | path/file.go:42 | … |
```

If empty: `Bugbot-equivalent: no bugs found`.

Map real bugs → **Blocking** (or **Question** if intent is unclear).

## In-place Security-equivalent

Goal: find vulnerabilities or risky security posture in the changed code.

Check at least:

1. **Secrets**: API keys, passwords, private keys, tokens, high-entropy credentials in source or tests.  
2. **Injection**: SQL/NoSQL/command/LDAP/template injection from unsanitized input.  
3. **AuthN/AuthZ**: missing checks, confused deputy, privilege bypass, IDOR.  
4. **SSR / path traversal / file access** from user-controlled paths.  
5. **Deserialization** of untrusted data; unsafe YAML/pickle/etc.  
6. **Crypto / TLS**: weak algorithms, disabled verification, static IVs, non-crypto RNG for secrets.  
7. **Sensitive logging**: tokens, PII, passwords in logs or error messages.  
8. **CORS / CSRF / cookie** flags when web surfaces change.  
9. **Supply chain**: new dependencies with obvious risk (pinning, unexpected scripts) when the PR adds them.

Output the same Severity / Location / Finding table.  
If empty: `Security-equivalent: no issues found`.

Map confirmed issues → **Blocking** (use **Question** only when exploitability depends on unknown deployment context).

## Recording in the review artifact

In **Introduction** (or a short "Tooling" blurb):

- `Bugbot: subagent` **or** `Bugbot: in-place agent pass`  
- `Security: subagent` **or** `Security: in-place agent pass`  

Each finding becomes a normal comment block (usually Blocking) with file, lines, GitHub paste text, and checkbox — same as any other finding.

## Quality bar

In-place passes must be as thorough as you would expect from the dedicated reviewers. "No issues" is allowed only after actually reading the diff and relevant code — not as a default.
