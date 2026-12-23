# Appendix F: Ready-to-post GitHub comments

**Must** apply `~/skills/writing-skill/SKILL.md` before drafting these comments.

The goal: the user copies a block, pastes it on the exact line, and the author understands the concern and can confirm the intended behavior. Keep the concrete recommended fix in the review report, but phrase the pasted GitHub comment as a focused question unless the user explicitly asks for imperative fix instructions.

**Writing rules:**

- **One concern per comment.** Unless the user asks for Conventional Comments labels, do not use `blocking` or `non-blocking` labels. Start with the concern or a concise question such as "Could we confirm whether...?".
- **Question-oriented structure, in order:** (1) name the exact symbol and concern; (2) explain why it matters with a concrete scenario: "When X, Y happens because Z"; (3) ask whether the behavior/design is intended and whether the author agrees that the relevant validation, companion change, or test should be added; (4) optionally mention the likely fix as context, without presenting it as an instruction; (5) keep the concrete recommended implementation in the report's finding.
- **Polite and direct:** "Could we…", "Please…", "I think…". Describe the code, not the person ("this path returns nil", not "you forgot"). Avoid "just", "obviously", "simply", sarcasm, and hedging in blocking comments.
- **Self-contained:** the author must understand it without the report. No F#/Q# references, `mdc:` links, or relative links; refer to rule files by name, e.g. "per go-errors-context.mdc (log XOR return)".
- **Short:** about 8 lines of prose at most; longer code goes in the example.

**Exact lines:**

- GitHub accepts inline comments only on lines inside a diff hunk (the lines covered by `@@ -a,b +c,d @@` in `/tmp/pr-<N>.diff`). Check that the line falls within `c` to `c+d-1` for that file before giving a location.
- Use the new-file line (right side) by default; the old-file line (left side) only for deleted lines.
- If the problem is outside every hunk, anchor on the nearest changed line in the same function and name the real location (`see path:line`), or use a file-level comment.
- Deep link: `https://github.com/<OWNER>/<REPO>/pull/<N>/files#diff-<sha256(path)>R<line>`; `L<line>` for the left side, `R<start>-R<end>` for a range. Hash: `printf '%s' '<repo-relative path>' | shasum -a 256`.
- For a `suggestion` block, tell the user exactly which lines to select; it replaces them, so keep the file's indentation (tabs in Go).
- Local branch without a PR: give `path:line` and skip links.

**Output format.** Start with the index. Omit the `Blocking` column unless the user explicitly requests severity labels:

| C# | Finding | File | Lines | Side | Link |
|---|---|---|---|---|---|

Then one heading per comment with its location and paste instructions ("Select lines X-Y, click `+`, paste"), followed by a copyable block in a 4-backtick `markdown` fence so inner code fences survive. Unless the user asks for imperative wording, a comment reads like this:

````markdown
Could we confirm whether `DeleteRequest.DatabaseType` is expected to be optional here? An empty value reaches `selectNetworkPolicy` without validation.

When a workflow started before the upgrade resumes, `payload.GetDatabaseType()` returns `""`, and `selectNetworkPolicy` (`network_policy.go:58`) falls through to the PostgreSQL branch, deleting the wrong policy for a MySQL cluster.

Should this be validated at the handler boundary, and should we add a table-test row for the empty case? I think `NewInvalidRequestError` would be the likely fix, but I wanted to confirm the intended contract first.
````

A suggestion block the author applies in one click, which replaces the lines they select, so it must keep the file's indentation (tabs in Go):

````markdown
Could we include the field name in this message so callers know what to fix?

```suggestion
		return nil, errors.NewInvalidRequestError("database_type is required", nil)
```
````

End with the review summary, without `blocking`/`non-blocking` labels unless the user asks for them:

````markdown
Thanks for working on this. <one specific, sincere positive>

Questions to confirm:
1. <one line per unresolved question, with file:line>

Suggested follow-ups:
- <one line per concrete recommendation, with file:line>

The review report contains the concrete fixes; the inline comments are intentionally phrased as questions so the author can confirm the design.
````

**Weak vs. strong.** "This could be better" fails; name the two sites and the extraction. "Did you test this?" fails; describe the retry state and ask what the second run does. "Don't log and return" fails; cite the caller's log line and the rule by name. Each strong version states the scenario, the consequence, and the exact change.
