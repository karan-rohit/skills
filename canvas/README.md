# canvas

## What
Creates one standalone analytical artifact (report/dashboard/audit/table) from real data.
- Cursor: a live React `.canvas.tsx` Canvas written to `~/.cursor/projects/<slug>/canvases/`.
- VS Code / other harness: ONE self-contained HTML file (or markdown) under `<workspace>/artifacts/`.

Bundled: `sdk/*.d.ts` (type declarations for the `cursor/canvas` components, copied from Cursor so the model can read exact props) and `templates/report.html` (offline fallback template).

## When invoke
Manually, whenever the deliverable is an analysis the user will revisit.
`disable-model-invocation: true` is set, so the model will NOT load this by itself. Tell the agent: "use the canvas skill" or invoke it as a slash-like skill when you want an artifact.

## Auto-invoke cases (what the user/agent should trigger it for)
Invoke explicitly when producing:
- Quantitative analyses: error rates, latency, load-test results, usage trends
- Billing/cost/margin investigations
- Security audits, architecture reviews with categorized findings
- Cross-system data overlap reports
- Results from MCP/CLI tools (Datadog, Databricks, Jira, Sentry) where the data IS the deliverable
- Large tables to revisit or refine

Do not invoke for: code fixes, PRs, drafted messages, short answers, "make a Datadog dashboard".

## Examples
- "Send 500 requests to /health and tell me how many fail. Use the canvas skill."
- "Summarize last month's Jira bugs by component as a canvas."
- "Audit this repo's dependencies for licenses; produce a canvas/report."

## Limits
- Cursor Canvas mode only works inside Cursor (needs the managed canvases dir). Elsewhere you get HTML/markdown (no live React, no `useCanvasState`).
- HTML fallback has no interactivity unless requested; charts are CSS bars / inline SVG.
- Never invents data; stops and asks if data is missing.
- `sdk/` copy may lag Cursor's version; prefer `~/.cursor/skills-cursor/canvas/sdk/` when present.
- Charts for geographic maps are not supported.
