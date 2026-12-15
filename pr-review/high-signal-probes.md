# High-signal probes (mandatory — cheap-model drills)

Run this **after** [implementation-pass.md](implementation-pass.md) and
[bug-security-pass.md](bug-security-pass.md). These probes close gaps that checklist
skimming routinely misses. They are written as **IF → THEN** tables so a weak model can
execute them without inventing judgment.

**Rules for the model**

1. For every probe whose **Trigger** matches the diff, fill the answer row. Do not skip.  
2. Prefer **Blocking** when the probe says Blocking and the defect is clear.  
3. Prefer **Question** when product/design intent is unclear.  
4. Prefer **one** finding per defect; fold duplicates with Bugbot/lifecycle into that finding.  
5. Never invent people, tickets, or mechanisms. Cite `file:line` evidence.  
6. Do **not** name individual human reviewers in the artifact.

Intro line when any probe ran: `High-signal probes: completed`.  
If no trigger matched: `High-signal probes: N/A (no matching surfaces)`.

Working table (fold into the artifact):

```markdown
| Probe | Triggered? | Evidence | Bucket | Finding one-liner |
|-------|------------|----------|--------|-------------------|
| H1 silent fail-open | Y/N | file:line | Blocking/… | … |
```

---

## H. Silent fail-open / noop fallback

**Trigger:** resolve / lookup / `GetService` / type-assert can fail, and the code returns a
noop, empty, disabled, or “do nothing” stand-in.

| IF | THEN |
|----|------|
| Feature/config says the subsystem is **ON**, and resolve fails | **Hard-fail startup** (return error / panic during init). Silent noop while ON is **Blocking** |
| Feature/config says the subsystem is **OFF** | noop is OK — document that path |
| Error is logged at WARN/ERROR then ignored and work continues as if success | Treat as fail-open → **Blocking** or **Question** if intentional degrade is undocumented |
| Tests only cover the happy resolve path | Add failure-path test: missing dependency while enabled → startup error (**Blocking** test gap when H fires) |

**Cheap check:** search changed files for `noop`, `Noop`, `if err != nil { return`, empty
struct returns after `GetService` / `MustGet` / container lookup. For each hit ask: “If the
feature flag is true, does the caller still believe the real component is running?”

---

## I. Compiler / DSL / catalog silent miscompile

**Trigger:** PR adds or changes a compile/validate path for YAML/JSON catalogs, policies,
templates, field paths, or method-key maps that later run at request time.

For **every** new validation rule and every “accept and store” path:

| IF | THEN |
|----|------|
| A field is **required by design/docs/sibling system** but compile treats it as optional | **Blocking** — reject at compile; add negative test |
| A pair must be complete (`skip_if` needs `field`+`equals`; actor needs name+id) and one half can be omitted | **Blocking** if omit → silent never-match / never-attribute |
| Stored lookup key form ≠ runtime key form (e.g. missing leading `/` on gRPC full method) | **Blocking** — compiles into a rule that never matches → quiet bypass |
| Templates / expressions reference undeclared fields and only fail when executed | **Blocking** — dry-run at compile (`missingkey=error` or equivalent) |
| Denylist / sensitive-name check runs only on the **leaf** segment | **Blocking** or Non-Blocking — must walk **every** path segment; document limits |
| Error/raw exception text is injectable into templates and denylist does not apply | **Blocking** or Question — drop raw message from template data or denylist it |
| `equals` / enum value type is not checked against the field kind | Non-Blocking (Blocking if it can force permanent never-skip / always-skip wrongly) |
| Compile loops a map and error order flaps across CI runs | Non-Blocking — sort keys before compile |
| Dual spellings accepted (proto name and JSON name) with no test | Non-Blocking — pick one spelling; test the rejection of the other |

**Cheap loop (do not skip):**

```text
1. List every input the compiler accepts.
2. For each: can a bad/partial input Compile/Validate successfully?
3. If yes → what happens at runtime? (no-op, always-fail, quiet bypass)
4. Demand a negative test that locks the rejection.
```

---

## J. Asymmetric / incomplete gate blast radius

**Trigger:** PR adds a block/deny/drain on one mutating path (delete, deregister, pause)
for a resource state (DELETING, QUIESCED, paused).

| IF | THEN |
|----|------|
| Path A is blocked in state S, but create/update/attach path B still mutates the same resource in state S | **Blocking** (or Question if product wants the hole) — close B or document intentional exception |
| Gate reason cites “no writers” but a background engine/task still writes | Apply probe **K** |
| Only the happy blocked path is tested | Add a test that create/update during S is rejected (or explicitly allowed with reason) |

**Cheap check:** for each new gate, list sibling write APIs on the same entity (create,
update, attach, restore). Open each; confirm state S is rejected the same way.

---

## K. Background-writer inventory (quiesce / pause / drain / freeze)

**Trigger:** PR claims a mode where control-plane or cluster state must stop changing
(QUIESCED, paused, drained, maintenance, Site-B).

**Forced inventory** (fill every row; “none” needs evidence):

| Writer class | Present in this service / stack? | Stopped / drained / documented gap? |
|--------------|----------------------------------|-------------------------------------|
| Admission / interceptor blocked RPCs | | |
| In-process workers / watchers / SRE loops | | |
| Local task engines (Ergon-like) accepted before mode flip | | |
| Periodic health / onboard / monitor ticks | | |
| Sibling service still ACTIVE that calls into this one | | |
| Related open PR that starts a new writer under this mode | | |

| IF | THEN |
|----|------|
| Inventory finds a writer not stopped and not documented | **Blocking** if this PR owns the drain story; else **Question** naming the owning PR/ticket |
| DrainCheck / ready returns success while a listed writer can still run | **Blocking** (lifecycle honesty) |
| Gap is explicitly deferred | Non-Blocking/Question — one ticket key + README pointer; do not paste the novel in three places |

Also run the related open-PR cohort scan in `SKILL.md` Step 3 when this probe triggers.

---

## L. Partial identity / attribution pairs

**Trigger:** actor, user, or identity is attached to an event, audit, or ACL decision.

| IF | THEN |
|----|------|
| Downstream requires **both** name and UUID (or similar pair) but this PR checks only one field | **Blocking** — match the consumer contract; fix tests that POST partial IDs |
| UUID format is not validated when required | **Blocking** |
| Cross-language boolean / flag parsing differs (`ParseBool` vs `parseBoolean`) | **Blocking** or Question — align with the documented / other-side contract |

---

## M. Wiring prerequisites and sealed chains

**Trigger:** new interceptor, provider, audit/identity, or chain registration.

| IF | THEN |
|----|------|
| Feature B requires interceptor A (identity before audit) but default wire omits A | **Blocking** — default path must work or docs must say “replace provider” |
| `Add*` / register after seal/freeze is a silent no-op | **Blocking** — return error (`ErrChainSealed` or equivalent) + test |
| Shared client built inside a leaf provider | Non-Blocking — move registration to the shared provider |
| New module import without Dockerfile `COPY` + `go.mod` `replace` on every consumer image | **Blocking** |

---

## N. Go module-path import grouping trap

**Trigger:** Go files import local modules whose path has **no dot** (e.g. `nutanix/ndb/...`).

| IF | THEN |
|----|------|
| Formatter/`gofumpt` pulled those imports into the stdlib group | Nit / Non-Blocking — restore stdlib / third-party / local grouping; use explicit aliases so the formatter keeps them out of stdlib |
| Only blank-line regroup with no package change | Prefer [anti-noise.md](anti-noise.md) hygiene Nit, not a second comment |

---

## O. Description / docs / comment honesty extras

| IF | THEN |
|----|------|
| Helm ConfigMap/template rewritten (`toYaml`, new keys) while body says “no config/Helm change” | **Blocking** false claim — describe the rewrite + why; attach `helm template` snippet when possible |
| Audit/user message says work “completed/registered” but RPC only enqueues a task | Non-Blocking — use “requested …” / async wording; match sibling catalogs |
| Comment/README says “empty X defaults to Y” and a careful reader can think X is the value when X is the **name** (or vice versa) | Nit / Non-Blocking — disambiguate noun |
| Comments written for agents (“LLM…”, “unchanged legacy for generators…”) or cite a closed ticket with no action | Nit — rewrite for human contract/why; drop useless ticket refs |
| Same rationale novel repeated on fields + methods + README | Nit — one why; pointer elsewhere for deferred gaps |
| Public ctor/params lack real docs (what each param does) | Non-Blocking |
| `// Package …` sits between copyright and `package` when repo style forbids it | Nit — move docs onto the type below imports |
| Cross-repo OAS/spec must mark fields read-only when this PR validates server-owned fields | Non-Blocking/Question — link the companion PR; do not rely on one side only |

---

## P. Test authenticity (beyond coverage)

| IF | THEN |
|----|------|
| Test builds a **second** participant/object and asserts on that, not on what was registered | Non-Blocking — assert on the registered instance |
| Test only re-proves framework manager behavior already covered upstream | Nit — drop or slim to service-specific behavior |
| Allow/deny test uses name-prefix (`get`/`list`) and skips other RPCs | **Blocking** for safety gates — exhaustive partition vs live registry ([implementation-pass.md](implementation-pass.md) §C) |
| Exclusion reason is a label (“not a get/list”, “side-effecting”) that the handler code contradicts | Non-Blocking / Question — rewrite reason from callee truth ([implementation-pass.md](implementation-pass.md) §F) |
| Order assert (`NDBServer` before `Quiesce`) nothing in production requires | Nit — keep only real constraints |
| Hand-rolled fake with no one-line justification when mocks are the repo default | Nit |
| Timeout/drain test can hang the suite | **Blocking** — release blocked callbacks |
| Happy-path only for new failure/skip/4xx branches on a delivery interceptor | **Blocking** or Non-Blocking per §A criticality — add the matrix |

---

## Q. Lifecycle Stop/drain past deadline

**Trigger:** `Stop` / `Shutdown` / `Drain` cancels work then waits.

| IF | THEN |
|----|------|
| After cancel, code unconditionally `Wait`s with no regard to the caller’s deadline | **Blocking** — on timeout return `ctx.Err()` (or documented error) without hanging forever |
| Second `Start` after `Stop` reopens while old cancelled work can still complete late | **Blocking** — idempotent Start or reject re-open; add `Start→Stop→Start` test |

---

## R. Domain ownership / wrong-layer logic

**Trigger:** service A encodes checks about entity lifecycle owned by service B.

| IF | THEN |
|----|------|
| New check duplicates B’s responsibility without a clear “A writes the row, so A gates the write” reason | **Question** — who owns the invariant? Prefer asking before Blocking |
| Error mapper reuses a teardown/business code for “bad input” and “dependency failed” | **Blocking** — distinct codes ([implementation-pass.md](implementation-pass.md) §A) |

---

## S. Redundant work / readability (usually Nit)

| IF | THEN |
|----|------|
| Caller copies a slice the callee already clones | Nit — drop the copy |
| Flat allow-list will grow across many entities | Nit / Non-Blocking — split per-entity slices + `slices.Concat` (or sections) |
| Nested `append(append(...))` on Go 1.22+ where `slices.Concat` exists | Nit |
| Line length on **added** lines exceeds repo wrap (~100 for Go) | One collapsed Nit listing all offenders |
| `errors.New` vs `fmt.Errorf` with no verbs | Nit |

---

## Cheap-model exit checklist

Before writing findings, confirm:

- [ ] Every triggered probe has a Y/N row in the working table  
- [ ] H/I/J/K/L/M/Q Blocking hits are not downgraded to Nit without evidence  
- [ ] Mechanism-map probes (§G in implementation-pass) ran for any new “why” comment  
- [ ] Related open-PR cohort noted when K triggered  
- [ ] No reviewer personal names appear in the artifact  

Then run [evidence-depth.md](evidence-depth.md) (mandatory), then
[ndb-product-checks.md](ndb-product-checks.md) when airavata triggers match, then anti-noise
finalization and the review artifact.
