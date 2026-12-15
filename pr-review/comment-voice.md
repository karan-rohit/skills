# Comment voice (write like a strong human reviewer)

The GitHub-facing text must read as something a teammate would type — not a form filled by a bot.

**Must** also load and apply `~/skills/writing-skill/SKILL.md` to every
GitHub comment fence (editing procedure) before the review artifact is written.
`comment-voice` owns shape and reviewer tone; `writing-skill` owns AI-sounding
prose patterns.

## Hard style rules

1. **Sound human.** Short paragraphs. Natural sentences. "Please…", "I could not find…", "Worth confirming…", "Same issue in…".
2. **Fewer parentheses.** Do not park extra facts in `(…)`. Put them in a following sentence, or drop them.
3. **Flow.** Lead with what you noticed, then why it matters, then end the ask under an italic `*Suggestion:*` subheading (Blocking / Non-Blocking / Nit). Do not open with a stiff bold Issue/Description/Suggestion sandwich.
4. **Code in backticks or fences.** Names like `registerCluster`, `Initialize`, `go-style.mdc` use inline backticks. Multi-line snippets use fenced `go` / `java` / `yaml` blocks.
5. **One concern per comment.** If the same theme repeats, say "same in `file2` and `file3`" once.
6. **Be specific.** Cite the symbol, the PR-description sentence, or the missing test by name.
7. **No commit SHAs** in the ask. No "per policy" or "per checklist item 7". No F#/Q# cross-refs in the GitHub fence (those stay in the report).
8. **Severity tag stays.** Keep `**[Blocking]**` / `**[Non-Blocking]**` / `**[Nit]**` / `**[Question]**` on the first line so publish stays consistent. After that: prose, then `*Suggestion:*` for Blocking / Non-Blocking / Nit (Questions have no Suggestion line).
9. **Scenario before blame.** Prefer “When X, `path` does Y, so Z” over “you forgot”. Describe the code, not the person.
10. **Intent-first when uncertain.** If the design might be intentional, open with a confirm question, then the scenario; keep the severity tag. Put the concrete patch under `*Suggestion:*` as “likely fix” wording, not an order, when confidence is `likely` rather than `verified`.

## Preferred shapes

### Simple (most comments)

```markdown
**[Non-Blocking]**

Every subtest repeats the same `audittest.Render` call and the same `want` comparison.

*Suggestion:* Prefer a table-driven test with `name`, `method`, `request`, `outcome`, `wantMessage`, and `wantEmit` — about half the size and matches `go-testing.mdc`. Use `assert.Equal` from testify for clearer failures than `t.Fatalf`.
```

### Blocking / should-fix (when you need structure)

Use light structure, still in full sentences — not telegram labels. Put the concrete ask under `*Suggestion:*`:

```markdown
**[Blocking]**

The PR description says the Helm ConfigMap needs no change, but `configmap.yaml` now uses `toYaml .Values.config` and adds `orchestrator_config.yaml`.

That rewrite may be right — the old keys looked stale — but the description no longer matches the diff.

*Suggestion:* Please:
1. Update the description to explain the ConfigMap rewrite.
2. Confirm `orchestrator_config.yaml` is mounted or read. I could not find a Primus reader for it, and an unset `.Values.orchestratorConfig` would render `null`.
3. Confirm `audit` and `ndb_server` land in the shipped values, and attach a `helm template` render.
```

### Question

```markdown
**[Question]**

Can you walk me through why the mutex on `InterceptorChain` is required? Who contends with `AddUnary` during startup?
```

### Blocking with scenario + confirm (confidence likely)

```markdown
**[Blocking]**

Could we confirm whether `resolveControl` is meant to fall back to a noop when the real
component is missing while the feature is enabled?

When SRE is on and `GetService` fails, the noop path still reports success, so Pause never
runs against the engine (`quiesce.go:104`).

*Suggestion:* Fail startup when the feature is on and the component is missing; keep noop
only for the disabled path. A regression test for the missing-service case would lock it.
```

### Nit

```markdown
**[Nit]**

No format args here.

*Suggestion:* Prefer `errors.New("audit client is required")`.
```

## Anti-patterns (do not write)

```markdown
**[Blocking]**

**Issue:** Missing Test Summary (checklist item 7)

**Description:** The Test Summary (which should explain tests performed and results collected by the developer) only defers to #29056 (the follow-up PR), although unit tests exist (see `foo_test.go`).

**Suggestion:** Please update the Test Summary (with commands/results) and keep #29056 for e2e only (if applicable).
```

Problems: robotic bold Issue/Description/Suggestion sandwich, stacked parentheses, checklist citations, hedging stacks. Use prose + italic `*Suggestion:*` instead.

## Mapping informal severity phrasing to our buckets

| Informal phrasing | Our first line |
|-------------------|----------------|
| Should fix / must fix | `**[Blocking]**` |
| Suggestion / non-blocking | `**[Non-Blocking]**` |
| Nit | `**[Nit]**` |
| Question | `**[Question]**` |
| FYI | Usually `**[Non-Blocking]**` or `**[Nit]**` |

## Artifact vs GitHub body

- **Issue / Description** fields in the markdown artifact are for the reviewing human in Cursor. Keep them clear and short.
- Artifact and GitHub fence both use italic `*Suggestion:* <ask>` for Blocking / Non-Blocking / Nit.
- **GitHub comment** fence is what gets posted. That fence must follow this voice doc: severity tag, short prose, then `*Suggestion:* …`. Do not paste bold `**Issue:**` / `**Description:**` / `**Suggestion:**` into the fence.
