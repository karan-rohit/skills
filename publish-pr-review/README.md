# publish-pr-review

Posts the comments you ticked in a `pr-review` markdown file onto a **GitHub PR**, using `gh` and the helper scripts only (no GitHub MCP).

## Use it when

You ran `pr-review`, edited the checkboxes, and want to publish: `/publish-pr-review`. It is explicit-invocation only (`disable-model-invocation: true`).

GitHub only. It will not publish to Gerrit.

## What it does

1. Finds the latest **unlocked** `## Iteration N`. If it is locked, it tells you to run `pr-review` for N+1.
2. Takes comments with `- [x] Publish` and `published: false`.
3. Checks the PR for existing `<!-- pr-review:id=... -->` markers so nothing is posted twice.
4. Resolves line anchors, builds multiline-safe JSON with `jq`, and posts one review with line comments, plus any general comments.
5. Event: `COMMENT` by default. If any Blocking item is included, it asks you and suggests `REQUEST_CHANGES`. It never uses `APPROVE` unless you ask.
6. Updates the markdown: posted, failed, or deferred. It locks the iteration only if at least one comment posted.
7. Verifies and reports the review URL, posted/failed/deferred ids, lock state, and the `REVIEW_MD` path.

## Scripts (`scripts/`)

- `build-review-json.sh` builds the review JSON.
- `wrap-body.sh` appends the idempotency marker.

## Rules to know

- Never changes a comment's meaning or voice. Peer prose **must** already follow `writing-skill` from `pr-review`.
- Never re-posts an id already on the PR.
- Does not publish to a draft PR unless you explicitly ask.
- If you are unsure whether a comment is line-level or general, it asks.

## Needs

- `gh` signed in, `jq`, and the `$PR_REVIEWS_FOLDER_PATH/<JIRA>/pr-review.md` artifact from
  `pr-review` (falls back to legacy `*-PR-Review.md` under older `pr-reviews/` layouts).
