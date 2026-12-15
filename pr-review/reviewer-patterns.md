# Review smells (holistic checklist companion)

Use this as a **smell catalog** while running Step 6 — especially the mandatory
[implementation-pass.md](implementation-pass.md). Verify claims against the diff, cite repo
style docs, ask sharp questions, and prefer concrete fixes.

Do **not** treat Bugbot-clean as enough. Prefer high-confidence findings; fold duplicates
with Bugbot/lifecycle into one comment.

---

## Description vs reality (often Blocking)

- Proto-only PR with no `*.pb.go` in the file list — **not** automatically a false claim.
  Classify generate-on-build vs commit-generated first ([generated-artifacts.md](generated-artifacts.md)).
- Metrics, logs, Helm, or behavior claimed in the PR body but missing or different in the diff.
- "No config change" while templates/values moved.
- Test Summary that defers everything to another PR while this PR already has tests.
- Log-level promises ("no per-retry logs", "single ERROR") that the shared client violates.
- PR title/body JIRA key wrong vs the ticket that owns the change.
- Accessors / metrics introduced here but registered elsewhere — say so in the description
  or register them here so e2e via Prometheus is reproducible.

## Correctness and design

- Null/empty/**partial**/invalid input at boundaries (both fields required; UUID parse).
- Distinct failures must not share one error code (bad id vs service error → different AppErrors).
- Async accepted vs completed wording (audit messages, user-facing text).
- Interfaces defined at the **consumer** in Go, not a standalone `implements` package.
- Dead fields/registrations/extractors nothing reads — drop or one JIRA+TODO for the group.
- Silent failure modes (sealed chain dropping interceptors; missing identity → audits skipped;
  post-seal `Add*` that does not error).
- **Silent fail-open:** `GetService`/resolve error → noop while the feature is ON — callers
  think the real component is running → **Blocking** ([high-signal-probes.md](high-signal-probes.md) §H).
- **DSL/catalog silent miscompile:** required field optional; `skip_if` without `equals`;
  method key missing leading `/`; template typo only fails at Build; denylist leaf-only;
  raw error text in templates → **Blocking** ([high-signal-probes.md](high-signal-probes.md) §I).
- **Asymmetric gates:** block deregister/delete in state S but create/update still mutates →
  close the hole or document it ([high-signal-probes.md](high-signal-probes.md) §J).
- **Background-writer inventory** on quiesce/pause/drain: Ergon-like tasks, monitor/onboard
  loops, sibling ACTIVE writers, related open PRs ([high-signal-probes.md](high-signal-probes.md) §K).
- Provider/init ordering traps; document them when subtle (earlier provider before later
  catalog checks; do not register audited handlers too late in PostInitialize). Assert only
  **real** order constraints (drop `NDBServer` before `Quiesce` when nothing requires it).
- Race on fields written in `Initialize` and read from metrics/other goroutines → prefer
  `atomic.Pointer` or locking with a short comment on why.
- Mutexes / atomics are **bidirectional**: ask whether they are essential (sequential provider
  init? same test goroutine?). Prefer a plain type when there is no concurrency; `atomic.*`
  that only *suggests* races is a Nit. When a lock/atomic is kept, require a short comment on
  the contending paths.
- Unbounded goroutines: mark ceilings / ponytail notes; ask for a pool/semaphore when unclear.
- **Decision challenge:** new allow/deny/exclude/gate/mode lists — stated reason vs real callee
  vs caller blast radius; do not accept a scary label as proof the gate protects the invariant
  ([implementation-pass.md](implementation-pass.md) §F).
- **Rationale / mechanism truth:** build a holistic mechanism map (framework, providers, stages,
  registration, seal, runtime) before trusting a comment or PR claim; do not stop at the cited
  lines; fan out the same wrong/ambiguous reason across files ([implementation-pass.md](implementation-pass.md) §G).
- Lifecycle: Start/Stop idempotency when introducing background workers (`Start→Stop→Start` test).
- Stop/drain: after cancel, do not `Wait` past the caller deadline if work ignores cancel.
- Snapshot under lock → act outside lock: require a re-check or generation/token; otherwise
  **Blocking** TOCTOU (revive, double-start, use-after-remove).
- Readiness / drain / pause / watcher-or-inflight counts: timeout must fail or keep the signal
  truthful; clearing bookkeeping before work exits is **Blocking**. Same for counters that
  ignore queued / post-execute / finish work still pending.
- Reusing process-shutdown cleanup for quiesce/drain/health: demand proof the caller still gets
  an honest signal; different honesty requirements → split helpers.
- Incomplete drain + Resume skip-if-present: if timeout keeps the handle (honest) and Resume
  skips because it is still present, ask what happens when that leftover finally exits — no
  replacement ⇒ work stays dark ⇒ **Blocking**.
- Register shared clients/configs in the **shared** provider so later providers reuse them —
  do not bury reusable registration inside a leaf provider.
- Feature B needs interceptor A (identity before audit): default wire must include A.
- Wrap provider errors with which provider failed.
- Dockerfile `COPY` + `go.mod` `replace` for every consumer when shared packages move.
- Cross-service / cross-language FF and boolean parsing must match docs and the other side.
- Ambiguous `(T, bool, error)` / `ok` contracts — name emit vs skip in the godoc.
- Prefer typed enums over plain `string` when `Valid` exists.
- Types that embed shared pointers: document **must not copy** after construction.
- Domain ownership: ask before Blocking when service A encodes lifecycle owned by service B.

## Diff hygiene (author-introduced noise)

- Scan for hunks that are **only** blank-line churn, import blank/grouping with no package
  change, comment reflow/duplication, or drive-by renames outside the ticket.
- Emit **one** collapsed Nit (or Non-Blocking if widespread / obscures logic).
- Do **not** confuse this with CI/`gofumpt` on an already-semantic hunk (silence those).
- Unrelated `go.mod`/`go.sum` drift → **Blocking** ([anti-noise.md](anti-noise.md)).
- Full pass: [anti-noise.md](anti-noise.md) “Flag when the PR introduces noise”.

## Logging and observability

- WARN on intentional kill-switch / expected no-identity paths → prefer DEBUG or rate-limit.
- Duplicate ERROR from layered clients; fix description or downgrade client-side log.
- Correlation / request IDs / delivery ids on async failure logs.
- Sensitive headers in debug logs (`Authorization` via dumping `req.Header`).
- Document when “delivered” counters mean “HTTP accepted” not “persisted downstream”.

## Tests

- Names: `TestType_Method_Scenario_ExpectedResult` when the repo requires it.
- Table-driven when many cases share shape; testify assertions where that is the norm.
- Hand-rolled fakes need a one-line justification if mocks are the default.
- Tests sit next to the code they cover; merge orphan misnamed test files into the real home.
- Integration tests for wiring claims (identity before audit, quiesce still audited, wire→RPC).
- Failure matrix: handler error unchanged + failure body; skip → 0 posts; 4xx → Failed + log.
- Provider PostInitialize: registration fail, chain/seal fail, success with catalog, metrics.
- Prefer **behavior** under a blocking fake (count 1 while running, 0 after) over asserting
  wrapper concrete types.
- Timeout/assert paths must release blocked callbacks so the suite cannot hang.
- Hang/timeout honesty + remove-during-restart + late-exit-after-resume when lifecycle APIs
  change ([bug-security-pass.md](bug-security-pass.md)).
- Ask for live/dev evidence when unit tests cannot prove delivery / interceptor order.
- **Exhaustive registry coverage:** policy/gate tests must walk the live registration surface,
  not a hand-copied subset or name-prefix heuristic; every entry should force allow **or**
  deny-with-reason. Maps checked only against the allow-list are docs, not tests.
- **Real constraints only:** do not assert ordering/setup nothing in production requires.
- Drop tests that only re-assert a literal already protected by a stronger registry test.
- Assert on the **registered** instance, not a second object built after `Register*`.
- Do not re-test framework manager behavior already covered upstream — keep service-specific
  asserts only.
- Compiler/DSL: negative tests for each silent-miscompile class (missing required, bad key
  form, undeclared template field, half `skip_if`).

## Docs and exported API

- Public constructors/params need real docs (what each param does), not filler.
- No `// Package foo` between copyright and `package` when `go-style` forbids it — put docs
  on the type (below imports).
- Incomplete sentences in comments → fix or delete.
- Naming by implementation language → prefer the service's real name.
- Comments state **contract / why**, not “who calls this”; avoid repeating the same rationale
  across every field + README.
- One TODO + ticket for a group of stubs; do not paste the same TODO on every method.
- Document unset-vs-empty template rendering and denylist limits (name-only, not values).

## Style (usually Nit / Non-Blocking)

- Import grouping (stdlib / third-party / local). **Trap:** module paths with **no dot**
  (e.g. `nutanix/ndb/...`) look like stdlib to `gofumpt` — use aliases so they stay in the
  third-party/local group ([high-signal-probes.md](high-signal-probes.md) §N).
- File names `snake_case`; descriptive names across large functions (no abbreviation sprawl).
- `errors.New` vs unnecessary `fmt.Errorf`; constants instead of repeated string literals.
- Complexity notes can be Non-Blocking when still readable (flat switches).
- Helpers at end of Java test files; keep tests grouped.
- **Line length / wrap:** after loading repo style (`go-style.mdc` or equivalent), scan **lines
  this PR adds** for wrap violations (Go often ~100 columns). One collapsed Nit listing every
  offender with a cite to the style doc — do not nit one line and ignore the rest of the diff.
- Redundant caller copy when the callee already clones; prefer `slices.Concat` over nested
  `append` for joining allow-list sections; split large allow-lists by entity.

## Docs accuracy (beyond filler)

- Comments/README/exclusion reasons must survive a **mechanism map**, not a cite-only glance.
- Ambiguous defaults (“empty X defaults to Y”) — name vs value must be unambiguous.
- Same wrong reason in config + test + PR description → one finding, all sites.
- Human-readable contract/why — drop agent-oriented phrasing and closed-ticket noise in
  config comments unless the ticket is an actionable follow-up.
- MUST-read pointers when adding a gRPC/RPC (quiesce allow-list / catalog) so authors cannot
  skip the checklist.
- Deferred gaps: one ticket + one full write-up; other sites get a short pointer.

## Cross-cutting

- Reuse shared clients/providers instead of building duplicates.
- Cross-service wording consistency when mirroring another service.
- Stack / related PR ownership when the fix belongs elsewhere.
- **Related open-PR cohort:** when this PR owns a cross-cutting gate/drain/interceptor/registry,
  search open PRs (same epic / linked # / shared keywords) for background writers or sibling
  components that still mutate under the new mode — Question/Non-Blocking naming the owner PR.
- Helm `optional` flags: ask why when the companion code assumes the key exists.

## Also see

- [implementation-pass.md](implementation-pass.md)
- [comment-voice.md](comment-voice.md)
- [anti-noise.md](anti-noise.md)
- [special-surfaces.md](special-surfaces.md)
- [checkout.md](checkout.md)
