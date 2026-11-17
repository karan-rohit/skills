# GitHub-pasteable comment format

Read [comment-voice.md](comment-voice.md) first. The published body must sound human.

## Default template (preferred)

Severity on line 1. Then 1–3 short paragraphs. Optional numbered asks. No extra bold Issue/Description/Suggestion headings unless the note is long and complex.

```markdown
**[Blocking]**

<What you noticed, with `code` in backticks.>

<Why it matters, in plain sentences. No parenthetical asides.>

<What you want changed, or a short numbered list.>
```

Same pattern for `Non-Blocking` and `Nit`.

## Question

```markdown
**[Question]**

<Clear question. Add one sentence of context only if needed.>
```

## Complex blocking note (optional structure)

When the ask has several concrete requests, you may use this lighter structure — still full sentences:

```markdown
**[Blocking]**

<Opening observation.>

<Why it matters.>

Please:
1. …
2. …
3. …
```

Avoid stacking bold `**Issue:**` / `**Description:**` / `**Suggestion:**` in the GitHub body. Those labels are fine in the artifact's reviewer-only fields, not in the paste fence.

## Rules

- Keep the square brackets on the severity line.
- Inline code with backticks; multi-line in fences.
- No commit SHAs.
- No "checklist item N" or policy dumps.
- One issue per comment.

## Idempotency marker (publish time only)

`publish-pr-review` appends via `scripts/wrap-body.sh`:

```markdown
<!-- pr-review:id=iter1-blocking-short-slug -->
```

Do not require the authoring agent to put this in the artifact fence.
