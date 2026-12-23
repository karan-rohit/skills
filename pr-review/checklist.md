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
13a. **Aleksander deep review** completed ([aleksander-pass.md](aleksander-pass.md); prefer
    `~/skills/pr-review-aleksander/SKILL.md` findings-only) — logic/scenario matrix, contracts,
    verification ledger, design/Jira, tests, skeptic, NDB Appendix G when triggered. Fold
    Critical/High → Blocking. Intro: `Aleksander: skill pass` or `Aleksander: in-place agent pass`.
    Never skip.
13b. **Implementation deep-dive** completed ([implementation-pass.md](implementation-pass.md)) —
    failure/partial inputs, collapsed error codes, seal/Start-Stop idempotency, validation
    holes, count under-counts, dead registration, wrong-layer reuse, unbounded fan-out,
    **decision challenge** (§F), **rationale/mechanism truth** (§G), exhaustive registry tests,
    sync over/under-signaling. Intro must say `Implementation: in-place agent pass`. Never skip.
13c. **High-signal probes** completed ([high-signal-probes.md](high-signal-probes.md)) when
     triggers match — silent fail-open/noop while ON, DSL/catalog silent miscompile,
     asymmetric gates, background-writer inventory, partial identity pairs, sealed-chain
     drops, Stop-past-deadline, Helm/async description honesty, test authenticity.
     Intro: `High-signal probes: completed` or `N/A (no matching surfaces)`. Never skip the
     trigger check.
13d. **Evidence + depth** completed ([evidence-depth.md](evidence-depth.md)) — change map,
     scenario matrix, data provenance, verification ledger (only checks actually run),
     design/Jira table, design/simplicity verdicts, skeptic on every Blocking finding,
     hidden-text scan, release-scope gate. Intro: `Evidence/depth: completed`. Never skip.
13e. **NDB product checks** ([ndb-product-checks.md](ndb-product-checks.md)) when airavata
     triggers match; else N/A with evidence. Load repo `code-review` skill + hermes Go
     service guide at base when present.
14. No security vulnerabilities — run **review-security** when available, otherwise do the full in-place Security-equivalent pass ([bug-security-pass.md](bug-security-pass.md)).
15. No redundant/unused variables, functions, fields, extractors, or workflows unless design/docs say they are intentional for a follow-up (one JIRA+TODO for a group — do not paste on every stub).
15b. No register-but-never-resolve DI entries; shared clients/configs registered in the shared
     provider so later providers can reuse them (not buried in a leaf provider).
16. No obvious time/space inefficiencies that are easy to avoid in the changed code (duplicate
    work, needless copies, O(n) where an existing helper already solves it).
16b. Unbounded goroutine/request fan-out has a ponytail/ceiling note (or a bound); types that
     hold shared pointers document **must not copy** after construction when relevant.
17. Naming matches language conventions (Go: Google Go; Java: google-java-format / repo Java style; else repo).
17b. Repo style wrap/line-length on **lines this PR adds** (e.g. `go-style.mdc` ~100 columns):
     one collapsed Nit listing all offenders with a style-doc cite.
18. Comments convey **contract / why** (not who calls this); side effects documented; no
    repeated rationale novels across fields + README; human-readable.
18b. **Rationale / mechanism truth:** new/changed explanatory comments, exclusion reasons,
     README lines, and PR claims that assert *why* a mechanism works must match a holistic
     mechanism map (framework/provider/stage/registry/lifecycle) — not a cite-only check.
     Fan out the same wrong or ambiguous phrase across config/tests/README/PR body
     ([implementation-pass.md](implementation-pass.md) §G).
18c. **Decision challenge:** new/expanded allow/deny/exclude/gate/mode lists — verify the
     stated reason against the real callee and caller blast radius; Question when product
     intent is unclear ([implementation-pass.md](implementation-pass.md) §F).
19. Dependent/pending/child tickets mentioned in comments as **ticket keys only** (links belong in PR body).
20. Other potential errors/threats (nil deref, wrong error handling, resource leaks, authZ gaps,
    partial identity pairs, ambiguous `(T, bool, error)` emit/skip contracts, cross-language
    FF/boolean parity, Dockerfile/`replace` drift for moved modules, silent fail-open/noop
    while a feature is ON, DSL/catalog compile that accepts inputs that never match at
    runtime, asymmetric gates, Stop that waits past the caller deadline).
21. Two variables in the same flow do not store the same value unless needed.
22. Nested if/else/loops simplified where complexity can drop without obscuring intent.
23. Agent suggestions for cleaner design (bucket as Non-Blocking or Question unless clearly wrong).
24. Maximize reuse; no duplicate functions doing the same thing; extract repeated blocks when clearly beneficial.
25. Follow general best practices **and** patterns used by other developers in this repo
    ([reviewer-patterns.md](reviewer-patterns.md)).
26. Race conditions; unnecessary mutexes; missing synchronization where needed — including
    snapshot-then-act TOCTOU on shared maps and revive/double-start after remove/cancel.
    Also flag **over-signaled** concurrency (`atomic.*` / locks) when all call sites are
    sequential or same-goroutine (tests included).
27. Cross-repo impact checked; related PRs mentioned in description when needed.
27b. **Related open-PR cohort** (when this PR owns a cross-cutting gate/drain/interceptor/
     registry, or body/JIRA links siblings): search open PRs for same epic / linked `#` /
     shared keywords; note gaps where a sibling still writes under the new mode and name
     the owning PR (Question / Non-Blocking). Distinct from stacked-base ownership (item 33).
26b. Lifecycle / readiness honesty: drain, pause/resume, stop, health, ready, zero-inflight /
     watcher counts must not report success or clear bookkeeping while work is still live;
     process-death helpers reused for quiesce/drain must be proven equally honest on timeout
     ([bug-security-pass.md](bug-security-pass.md) probes). Confirmed hits are **Blocking**.
26c. Incomplete drain + late exit: if Pause/drain can time out while keeping handles (honest
     count) and Resume/restart skips “already present”, the exit path of that leftover must
     start a replacement (or Resume must wait, or the API must forbid Resume after failed
     Pause with tests). Gap = work stays dark until process restart → **Blocking**.
26d. Cancel-signal fidelity: when cancel drives cleanup/replacement, detect cancel in a way
     that matches **production** (often `ctx.Err()` / child ctx; production may return **nil**
     on cancel — e.g. controller-runtime `mgr.Start`). Branching only on
     `errors.Is(err, context.Canceled)` while prod can return nil → **Blocking**. Late-exit
     tests whose mocks return Canceled when prod returns nil → **Blocking** test gap.
26e. Silent fail-open: resolve/`GetService` error → noop while feature/config is ON →
     **Blocking** ([high-signal-probes.md](high-signal-probes.md) §H).
26f. Asymmetric gate / background writers: block one mutate path in state S but sibling
     create/update or in-process engines still write → **Blocking** / **Question**
     ([high-signal-probes.md](high-signal-probes.md) §§J–K).

## Tests

28. Tests cover new/changed scenarios and behaviors (happy path + meaningful **failure/edge** cases).
28b. New or changed lifecycle / readiness APIs include hang/timeout coverage and an
     interleaving remove-or-cancel-during-restart case (or N/A with evidence). When the
     restart path has skip-if-present, also require a late-exit-after-resume (replacement
     started) case — e.g. `TestResume_AfterPauseTimeout_WhenWatcherExits_VerifyReplacementStarted`.
     Mocks must match production exit errors (including **nil** on cancel). Missing these on a
     triggered diff is a **Blocking** critical test gap.
28c. Implementation failure matrix when new APIs/providers land: handler error unchanged +
     correct side effects; skip predicates → 0 side effects; sink/4xx → failure counter + log
     fields; init/registration/seal failures; prefer behavior under a **blocking fake** (counts
     while running) over asserting wrapper concrete types; timeout tests **release blocked
     callbacks**. Missing matrix for a §A-critical path → **Blocking**; otherwise Non-Blocking.
     Details: [implementation-pass.md](implementation-pass.md) §C.
28d. Policy/gate coverage is **exhaustive vs the live registry** (or equivalent registration),
     not a subset / name-prefix heuristic; maps checked only against the allow-list are docs.
     Assert **only real** production constraints; drop over-constrained order/setup tests.
     Safety-critical silent-miss gaps → **Blocking**; otherwise Non-Blocking.
28e. Test authenticity: assert on the **registered** instance (not a second clone); do not
     only re-test framework manager behavior; exclusion reasons must match callee truth;
     DSL/compiler negative tests lock silent-miscompile cases ([high-signal-probes.md](high-signal-probes.md) §§I,P).
28f. Changed-line coverage considered ([evidence-depth.md](evidence-depth.md) §D): uncovered
     production lines from the diff have a missing-test case or a stated reason; ledger
     records build/test/CI that actually ran.
29. Changed functions aim for cyclomatic complexity **≤ 10** (flag higher).
30. Tests themselves are correct (right helpers, assertions, no dead asserts); names/tables
    match repo testing guides; tests co-located with code.

## Documentation

31. Follows established practices from codebase / Developer Guide / README.
32. In-repo docs updated when behavior/config/API changes require it; docs stay consistent with the PR.

## General

33. Stacked GitHub PRs: review with full stack context.
33b. Related open-PR cohort scan completed when triggered (item 27b) — or N/A with evidence.
34. Any other high-confidence issue the agent finds.

## Bucket hints

| Symptom | Typical bucket |
|---------|----------------|
| Wrong behavior / crash / data loss | Blocking |
| Security vulnerability | Blocking |
| Missing JIRA / invalid JIRA / false claim / missing Test Summary | Blocking |
| Undisclosed side effect or missing prerequisite PR | Blocking |
| False ready/drained/zero; TOCTOU revive; dishonest timeout on lifecycle APIs | Blocking |
| Leftover after pause timeout + resume skip; no replacement on late exit | Blocking |
| Cancel path uses error-only Is(Canceled) while prod returns nil; mock/prod cancel skew | Blocking |
| Lifecycle API without hang/timeout + interleave-restart / late-exit-after-resume tests | Blocking |
| Unrelated go.mod / go.sum / lockfile drift (ticket does not own a dep change) | Blocking |
| Clear §A failure-path defect (partial input accepted, collapsed error codes, seal/Start-Stop bug, ambiguous emit/skip, count under-count) | Blocking |
| Silent fail-open / noop while feature ON; DSL silent miscompile; asymmetric gate; Stop hangs past deadline | Blocking |
| Missing failure-matrix / behavior test for a §A-critical path | Blocking |
| Unused code / wrong-layer registration / reuse miss without follow-up note | Non-Blocking |
| Complexity / inefficiency / weak tests (non-critical) | Non-Blocking |
| Safety-critical gate/list with partial / non-registry coverage | Blocking |
| Wrong mechanism rationale repeated across comments/tests/README/PR body | Non-Blocking (Blocking if it drives wrong follow-ons) |
| Author-introduced blank-line / import-only / comment-noise hunks (collapsed) | Nit (Non-Blocking if widespread) |
| Import order / tiny style / line-length on added lines (repo convention) | Nit |
| Over-signaled atomic/lock with no real concurrency | Nit |
| Over-constrained test assert (nothing in prod requires it) | Nit / Non-Blocking |
| "Why this approach?" / gate blast-radius / sibling-PR ownership | Question |

## Process / noise / surfaces

35. Draft/WIP handled (asked user or labeled in intro).
36. Checkout mode recorded (`existing` / `gh-pr-checkout` / `fresh-clone` / `no-clone`).
37. Anti-noise rules applied (no drive-by comments on generated/vendor/CI format)
     **and** diff-hygiene pass: flag author-introduced blank-line / import-only / comment noise
     as one collapsed Nit or Non-Blocking; **Blocking** for unrelated `go.mod`/`go.sum`/lockfile
     drift unless the ticket owns a dep change ([anti-noise.md](anti-noise.md)).
38. PR size/scope heuristic applied when large or mixed.
39. Special surfaces checked when APIs/protos/OpenAPI/migrations/flags/Helm/auth touched.
39b. Proto/IDL/OpenAPI changes: [generated-artifacts.md](generated-artifacts.md) policy classified
     (generate-on-build vs commit-generated) before any "missing stubs" finding; local compile
     without regen is not evidence of a PR bug.
40. Iteration 2+: delta table completed before new findings.
41. JIRA link is a real browse URL containing the same issue key.
42. Platform is GitHub (skill does not cover Gerrit publish).

43. GitHub comment fences use human voice ([comment-voice.md](comment-voice.md)) **and** `~/skills/writing-skill/SKILL.md` — prose plus italic `*Suggestion:*` for Blocking / Non-Blocking / Nit; no bold Issue/Description/Suggestion sandwich in the paste body.
44. Description claims about metrics/logs/Helm/behavior verified against the diff.
45. Exported/public API docs are adequate; no forbidden pre-`package` package comments when Go style forbids them.
46. Logging levels appropriate for kill-switch / expected skip paths; correlation IDs on async failure logs when required by repo rules.
47. Test names and table-driven style match repo testing guides when present.
48. Overall iteration summary comment drafted when useful (local run limits, open non-line items).
49. Decision challenge + rationale/mechanism truth + registry-test honesty run when triggered
    ([implementation-pass.md](implementation-pass.md) §§F–G / §C); related open-PR cohort when
    triggered (item 27b). Mark N/A with evidence when not triggered.
50. High-signal probes trigger check completed (item 13c) — working table filled or N/A.
51. Evidence/depth sections present in the artifact (change map, scenario matrix or N/A,
    verification ledger, skeptic dropped list) — item 13d.
52. NDB product checks N/A or sections applied listed — item 13e.
53. Findings are diff-introduced (pre-existing called out FYI); uncertain items are Questions;
    every factual claim has `path:line` or command evidence (or labeled Unverified).
54. Release-scope gate applied before any legacy-upgrade / old-data Blocking finding.
