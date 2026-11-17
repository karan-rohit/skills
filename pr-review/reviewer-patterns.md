# Reviewer patterns (vbhw-style + general)

Behave like a careful senior reviewer: verify claims against the diff, cite repo style docs, ask sharp questions, and prefer concrete fixes.

## Description vs reality (often Blocking)

- Metrics, logs, Helm, or behavior claimed in the PR body but missing or different in the diff.
- "No config change" while templates/values moved.
- Test Summary that defers everything to another PR while this PR already has tests.
- Log-level promises ("no per-retry logs", "single ERROR") that the shared client violates.

## Correctness and design

- Null/empty/invalid input at boundaries.
- Async accepted vs completed wording (audit messages, user-facing text).
- Interfaces defined at the **consumer** in Go, not a standalone `implements` package.
- Dead fields/registrations nothing reads.
- Silent failure modes (e.g. sealed chain dropping interceptors; missing identity → audits skipped).
- Provider/init ordering traps; document them when subtle.
- Race on fields written in `Initialize` and read from metrics/other goroutines → prefer `atomic.Pointer` or locking with a short comment on why.
- Mutexes: ask whether they are essential; require a comment that states the contending paths.
- Unbounded goroutines: mark ceilings / ponytail notes when repo rules ask for them.
- Lifecycle: Start/Stop idempotency when introducing background workers.

## Logging and observability

- WARN on intentional kill-switch / expected no-identity paths → prefer DEBUG or rate-limit.
- Duplicate ERROR from layered clients.
- Correlation / request IDs on async delivery logs.
- Sensitive headers in debug logs (`Authorization`).

## Tests

- Names match repo convention when documented (`TestType_Method_Scenario_ExpectedResult`).
- Table-driven tests when many cases share shape; testify assertions where that is the norm.
- Hand-rolled fakes need a one-line justification if mocks are the default.
- Tests sit next to the code they cover when the repo says so.
- Integration tests for wiring claims (identity before audit, quiesce still audited, etc.).
- Ask for live/dev evidence when unit tests cannot prove delivery.

## Docs and exported API

- Public constructors/params need real docs, not LLM-ish filler.
- No `// Package foo` between copyright and `package` when `go-style` forbids it — put docs on the type.
- Incomplete sentences in comments → fix or delete.
- Naming by implementation language (`ndbjava`) → prefer the service's real name.

## Style (usually Nit / Non-Blocking)

- Import grouping (stdlib / third-party / local), including `nutanix/...` mistaken for stdlib.
- Abbreviated names across large functions.
- `errors.New` vs unnecessary `fmt.Errorf`.
- Complexity notes can be Non-Blocking when still readable.

## Cross-cutting

- Dockerfile / `go.mod` COPY and replace lines for every consumer when shared packages move.
- Reuse shared clients/providers instead of building duplicates.
- Cross-service wording consistency when mirroring another service.
- Stack / related PR ownership when the fix belongs elsewhere.

## Also see

- [comment-voice.md](comment-voice.md)
- [anti-noise.md](anti-noise.md)
- [special-surfaces.md](special-surfaces.md)
- [checkout.md](checkout.md)
