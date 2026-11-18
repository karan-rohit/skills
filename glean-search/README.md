# glean-search

Answers questions from **internal company knowledge** (docs, wikis, runbooks, RFCs, tickets) using the local `glean-chat` command, which wraps Glean Enterprise Search.

## Use it when

You ask "what do our docs say about X", or you need internal process or policy context that web search cannot give.

**Important:** Glean has no access to source code or Sourcegraph. Use code search for code.

**Not for live JIRA tickets.** For a JIRA key or `jira.nutanix.com` browse URL, use
`~/agents/era-airavata-coding-agent/scripts/jira.sh` with `JIRA_PERSONAL_TOKEN` from `~/.bashrc`
(see `~/agents/era-airavata-coding-agent/standards/credentials.md`).

## How it runs

```bash
glean-chat --no-stream --json "YOUR QUESTION"
```

Modes (`--mode`): `thinking` (default), `fast`, `auto`, `deep_research` (slow, long report), `gpt_no_web` (grounded to company knowledge only). Slow modes may need `--timeout SECONDS` (default 600).

Follow-ups reuse a thread:

```bash
glean-chat --list-chats --json
glean-chat --chat-id CHAT_ID --no-stream --json "Follow-up"
```

`--save` stores the chat in Glean history, and the skill uses it only when you ask.

## Auth

One of: `--okta-session-store TOKEN`, the `OKTA_SAML_HOSTED_LOGIN_SESSION_STORE` env var, or a `.env` file (`--env-file`). Secrets are never echoed. An HTTP **401** means the session cookie expired. The skill will ask you to refresh it, then retry.

## Reply style

A concise synthesis with sources, and uncertain points labeled.

## Failure handling

- Missing cookie: asks you to set it up.
- Other HTTP errors: reports briefly, retries once.
- Read timeout: retries with a larger `--timeout`.
- Weak answer: retries with `--mode thinking` or `deep_research`.
