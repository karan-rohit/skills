# PR Review Checklist

Agent must evaluate every item. Mark each as Pass / Fail / N/A with evidence.

## PR description

1. JIRA ticket **number** present in title or body.
2. JIRA **browse link** present in body (not number-only).
3. JIRA ticket exists and is reachable (`~/agents/era-airavata-coding-agent/scripts/jira.sh get $JIRA_KEY`).
4. JIRA summary/description matches the problem this PR solves.
5. Body clearly states the **objective** of the PR.
6. Body summarizes the **code changes** accurately.
7. **Test Summary** section exists and lists tests performed + results.
8. No **false claims** (claims feature/fix/behavior not present in the diff).
9. Undisclosed **side effects**: code must not do extra work beyond what the body states; if it does, body must call it out.
10. If change **depends on** another PR/repo merge first, body states that with links.
11. If change **requires or creates** related PRs in other repos, body links those PRs.
12. Pending/child JIRA tickets called out in body with links (comments may use key-only).

## Code

13. No bugs — run **review-bugbot** when available, otherwise do the full in-place Bugbot-equivalent pass ([bug-security-pass.md](bug-security-pass.md)).
14. No security vulnerabilities — run **review-security** when available, otherwise do the full in-place Security-equivalent pass ([bug-security-pass.md](bug-security-pass.md)).
15. No redundant/unused variables, functions, or workflows unless design/docs say they are intentional for a follow-up.
16. No obvious time/space inefficiencies that are easy to avoid in the changed code.
17. Naming matches language conventions (Go: Google Go; Java: google-java-format / repo Java style; else repo).
18. Comments convey intent; side effects documented in comments; human-readable.
19. Dependent/pending/child tickets mentioned in comments as **ticket keys only** (links belong in PR body).
20. Other potential errors/threats (nil deref, wrong error handling, resource leaks, authZ gaps).
21. Two variables in the same flow do not store the same value unless needed.
22. Nested if/else/loops simplified where complexity can drop without obscuring intent.
23. Agent suggestions for cleaner design (bucket as Non-Blocking or Question unless clearly wrong).
24. Maximize reuse; no duplicate functions doing the same thing; extract repeated blocks when clearly beneficial.
25. Follow general best practices **and** patterns used by other developers in this repo.
26. Race conditions; unnecessary mutexes; missing synchronization where needed.
27. Cross-repo impact checked; related PRs mentioned in description when needed.

## Tests

28. Tests cover new/changed scenarios and behaviors (happy path + meaningful edges).
29. Changed functions aim for cyclomatic complexity **≤ 10** (flag higher).
30. Tests themselves are correct (right helpers, assertions, no dead asserts).

## Documentation

31. Follows established practices from codebase / Developer Guide / README.
32. In-repo docs updated when behavior/config/API changes require it; docs stay consistent with the PR.

## General

33. Stacked GitHub PRs: review with full stack context.
34. Any other high-confidence issue the agent finds.

## Bucket hints

| Symptom | Typical bucket |
|---------|----------------|
| Wrong behavior / crash / data loss | Blocking |
| Security vulnerability | Blocking |
| Missing JIRA / invalid JIRA / false claim / missing Test Summary | Blocking |
| Undisclosed side effect or missing prerequisite PR | Blocking |
| Unused code without follow-up note | Non-Blocking |
| Complexity / inefficiency / weak tests | Non-Blocking |
| Import order / tiny style | Nit |
| "Why this approach?" / ambiguous intent | Question |

## Process / noise / surfaces

35. Draft/WIP handled (asked user or labeled in intro).
36. Checkout mode recorded (`existing` / `gh-pr-checkout` / `fresh-clone` / `no-clone`).
37. Anti-noise rules applied (no drive-by comments on generated/vendor/lockfile-only/pure format).
38. PR size/scope heuristic applied when large or mixed.
39. Special surfaces checked when APIs/protos/OpenAPI/migrations/flags/Helm/auth touched.
40. Iteration 2+: delta table completed before new findings.
41. JIRA link is a real browse URL containing the same issue key.
42. Platform is GitHub (skill does not cover Gerrit publish).

43. GitHub comment fences use human voice ([comment-voice.md](comment-voice.md)) — no robotic Issue/Description/Suggestion headings in the paste body.
44. Description claims about metrics/logs/Helm/behavior verified against the diff.
45. Exported/public API docs are adequate; no forbidden pre-`package` package comments when Go style forbids them.
46. Logging levels appropriate for kill-switch / expected skip paths; correlation IDs on async failure logs when required by repo rules.
47. Test names and table-driven style match repo testing guides when present.
48. Overall iteration summary comment drafted when useful (local run limits, open non-line items).
