# Appendix D: Tests and coverage

**Inventory.** For each added or changed test, state in one line the behavior it asserts and map it to scenario numbers. A test that asserts nothing meaningful (only "no error", or only "the mock was called") is a finding.

**Changed lines.** Hunk headers in `git diff -U0 <baseRefOid>...<headRefOid> -- <path>` give `+start,count` for the new side; added lines are `start` through `start+count-1`. Ignore blank, comment-only, and bracket-only lines.

**Go coverage**, from the module root:

```bash
CGO_ENABLED=0 go test -count=1 -coverprofile=/tmp/pr-<N>.cov ./path/to/pkg/...
rg '<changed-file-name>\.go:' /tmp/pr-<N>.cov | rg ' 0$'   # blocks never executed
```

Profile lines read `module/path/file.go:startLine.col,endLine.col statements count`. A changed line is uncovered when it falls only in blocks whose count is `0`. The module path comes from `go.mod` (e.g. `db_lcm_service/...` maps to `services/db_lcm_service/...`). If other packages' tests exercise the changed code, add `-coverpkg=<changed pkgs>`. Per-function view: `go tool cover -func=/tmp/pr-<N>.cov | rg '<file>'`.

**Python coverage:** the `Missing` column of `--cov-report=term-missing` lists uncovered lines and untaken branches (`12->15`). **Java:** the JaCoCo report under `<module>/target/site/jacoco/` when configured. **TS/JS:** Jest or Vitest `--coverage`.

**Interpreting coverage:**

- Report "x% of n changed executable lines". The target is 100% of changed executable production lines; tests, mocks, generated, and vendored code are excluded.
- For every uncovered line, give the test case that would cover it or the reason the gap is acceptable (an unreachable defensive branch, a log-only line, wiring in `main`). Never round a gap away.
- A changed package that wasn't run, or has no tests, is a gap. Say so explicitly.
- Line coverage is necessary but not sufficient: both outcomes of every new condition should be exercised, and assertions should fail if the line were wrong.

**Mutation testing**, only if already installed: `gremlins unleash --diff <base>` for Go, `mutmut run --paths-to-mutate <files>` for Python. Surviving mutants on changed lines mean weak assertions.

**Quality** (Kent Beck's Test Desiderata, short form): behavioral (asserts outputs, state, and specific errors, not just that a mock was called); structure-insensitive (mocks only at real boundaries); specific and readable (one scenario per test, NDB names `Test<Type>_<Method>_<Scenario>_<Expected>`, got-vs-want messages); deterministic and isolated (no sleeps, real clocks, network, or shared mutable fixtures; safe under `-race`); writable (table-driven when cases share a shape, helpers call `t.Helper()`); predictive (a bug fix has a regression test that fails before the fix).

**Missing tests:** concrete cases, each with a name and its arrange/act/assert in one line, mapped to scenario numbers. Prefer adding rows to existing table tests over new test functions.

**Test plan:** unit coverage required by the scenario matrix; integration and contract checks for cross-service calls, proto and API compatibility, and migrations against existing data; end-to-end or manual steps a reviewer can run, including one negative case and, for persisted state, an upgrade from the previous version; regression scope for features sharing the changed code.
