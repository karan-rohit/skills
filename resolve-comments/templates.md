# resolve-comments templates

Copy these blocks exactly. Replace every `<PLACEHOLDER>`.

## Document header (write once on first create)

```markdown
# Resolve comments: <TICKET>

- PR: <PR_URL>
- Repo: <OWNER>/<REPO>
- Pull: #<PULL_NUMBER>
- Folder: <RESOLVE_DIR>
- Doc: <RESOLVE_MD>

<!-- resolve-comments:ticket=<TICKET> owner=<OWNER> repo=<REPO> pull=<PULL_NUMBER> -->
```

## Iteration heading

```markdown
## Iteration <N>

<!-- iteration:<N> status:open -->

- Started: <ISO_DATE>
- PR head SHA: <HEAD_SHA>
- Comment count: <COUNT>
```

When the iteration is locked end-to-end, change the marker to `status:locked`.

## Comment block — first pass (INIT)

Use one block per root review comment (`in_reply_to_id` is null).

````markdown
### Comment `<COMMENT_ID>`

**Comment link:** <HTML_URL>
**Commentor:** @<LOGIN>
**Path:** `<PATH>` (line <LINE>)

**Tagged code:**

```text
<DIFF_HUNK_OR_(none)>
```

**Comment body:**

<COMMENT_BODY>

**Issue summary:**

<ISSUE_SUMMARY_WRITING_SKILL>

**What I intend to do:**

<INTENDED_ACTION>

**Summary of intended action:**

<INTENDED_ACTION_SUMMARY_WRITING_SKILL>

**Your input:**

<!-- INPUT_OPEN id=<COMMENT_ID> -->
```text

```
<!-- /INPUT_OPEN -->
````

If there is no diff hunk, put `(none)` inside the tagged-code fence.

## Round after ANALYZE (append inside the same comment section)

For each comment that had non-empty open input:

1. Replace the open input box with a closed plain-text block (same words the user wrote).
2. Append a new intend + summary + empty open input box.

### Closed input (replace the previous open box)

```markdown
**Your input:**

<!-- INPUT_CLOSED id=<COMMENT_ID> round=<R> -->
<USER_TEXT_AS_PLAIN_PARAGRAPHS>
<!-- /INPUT_CLOSED -->
```

### New intend + open input (append after the closed input)

````markdown
**What I intend to do (considering your input):**

<UPDATED_INTENDED_ACTION>

**Summary of intended action:**

<UPDATED_SUMMARY_WRITING_SKILL>

**Your input:**

<!-- INPUT_OPEN id=<COMMENT_ID> -->
```text

```
<!-- /INPUT_OPEN -->
````

`round` starts at 1 for the first closed input on that comment, then 2, 3, …

## Lock footer (append at end of each comment section when locking)

```markdown
**Locked Decision:**

<LOCKED_DECISION_WRITING_SKILL>

**Intended Reply:**

<!-- REPLY_BODY id=<COMMENT_ID> -->
<REPLY_TEXT_WRITING_SKILL>
<!-- /REPLY_BODY -->

**Things to note while replying:**

<!-- REPLY_NOTES id=<COMMENT_ID> -->
<NOTES_OR_(none)>
<!-- /REPLY_NOTES -->

<!-- comment:<COMMENT_ID> locked:true published:false -->
```

After a successful GitHub reply, set `published:true` on that marker.

## Empty-document INIT when PR has zero root comments

```markdown
## Iteration <N>

<!-- iteration:<N> status:open -->

No root review comments found on this PR at fetch time.
```
