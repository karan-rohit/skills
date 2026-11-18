---
name: era-airavata-coding-agent
description: >-
  Senior-developer workflow for an ERA JIRA ticket or epic in nutanix-era-airavata and its sibling
  repos (ntnx-api-era-airavata, ntnx-api-ndb-adonis, nutanix-era-umbrella-chart): plan, branch,
  code, self-review, test on the SMSP dev cluster, raise PRs and keep JIRA clean, with approval
  gates and a resumable audit trail. Use when the user hands over an ERA ticket or epic key, or
  says "work on ERA-12345", "pick up ERA-...", or "continue ERA-...".
---

# era-airavata-coding-agent (entry point)

This skill is only a pointer so harnesses that discover skills (not agents) can start the agent.

Read `/home/rohit.karan/agents/era-airavata-coding-agent/AGENT.md` completely and follow it. It is
the single source of truth. Do not act on this stub alone.

Before any JIRA read (intake/resume), load credentials per
`/home/rohit.karan/agents/era-airavata-coding-agent/standards/credentials.md`:

```bash
source /home/rohit.karan/agents/era-airavata-coding-agent/scripts/require-env.sh JIRA_PERSONAL_TOKEN
/home/rohit.karan/agents/era-airavata-coding-agent/scripts/jira.sh get "$KEY"
```

Do not stall on Atlassian MCP `needsAuth`; do not use Glean for live ticket content.
