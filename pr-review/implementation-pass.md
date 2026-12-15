# Implementation pass (mandatory)

Run this **after** the Bugbot/Security pass (Step 6.2) and **before** anti-noise
finalization. Bugbot-clean is **not** enough.

**Goal:** catch what the existing checklist and Bugbot/Security passes often miss —
reachable **failure paths**, **partial inputs**, **silent no-ops**, **dishonest signals**,
**dead/unused pieces**, **easy inefficiencies**, **tests that do not prove behavior**,
**policy/gate decisions** whose stated reasons do not match blast radius, **rationale that
does not match the real mechanism**, and **sibling open-PR gaps** on the same surface.

Record in the intro: `Implementation: in-place agent pass`.

**After this file:** run [high-signal-probes.md](high-signal-probes.md) (IF→THEN drills), then
[evidence-depth.md](evidence-depth.md) (change map, scenario matrix, ledger, skeptic), then
[ndb-product-checks.md](ndb-product-checks.md) when airavata triggers match.

---

## How this fits the rest of the skill (do not duplicate)

| Already covered elsewhere | This pass adds |
|---------------------------|----------------|
| Crash/nil/race/security ([bug-security-pass.md](bug-security-pass.md)) | Failure **contracts**: wrong error code, accept half-set input, ambiguous emit/skip |
| Lifecycle honesty / TOCTOU / cancel fidelity (same file) | Broader count under-counts (queue / post-work still live); Start/Stop/seal idempotency outside pause/resume |
| Checklist items 15–16, 20–24 (unused, inefficiency, reuse — often skimmed) | Forced per-symbol scan: unread fields, register-but-never-resolve, wrong-layer DI |
| Checklist 28 / 28b lifecycle tests | Failure **matrix** + behavior-under-fake (not type asserts); timeout cleanup |
| Description vs diff (Step 6.1) | Metric/accessor ownership across PRs; cross-language FF/boolean parity |
| Anti-noise blank/import churn | Comment **quality**: contract vs callers; repeated rationale novels |
| Description vs diff / style nits | **Mechanism map** before trusting comments; decision blast-radius; exhaustive registry tests; sync over/under-signaling; related open-PR cohort |

If a finding is purely lifecycle honesty already flagged in Bugbot → **do not double-count**.
Fold once with the stronger bucket.

---

## Holistic loop (every changed executable symbol)

For **every** non-generated changed function / method / handler / provider hook:

```text
1. Happy path     — what does success look like?
2. Boundary fan   — nil, empty, partial pair, invalid UUID/format, wrong type,
                    already-started/stopped, sealed, timeout, cancel, missing dep,
                    cross-language config value
3. Outcome        — reject / degrade honestly / silently succeed / wrong error code?
4. Signal honesty — do counts, readiness, metrics, or logs still tell the truth on (3)?
5. Test proof     — would a test catch (3)/(4)? New reachable branch without coverage?
                    Exhaustive vs live registry? Assert only real constraints?
6. Waste / reuse  — unused, duplicated, registered-but-unread, exists elsewhere in-repo?
7. Context        — read one level of callers/callees when the hunk cannot answer 1–6
8. Decision       — new gates/lists/modes: reason vs callee vs caller blast radius (§F)
9. Rationale      — comments/PR claims vs real mechanism map — not cite-only (§G)
10. Sync fidelity — missing sync OR over-signaled concurrency (atomic/lock with no races)
```

If the diff is pure docs/YAML-comments with no executable change → mark
`Implementation pass: N/A (non-code)` and stop.

Working table (then fold into the artifact):

```markdown
| Severity | Location | Finding |
|----------|----------|---------|
| HIGH | path/file.go:42 | … |
```

If empty after a real pass: `Implementation-equivalent: no issues found`.

---

## A. Failure cases and edge contracts (prefer Blocking when clear)

| Probe | What to look for | Typical bucket |
|-------|------------------|----------------|
| Partial pair / half-set input | Optional A+B with only one set; ID that must be UUID but is not validated | **Blocking** or **Question** if product intent unknown |
| Collapsed error mapping | Distinct failures (bad input vs service error vs missing id) share one error code / Internal | **Blocking** |
| Post-seal / post-freeze mutate | `Add*` / register after `ServerOptions` / seal with no explicit error | **Blocking** |
| Start/Stop / Init idempotency | Second `Start` overwrites ctx without cancelling prior; `Stop` after deadline still waits on old work; re-open after close | **Blocking** + demand `Start→Stop→Start` test |
| Config / catalog validation holes | Required pair empty → blank message; `skip_if` without `equals`; denylist misses nested sensitive segments (`kubeconfig`, `api_key`, …) | **Blocking** |
| Typed vs string bypass | Field is `string` while a `Valid` / enum type exists → typos skip checks | **Blocking** or Non-Blocking if docs-only |
| Ambiguous bool / ok returns | `(T, bool, error)` where `bool` means emit vs skip is undocumented | **Blocking** (contract) |
| Cross-language / cross-service parity | One side accepts `1`/`t` as bool while the other / docs only allow `true`/`false`; dual FF flips undocumented | **Blocking** or **Question** |
| Count / drain under-count | In-flight is 0 while queue, `PostExecute`, finish-job, or similar work can still run | **Blocking** (lifecycle-honesty family) |
| Shallow-copy / shared pointer types | Type holds shared counters/pointers; copy after construct splits state | Non-Blocking (Blocking if easy API misuse) |
| Rewrite / clone incompleteness | Rewrite copies some fields but drops credentials / equivalent | **Blocking** or **Question** |
| Hard-fail vs log-only | Init failure that should abort only logs | **Question** → **Blocking** if silent broken boot |
| Silent fail-open / noop while ON | Resolve/`GetService` error swallowed → noop/empty stand-in while feature/config is enabled | **Blocking** — hard-fail startup when ON; noop only when OFF ([high-signal-probes.md](high-signal-probes.md) §H) |
| DSL/catalog silent miscompile | Required field optional; half-pair omit; lookup key ≠ runtime key; template typos only fail at Build; leaf-only denylist | **Blocking** ([high-signal-probes.md](high-signal-probes.md) §I) |
| Asymmetric gate | Block delete/deregister in state S but create/update still mutates in S | **Blocking** / **Question** ([high-signal-probes.md](high-signal-probes.md) §J) |
| Provider / Dockerfile / replace drift | New module import without `Dockerfile` COPY and `go.mod` `replace` / sibling `go.mod` | **Blocking** |

When pause/drain/resume/counts appear, also apply [bug-security-pass.md](bug-security-pass.md)
lifecycle probes — one finding per defect.

---

## B. Inefficiency, dead code, and reuse (usually Non-Blocking)

Flag when **easy to fix in this PR** and clearly author-introduced:

1. **Unread fields / locals** (order field when `SliceStable` already preserves order; name never read; raw set but unused).
2. **Register-but-never-resolve** config/client in the DI container.
3. **Wrong-layer registration** — shared client/config buried in a leaf provider instead of a shared provider later code can reuse.
4. **Dead helpers / extractors / packages** with no planned caller → drop or one JIRA+TODO for the group (not pasted on every stub).
5. **Duplicate logic** vs an existing in-repo client/provider/helper.
6. **Unbounded fan-out** (goroutine per event/request) without a repo ceiling/`ponytail` note; ask for a bound when volume is unclear (**Question** / Non-Blocking).
7. **Unnecessary mutex** when all callers are sequential init — **Question** or Nit with evidence.
8. **Over-signaled concurrency** — `atomic.*`, channels, or locks in tests/prod when every
   call site is same-goroutine / sequential; prefer a plain type unless a comment justifies
   real or imminent contention → **Nit** (misleading) / **Question** if unclear.
9. **Repeated comment novels** across fields + methods + README — trim to why-only → collapsed **Nit**.
10. **Comments that name callers** instead of the method contract → Nit / Non-Blocking.
11. **Abbreviations across large functions** when repo style forbids them → Nit / Non-Blocking.

Do **not** demand speculative micro-optimizations unrelated to the diff.

---

## C. Tests that prove the implementation

Happy-path-only for new behavior is not enough. Prefer **Blocking** when the missing case
matches §A or lifecycle probes; otherwise **Non-Blocking**.

| Must check | Detail |
|------------|--------|
| Failure matrix | Handler error → caller error unchanged + correct side effects; skip → 0 side effects; sink/4xx → failure counter + log fields |
| Init / provider failures | Registration fail, chain/seal fail, uninitialized PostInitialize, metrics before/after init |
| Behavior not types | Exercise an injected fake under a blocking call; assert counts/side effects — do not settle for `assert.IsType` on a wrapper |
| Timeout tests | On timeout/assert, **release blocked callbacks** so the suite cannot deadlock |
| Wiring / integration | End-to-end claims (identity→audit, provider→RPC) need a wiring-style test when unit-only cannot prove it |
| Naming / tables | Repo naming form; table-driven when ≥3 same-shape cases; testify mocks or one-line fake justification |
| Co-location | Tests next to code; no orphan misnamed test files when a home exists |
| Mock↔prod fidelity | Mocks must return what production returns (including **nil**) |
| Exhaustive registry / surface | When the PR adds allow/deny/exclude/gate lists over a **registered** surface (RPCs, handlers, participants, routes, features): the test must enumerate the **live registry** (or equivalent production registration), not a hand-copied subset or name-prefix heuristic. Prefer: every registered item appears in allow **or** deny-with-reason so a new entry forces an explicit decision. A map checked only against the allow-list (never against services) is documentation, not a test — **Blocking** if the policy is safety-critical, else **Non-Blocking** |
| Real constraints only | Ordering / invariant asserts that nothing in production requires make later refactors harder — drop them (**Nit** / Non-Blocking). Keep only constraints a provider/framework check actually enforces |
| Duplicate literal tests | Tests that only re-assert a slice/map literal already covered by a stronger registry test — suggest dropping (**Nit**) |
| Assert registered instance | Building a second object and asserting on it (not what `Register*` stored) → Non-Blocking fix ([high-signal-probes.md](high-signal-probes.md) §P) |
| Framework re-test | Service test that only re-proves manager/framework behavior already covered upstream → Nit drop/slim |
| Exclusion reason vs callee | Reason strings (“not a get/list”, “side-effecting”) that contradict the handler → rewrite from callee truth (§F) |

---

## D. Error context and observability

- Wrap errors with **which** component failed.
- Intentional skip / kill-switch → DEBUG (or rate-limit), not WARN/ERROR spam.
- Async failure logs carry correlation / delivery id when the event has one.
- Do not log `Authorization` / secrets at DEBUG via dumping headers.
- Metric bucket boundaries: timeouts landing in `+Inf` vs the documented bucket → Nit / Non-Blocking.

---

## E. Severity cheat sheet

| Finding class | Bucket |
|---------------|--------|
| Clear wrong behavior, dishonest signal, security-adjacent bad input, ambiguous emit/skip | **Blocking** |
| Missing test for a §A / lifecycle failure branch that can ship silent wrongness | **Blocking** |
| Safety-critical gate/list with only partial / non-registry coverage (silent miss on new entries) | **Blocking** |
| Dead code, wrong-layer registration, reuse miss, unbounded fan-out without ceiling note, weak-but-present tests | **Non-Blocking** |
| Wrong or ambiguous rationale repeated across comments/tests/README/PR body (after mechanism map) | **Non-Blocking** (Blocking if it will drive wrong follow-on edits) |
| Verbose comments, naming, import group, line-length vs repo style, `errors.New` vs `fmt.Errorf`, const for literals, over-signaled atomics | **Nit** |
| Mutex/atomic necessity, hard-fail vs log, product intent on gates/optional fields, sibling-PR ownership of a gap | **Question** |

Unsure defect → **Question**. Unsure Blocking vs Non-Blocking → **Non-Blocking**, except
clear §A hits and lifecycle/module-drift rules in the main skill.

---

## F. Decision challenge (gates, lists, modes — not domain-specific)

Trigger when the PR **adds or expands** restrictive or permissive policy: allow/deny/exclude
lists, default-deny admission, feature kill-switches, “block/skip during mode X”, protected
vs unprotected surfaces, or similar gates. Keep the probe **general** — do not special-case
one subsystem.

For **each** new or changed decision:

```text
1. Stated reason — what does the comment/map/PR body claim is unsafe or required?
2. Callee truth  — does the production path actually do that unsafe thing?
                 Read the real implementation (and surrounding lifecycle), not only the
                 reason string or the hunk the author pointed at.
3. Blast radius  — who still runs while the gate is on? Trace callers one level out
                 (same service + known sibling components / open related PRs).
4. Fit           — does blocking/allowing protect the invariant, or mainly break live callers?
5. Ask or fix    — product/design-owned → Question with blast radius + two options
                 (relax vs keep and rewrite the reason). Clearly false reason →
                 Non-Blocking/Blocking on the rationale. Undisclosed caller breakage →
                 Blocking or Question.
```

Do **not** rubber-stamp a gate because a label sounds dangerous. Demand that the reason
explain why the action is unsafe **for the invariant this PR claims to protect**.

---

## G. Rationale / mechanism truth (holistic — not cite-only)

Trigger when new/changed comments, exclusion reasons, README lines, or PR-description claims
assert **why** a mechanism works (“because field/order/stage…”, “so that X is not Y…”,
“defaults to Z…”).

**Do not** open only the cited `file:line` and stop. Build a **mechanism map** first:

```text
1. Name the claim     — one sentence: what mechanism is supposed to enforce the outcome?
2. Map the mechanism  — owning framework / provider / stage / registry / config wiring;
                       init → register → seal → runtime; producers and consumers;
                       prefer in-repo contracts over the PR narrative.
3. Judge the claim    — only after (2): does the comment/PR/test reason match reality?
4. Fan out            — same wrong or ambiguous phrase in config, tests, README, PR body
                       → one finding listing every site.
5. Ambiguity          — wording a careful reader can parse as the wrong noun
                       (env name vs value; order vs stage wrap; catalog membership vs
                       interceptor position; etc.).
```

Wrong mechanism repeated → usually **Non-Blocking** (fix wording everywhere + align tests).
Ambiguous wording → **Nit** / Non-Blocking. Claim that will cause incorrect follow-on
implementation → prefer **Blocking** or a sharp **Question**.

---

## H–S. High-signal probes (do not skip)

After §§A–G, run every applicable drill in
[high-signal-probes.md](high-signal-probes.md):

- **H** silent fail-open / noop while feature ON  
- **I** compiler/DSL silent miscompile  
- **J** asymmetric gate blast radius  
- **K** background-writer inventory for quiesce/pause/drain  
- **L–S** partial identity, sealed chains, import-path trap, Helm/async wording, test
  authenticity, Stop-past-deadline, domain ownership, redundant copies  

Fill that file’s working table before anti-noise finalization.

See also: [reviewer-patterns.md](reviewer-patterns.md), [bug-security-pass.md](bug-security-pass.md),
[checklist.md](checklist.md), [high-signal-probes.md](high-signal-probes.md).
