# Bug + security pass (subagent or in-place)

Both passes are **mandatory** on every PR review. Prefer Cursor Bugbot / Security Review subagents when the harness provides them. If not, **the agent performs the same review itself** — do not skip, do not stub, do not only write "skipped".

After this file, also run the **Aleksander** pass in
[aleksander-pass.md](aleksander-pass.md) (like Bugbot: find issues), then the
**implementation deep-dive** in [implementation-pass.md](implementation-pass.md) and the
IF→THEN drills in [high-signal-probes.md](high-signal-probes.md) — they cover failure
contracts, silent fail-open, DSL miscompile, asymmetric gates, background-writer inventory,
dead code, reuse, and stricter tests that this Bugbot/Security pass often does not. Do not
double-count the same lifecycle finding across these passes.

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

### Trap: stale generated stubs ≠ product bug

If a local compile fails with `undefined` / `unknown field` on types that normally
come from `protoc` / OpenAPI codegen:

1. Run the [generated-artifacts.md](generated-artifacts.md) decision tree (`git check-ignore`, Makefile regen).  
2. If generate-on-build: regenerate, rebuild, and **discard** the compile failure as a finding.  
3. Do not elevate Bugbot/subagent "missing pb.go" hits without that check — they often ignore gitignore.

Only keep a compile-break finding when stubs are **tracked** and left stale, or when
the failure remains after a correct regen.


## In-place Bugbot-equivalent

Goal: find real defects that would break behavior, data, or tests.

Check at least:

1. Null/nil unchecked dereferences; missing error checks (`err != nil`, exceptions).  
2. Wrong boolean logic; inverted conditions; off-by-one.  
3. Broken control flow (early return missing cleanup; unreachable required path).  
4. Incorrect use of APIs / SDKs vs existing call patterns in the repo.  
5. Concurrency and lifecycle honesty (see probes below). Treat confirmed hits as **Blocking**,
   not Nit / style. Prefer **Question** only when intent is genuinely ambiguous.  
6. Resource leaks (files, connections, goroutines) on success and error paths.  
7. Tests that cannot fail, assert the wrong thing, or call the wrong helper — including missing
   hang/timeout or interleaving cancel/remove-during-restart coverage for new lifecycle APIs.  
8. Behavior that contradicts comments, PR description, or adjacent functions.

### Concurrency / lifecycle probes (mandatory when the diff touches them)

Apply whenever the change adds or alters locks, shared maps, background workers, pause/drain/stop
APIs, readiness/count signals, or teardown that stops pods/processes/connections.

**Holistic loop** (run in order; stop only when every applicable box is answered in the notes).
A triggered lifecycle diff is **not merge-ready** while any applicable box fails — record
**Blocking** (do not soft-pass on green unit tests alone):

```text
1. On timeout / incomplete stop: is the readiness/count signal still truthful?
2. On resume/restart: is membership re-checked (no snapshot TOCTOU / revive)?
3. If resume/restart skips "already present" handles left from a failed/partial drain:
   when that leftover work finally exits, who starts the replacement?
   — auto-replace on exit, explicit wait-then-restart, or documented unsupported path?
4. Cancel-signal fidelity (below): production cancel path vs error-only checks vs mocks.
5. Tests: hang/timeout honesty AND (remove-during-restart OR late-exit-after-resume),
   with mocks that match production exit errors (including nil).
```

| Probe | What to look for | Typical bucket |
|-------|------------------|----------------|
| Snapshot-then-act TOCTOU | Copy IDs/handles under a mutex, unlock, then start/stop/mutate using that copy without re-validating membership or generation | **Blocking** |
| False ready / drained / zero | Clear counters, maps, or handles before the worker exits; timeout logged but API returns success; health/count lies to orchestrators | **Blocking** |
| Shared teardown helper misuse | Same helper used for process-death (best-effort) and for quiesce/drain/readiness (must be honest) without proving timeout semantics match | **Blocking** |
| Revive / double-start | Restart path re-inserts forgotten membership, or starts work after cancel/remove won the race | **Blocking** |
| Incomplete drain + late exit | Pause/drain times out but keeps the handle (honest count); Resume/restart skips because the handle still exists; when the old worker later exits there is **no** replacement start — cluster/work stays dark until process restart | **Blocking** |
| Cancel-signal / mock–prod skew | Branch or cleanup gated only on `errors.Is(err, context.Canceled)` (or similar) while the real callee can return **nil** (or another non-Canceled error) on cancel; or tests mock Canceled when production returns nil — so replacement/cleanup never runs in prod while tests stay green | **Blocking** |
| Missing adversarial tests | New lifecycle/readiness API with only happy-path tests (no hang/timeout, no remove-during-restart **and** no late-exit-after-resume when skip-if-present exists); or late-exit test that only passes because the mock returns Canceled | **Blocking** (critical test gap) |
| Silent fail-open while enabled | Resolve/`GetService` failure → noop/disabled stand-in while the feature/config is ON (callers believe the real component is running) | **Blocking** — see [high-signal-probes.md](high-signal-probes.md) §H |
| Asymmetric gate | New block on delete/deregister/pause in state S, but create/update/attach still mutates the same entity in S | **Blocking** / **Question** — see [high-signal-probes.md](high-signal-probes.md) §J |
| Background writer still live | Drain/ready success while Ergon-like tasks, monitor/onboard loops, or sibling ACTIVE writers can still mutate | **Blocking** (honesty) or **Question** (ownership) — see [high-signal-probes.md](high-signal-probes.md) §K |
| Stop hangs past deadline | Cancel then unconditional `Wait` ignoring caller ctx → Stop can hang forever if work ignores cancel | **Blocking** — see [high-signal-probes.md](high-signal-probes.md) §Q |

Concrete shape for **Incomplete drain + late exit** (seen on SRE Pause/Resume):

- Timeout path: keep handle → count stays non-zero (good).  
- Resume: `if already in active map { skip }` (necessary to avoid double-start).  
- Gap: cancel eventually wins → handle removed on exit → **nobody** calls start again while “should be running”.  
- Fix patterns: on cancel-exit, if still known and not paused, start replacement; or Resume waits out leftovers then starts; or API forbids Resume after failed Pause and tests say so.  
- Test name shape: `…AfterPauseTimeout…WhenWatcherExits…VerifyReplacementStarted` (or equivalent).

### Cancel-signal fidelity (mandatory with pause/drain/cancel + resume)

When the diff cancels a worker/watcher and later branches on “was this a cancel?”:

1. **Find the production callee** (not only the test double): e.g. `mgr.Start(ctx)`, gRPC
   stream, SDK `Run`. Note what it returns when `ctx` is canceled (**nil**, `Canceled`,
   wrapped, EOF, …). Read the real implementation or an in-repo production call site.
2. **Find every gate** that decides cleanup, alert suppression, or replacement:
   `errors.Is(err, context.Canceled)`, `err != nil`, `if err == nil { return }`, etc.
3. **Pass only if** cancel is detected in a way that still works when the callee returns
   production’s value — typically `ctx.Err()` / the child context that was canceled, and/or
   treating nil+canceled ctx as cancel. Error-only `Is(err, Canceled)` with no ctx check is
   **Blocking** when production can return nil on cancel.
4. **Tests must not lie:** a late-exit / cancel test whose mock returns `ctx.Err()` /
   `Canceled` while production returns **nil** is a **Blocking** test gap — align the mock
   (return nil after cancel) or assert via ctx, and keep the replacement/cleanup assertion.

Do **not** mark lifecycle probes Pass because “unit tests are green” if the mock’s error
contract differs from production.

If none of the triggers appear in the diff, record `Concurrency/lifecycle probes: N/A` in notes.

Output table (keep for your notes, then fold into the review artifact):

```markdown
| Severity | Location | Finding |
|----------|----------|---------|
| HIGH | path/file.go:42 | … |
```

If empty: `Bugbot-equivalent: no bugs found`.

Map real bugs → **Blocking** (or **Question** if intent is unclear). False readiness, TOCTOU
revive, and missing hang/interleave tests for new lifecycle APIs are **Blocking** by default.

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
