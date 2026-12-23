# Report template (standalone mode)

Fill in every section. When a section doesn't apply, keep the heading and give the reason in one line. Use tables for enumerable facts and short prose for reasoning. Refer to findings as F1, F2 and to questions as Q1, Q2.

````markdown
# PR review: <title> (<PR link or branch>)

**Verdict:** <Approve | Approve with nits | Request changes | Needs discussion>: <one-line reason>
**Risk:** <Low | Medium | High> (<why>) · **Review effort:** <1-5> · **Size:** +<a>/-<d> in <n> files (<m> generated, not reviewed) · **CI:** <state>

## 1. TL;DR
- <What changes and why, in 2-3 plain-language bullets>
- **Needs your attention:** <up to 3 items, each linked to F#/Q#>
- **Checked:** <build, tests, coverage, contract checks that ran> · **Not checked:** <what, and why>

## 2. Intent and scope
<Problem and approach, in a short paragraph.>
- **Description vs. diff:** <matches | discrepancies>
- **In scope / out of scope / unrelated edits:** ...
- **Splittable:** <no | yes: how>

## 3. Change map and reading order
| # | File | Role | Change | Risk | Why read it |
|---|---|---|---|---|---|
<One row per important file, in reading order. Group tests, mocks, and generated files into single rows.>

## 4. Behavior before and after
<A Mermaid sequence, flow, or state diagram, only when the change alters a call flow, state machine, or data flow.>
| Scenario | Before | After | Evidence |
|---|---|---|---|

## 5. File-by-file walkthrough
### `<path>` · <role> · <risk> · +a/-d
- **Before:** <what it did at base (cite `base:path:line`), or "new file">
- **After:** <what it does now>
- **Why / alignment:** <how this serves the intent or design item R#>
- **Key hunks:** `L120-L158` <what>, ...
- **Checked:** <symbols, callers, and contracts verified, with evidence>
- **Concerns:** <F#/Q#, or "none">

## 6. Logic deep-dive
| # | Scenario | Expected | Actual (evidence) | OK? | Test |
|---|---|---|---|---|---|
- **Data provenance:** <for each new or changed field: produced, validated, converted, persisted, consumed>
- **Invariants and assumptions:** <what the code relies on, and whether anything enforces it>
- **NDB checks:** <which Appendix G sections applied, and the result of each; "not an NDB repo" outside nutanix-era-airavata>
- **History:** <recurring problems in recent changes to these files, or "none found">

## 7. Verification ledger
| # | Check | Method | Evidence | Result |
|---|---|---|---|---|
- **Commands run:** `<cmd>`: <exit code, key output line>
- **Not verified:** <item and reason>

## 8. Design and architecture
- **Architecture fit:** <layering, boundaries, dependency direction, placement>

| Principle | Verdict | Evidence |
|---|---|---|
<SRP, OCP, LSP, ISP, DIP, DRY, KISS/YAGNI, patterns; N/A where they don't apply.>
- **Simplicity:** <verdict against Beck's four rules; new types, interfaces, and files vs. what the change needs>
- **Simpler alternative:** <the option, its trade-offs, and a recommendation>
- **Reuse:** <what you searched for, and what you found>

## 9. Design doc and Jira alignment
<Which part of the design this PR implements, and "n of m in-scope items implemented".>
| ID | Requirement or decision (source §) | Status | Evidence | Notes |
|---|---|---|---|---|

## 10. Tests
- **Inventory:** <each test and the behavior it asserts>
- **Changed-line coverage:** <x% of n changed executable lines>; uncovered: <path:lines, and the test to add or the reason>
- **Quality:** <behavioral, specific, deterministic, isolated, structure-insensitive; surviving mutants if mutation testing ran>
- **Missing tests:** <concrete cases, mapped to scenario #>
- **Test plan:** <unit / integration / end-to-end / manual steps>

## 11. Findings
### F1 · <Critical | High | Suggestion | Nit> · <title>
- **Where:** `<path:line>` ([PR line](<link>))
- **Confidence:** <verified | likely> (<skeptic result for Critical and High>)
- **What:** <one or two sentences>
- **Why it matters:** <failure trace and impact>
- **Fix:** <smallest correct change, with a snippet if it helps>
- **Rule:** <repo rule file and section, when one applies>

**Pre-existing (FYI):** ...
**Dropped in skeptic pass:** <one line each, with the reason>

## 12. Questions for the author
1. <The question, its context, and why the answer matters>

## 13. Ready-to-post GitHub comments
<An index table, then one copyable block per comment, then the review summary comment, all in the format from Appendix F.>
````
