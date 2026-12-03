# era-airavata-coding-agent (skill stub)

Pointer skill for harnesses that discover skills but not custom agents (for example some VS Code
setups). It tells the model to load `~/agents/era-airavata-coding-agent/AGENT.md`, which is the
real agent. See `~/agents/era-airavata-coding-agent/README.md` for behaviour.

Auto-invocation is on: it may load when you mention working on an ERA ticket or epic.

## Peer-facing prose

JIRA, PR descriptions, review comments, and design docs **must** use `writing-skill` (usually through `jira-hygiene`, `era-pr-description`, `pr-review`).
