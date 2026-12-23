# Appendix E: Design doc and Jira alignment

**Fetch the sources:**

- **Jira** (`jira.nutanix.com`, Server/DC REST v2): prefer `~/agents/era-airavata-coding-agent/scripts/jira.sh get <KEY>` (loads `JIRA_PERSONAL_TOKEN` from `~/.bashrc`). If the Atlassian MCP is `needsAuth`, do **not** call `mcp_auth` unless the user asks — use `jira.sh` immediately. Pull the summary, the description (requirements, acceptance criteria, the RCA for bugs), linked epics and design docs, and decisions recorded in comments.
- **Google Docs:** Glean when connected; otherwise ask the user to export the doc (File → Download → Markdown or PDF) and give you the path. WebFetch can't read authenticated docs.
- **Confluence:** the Atlassian MCP when connected; otherwise an exported file.
- **Local files:** read them directly.

**Extract the items.** Number each atomic item and record a short quote (15 words or fewer) with its section reference: `R#` functional requirements and acceptance criteria; `D#` design decisions (API shape, data model, placement, algorithm, error handling, naming); `N#` non-functional requirements (performance, scale, security, upgrade and rollback, observability, supportability); `O#` open questions the design leaves to the implementation.

**Decide the slice.** A design is usually delivered across several PRs. Work out which items this PR intends to cover from the description, Jira, and commits; if unclear, infer from the code and say it's an inference. Then classify every item:

| Status | Meaning | Report as |
|---|---|---|
| Implemented | Matches the design | Evidence at `path:line` |
| Partial | Started, but something is missing | What's missing; a finding if it's in this PR's stated scope |
| Deferred | Not in this PR, expected later | Fine; note any TODOs or hooks left behind |
| Missing | In this PR's stated scope but absent | A finding |
| Deviates | Implemented differently | Better or worse, and whether the doc needs updating; a question or a finding |
| Extra | Behavior the design doesn't mention | Scope creep or an undocumented decision; a question |

Also check that names, fields, error codes, API paths, and states match the design exactly; that non-functional items are handled or explicitly deferred; and that no open question was silently decided in code (if one was, call it out so the decision gets recorded).
