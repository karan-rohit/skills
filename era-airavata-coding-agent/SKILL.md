---
name: era-airavata-coding-agent
description: >-
  Senior-developer workflow for an ERA JIRA ticket or epic in nutanix-era-airavata and its sibling
  repos (ntnx-api-era-airavata, ntnx-api-ndb-adonis, nutanix-era-umbrella-chart): brainstorm from JIRA, plan, branch,
  code via fresh subagents, self-review, test on the SMSP dev cluster, raise PRs and keep JIRA
  clean, with approval gates, session diagnosis, and a resumable audit trail. Use when the user hands over an ERA ticket or epic key, or
  says "work on ERA-12345", "pick up ERA-...", or "continue ERA-...".
---

# era-airavata-coding-agent (entry point)

This skill is only a pointer so harnesses that discover skills (not agents) can start the agent.

Read `/home/rohit.karan/agents/era-airavata-coding-agent/AGENT.md` completely and follow it. It is
the single source of truth. Do not act on this stub alone.

Before any JIRA read (intake/resume), load credentials per
`/home/rohit.karan/agents/era-airavata-coding-agent/standards/credentials.md` and
[`../github-auth.md`](../github-auth.md):

```bash
source /home/rohit.karan/agents/era-airavata-coding-agent/scripts/require-env.sh \
  JIRA_PERSONAL_TOKEN GITHUB_TOKEN
export GH_TOKEN="${GH_TOKEN:-$GITHUB_TOKEN}"
/home/rohit.karan/agents/era-airavata-coding-agent/scripts/jira.sh get "$KEY"
```

`GITHUB_TOKEN` in `~/.bashrc` is the GitHub PAT for `gh` / pushes / image builds. Every
`git commit` must use author/committer email `rohit.karan@nutanix.com` (env vars, not
`git config --global`).

Do not stall on Atlassian MCP `needsAuth`; do not use Glean for live ticket content.

Peer-facing prose (JIRA, PR descriptions, review comments, design docs, GitHub replies)
**must** use `~/skills/writing-skill/SKILL.md` via the skills that draft that text
(`jira-hygiene`, `era-pr-description`, `pr-review`, and any direct design-doc drafting).
