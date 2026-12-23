# Appendix A: Logic checklist

These are prompts, not a form to fill in. Raise only what the diff makes relevant, and only with evidence.

- **Control flow:** early returns that skip cleanup, status updates, or unlocks; inverted conditions and `&&`/`||` mix-ups; off-by-one errors; fallthrough to a default branch that silently does the wrong thing; `continue` that skips error handling.
- **Errors:** errors swallowed (`_ =`, an empty `except`, ignored return values); success returned after a failure; the wrong error wrapped or returned (a shadowed `err`); retriable vs. terminal errors misclassified; user-facing messages that leak internals or don't tell the user what to do; new error codes not mapped where they cross a service or API boundary.
- **State and side effects:** order of operations (an external call before persisting intent? a DB write before validation?); idempotency when tasks or requests are retried; resources left behind after a partial failure; state transitions that skip or repeat states; transaction boundaries.
- **Values:** nil or None; an empty string vs. an absent value; zero values of new fields on old data; defaults applied in one path but not another; units (bytes vs. MiB, seconds vs. ms); time zones and RFC3339; integer overflow on conversion; case-sensitive comparisons of user input; map iteration order.
- **Concurrency:** shared mutable state on long-lived structs, unsynchronized maps, goroutine or thread leaks on early return, missing cancellation, locks held across I/O, check-then-act races (including across replicas).
- **Compatibility:** proto field numbers and JSON names, persisted enum strings, behavior during a rolling upgrade with old and new versions side by side, the feature-flag-off path, rollback after new data was written.
- **Resources and performance:** cleanup on every path, `defer` inside loops, unbounded lists without pagination, N+1 remote calls, retries without backoff or limits.
- **Security:** validation at trust boundaries; authorization on new endpoints and actions; injection (SQL, shell, path, template); secrets or PII in logs, errors, or events.
- **Observability:** logs carry entity and correlation IDs at the right level, errors aren't both logged and returned, asynchronous failures produce a signal someone will see.
