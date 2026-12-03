# resolve-comments

Triages **GitHub PR review comments** into `~/pr-reviews/<TICKET>/`, drafts
per-comment plans with you in a back-and-forth, locks decisions + replies, then
on reply: applies code, verifies it, tests, commits, pushes, and posts replies.

## Use it when

Say `/resolve-comments <PR_URL>`, `resolve-comments`, or paste a PR link to work
through reviewer comments.

Follow-ups in the same chat:

| You say | What happens |
|---------|----------------|
| `analyze` | Read filled input boxes, turn them into plain text, revise the plan |
| `good to go` / `lock` | Write Locked Decision + Intended Reply per comment |
| `reply` / `make the changes. Commit and push to remote. Then reply` | Apply Locked Decisions → error-free check → test → commit → push → post each **Intended Reply** |
| `new iteration` or same PR again | Append `Iteration N+1` in the same markdown file |

Within **make the changes**, the agent must:

1. Keep the code error-free (build/lint/parse checks for touched code)
2. Test the change (smallest relevant tests)
3. Commit and push to the PR branch remote
4. Then post the reply text

Reply-only / defend decisions skip code/commit/push and only post.

## Artifact layout

```text
~/pr-reviews/<TICKET>/
  <TICKET>-resolve-comments.md
```

Each file holds `Iteration 1` … `Iteration N`. History is never deleted.

## Per-comment loop

1. Agent writes issue summary + intended action + empty **Your input** box.
2. You fill boxes for the comments you care about.
3. `analyze` → your text becomes normal prose; agent proposes a revised action + new empty box.
4. Repeat per comment until happy (comments can diverge in round count).
5. `good to go` → Locked Decision + Intended Reply (+ notes).
6. You may edit **Intended Reply**; then say `reply` — agent applies fix-class work (verify + test + commit + push), then posts the exact reply text.

## Needs

- `GITHUB_TOKEN` in `~/.bashrc` (loaded via `source`; also exported as `GH_TOKEN`)
- Local clone of the PR repo (`GIT_ROOT`) on the PR branch
- `gh`, `jq`, `python3`
- **Must** use `writing-skill` for summaries and replies
- Commit author via `~/skills/github-auth.md` (`rohit.karan@nutanix.com`)

## Not for

- Reviewing someone else's PR into findings → `pr-review` / `publish-pr-review`
- Merge-ready babysitting of your own PR → `autopilot`
- Gerrit (`refs/for/...`) — GitHub only

## Invoke

Manual only (`disable-model-invocation: true`). Start a new chat if the skill
list has not refreshed, then:

```text
/resolve-comments https://github.com/OWNER/REPO/pull/123
```
