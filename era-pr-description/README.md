# era-pr-description

Drafts PR titles and bodies for ERA work in the house format used on `nutanix-era-airavata`:
Jira link, Change Summary (What / Why / How), stack and cross-repo dependencies, optional
deep-dive sections, and a Test Summary with real commands and redacted log lines.

## Use it when

You say "write the PR description for ERA-123", or the `era-airavata-coding-agent` reaches its PR
phase. Explicit invocation only.

## Behaviour

- **Must** use `writing-skill` on the PR title and body before preview.
- Builds the body from facts: commits, diff, and (when available) the agent's plan, decisions and
  test summary.
- Checks every claim against the diff and test evidence.
- Uses the repo's own PR template when one exists (`nutanix-era-umbrella-chart`).
- Writes the body to a file and shows it. It never publishes; the caller does that after approval.

## Format source

`~/agents/era-airavata-coding-agent/standards/pr-description.md` (derived from merged PRs #29149
and #28743) and `templates/pr-body.md`.
