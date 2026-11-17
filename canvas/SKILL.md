---
name: canvas
description: >-
  Produce a standalone analytical artifact (report, dashboard, audit, table,
  chart page) that the user opens beside or outside the chat. In Cursor this is a
  live React `.canvas.tsx` Canvas; in VS Code or any other harness it falls back
  to ONE self-contained HTML file (or markdown). Invoke when the deliverable is
  quantitative or data-heavy: metrics breakdowns, load-test or error-rate results,
  billing or cost investigations, security audits, architecture reviews, timelines,
  large tables the user will revisit, or results pulled from MCP/CLI tools
  (Datadog, Databricks, Jira, Sentry, Slack). Do NOT use for code fixes, drafted
  messages, PRs, or short answers. Also read this skill before editing any
  `.canvas.tsx` file. Works in any harness.
disable-model-invocation: true
---

# Canvas (analytical artifact)

Follow **Steps 0 -> 6 in order**. Do not skip.

Two output modes. You MUST pick exactly one in Step 1.

| Mode | Name | Output file | When |
|------|------|-------------|------|
| A | Cursor Canvas | `<CANVAS_DIR>/<name>.canvas.tsx` | Running inside Cursor IDE AND the managed canvases dir is known |
| B | Standalone HTML | `<ARTIFACT_DIR>/<name>.html` | Everything else (VS Code, CLI, other harness, Cursor but dir unknown) |
| B-md | Markdown | `<ARTIFACT_DIR>/<name>.md` | User asked for markdown, OR data is < 15 rows and no chart is needed |

## Hard rules (all modes)

1. NEVER invent data. Every number, label, date must come from a command output, file, or the user. If data is missing, STOP and ask for it.
2. NEVER render empty sections ("No data", "TODO", placeholder rows, empty charts). Omit the section.
3. EXACTLY ONE output file per artifact. No helper files, no CSS/JS side files.
4. Embed all data inline. No `fetch`, no network calls, no CDN `<script src>`, no external fonts/images.
5. Label every chart and table: title naming the specific metric, axis labels WITH units, legend when >1 series (exact series names from source), caption `Source: <tool/command> · <time range>`. Mark derived values (mean, p95, normalized).
6. Flat design: no gradients, no emojis, no box-shadows, no rainbow colors, no text larger than 24px.
7. Never edit or overwrite an existing artifact the user did not ask you to change. New name = new file.
8. After writing, always tell the user the absolute path as a markdown link.

## When NOT to use this skill (stop and answer normally)

- User wants a specific tool's output ("create a Datadog dashboard") -> give them that.
- User wants code fix / PR / drafted message.
- Short factual answer or one-off edit.
- Querying data was only an intermediate step for a different deliverable.
- Small table or simple diagram that belongs in chat -> use the `visualize` skill instead.

## Step 0 - Confirm the task is an artifact

Answer YES/NO: "Is the output new standalone analytical content the user will revisit?"
- NO -> say so in one line, answer in chat, STOP.
- YES -> continue.

## Step 1 - Detect mode (run these checks)

```bash
# 1a. Workspace dir
pwd
# 1b. Cursor managed projects dir (exists only on machines with Cursor)
ls -d "$HOME/.cursor/projects" 2>/dev/null && ls "$HOME/.cursor/projects"
```

Decision table:

| Check | Result | Mode |
|-------|--------|------|
| You are running inside Cursor (system prompt mentions Cursor, or tools named `Canvas`/Cursor-specific appear) AND `$HOME/.cursor/projects/<slug>/` exists | yes | A |
| Anything else / unsure | - | B |

Mode A slug rule: workspace path with `/` and `.` replaced by `-`, leading `-` dropped.
Example: `/home/rohit.karan` -> `home-rohit-karan`. If unsure, run `ls ~/.cursor/projects/` and pick the match. Do NOT guess.

Variables:
- `CANVAS_DIR` = `$HOME/.cursor/projects/<slug>/canvases` (Mode A). Do NOT `mkdir` it; Cursor pre-provisions it. Only files directly in this dir are detected (no subfolders).
- `ARTIFACT_DIR` = `<workspace>/artifacts` (Mode B). `mkdir -p` it. Tell the user it may need `.gitignore`; do NOT edit `.gitignore` yourself.
- `NAME` = descriptive kebab-case, lowercase except acronyms (`billing-review`, `API-latency-report`).

## Step 2 - Collect data

1. List the data sources (commands, files, MCP tools).
2. Run them. Save raw output to memory/notes, NOT to the repo.
3. Build a "data inventory" for yourself: table of metric, value(s), unit, time range, source.
4. If any required value is missing/ambiguous -> ask the user, STOP. Do not estimate.

## Step 3 - Plan the artifact (write this plan down before coding)

Fill this template mentally:

```
TITLE:        <one line>
HEADLINE:     <the single most important finding, 1 sentence>
KPI STATS:    <2-4 numbers with units>
SECTIONS:     <ordered list; each = chart | table | findings list | timeline>
FOR EACH:     <metric, units, source, time range>
```

Pick the element per content type:

| Content | Element |
|---------|---------|
| 1 key number | Stat tile |
| Compare categories | Bar chart (horizontal if >6 or long labels, sorted desc) |
| Trend over time | Line chart |
| Part of whole (<=6 slices) | Pie/donut or stacked bar |
| Rows with many columns | Table (striped, right-align numbers) |
| Findings with severity | Table with severity pill column, or grouped list |
| Steps/timeline | Table or ordered list with timestamps |

Hierarchy: headline + KPI stats first. Supporting detail after. Mix open sections with cards; do NOT wrap everything in identical cards.

## Step 4A - Write (Mode A: Cursor Canvas)

File: `<CANVAS_DIR>/<NAME>.canvas.tsx`. Use the file-write tool (not echo). Rules:
- Import ONLY from `"cursor/canvas"`. No relative imports, npm packages, Node built-ins.
- Default-export the top component.
- Colors only via `useHostTheme()` tokens. No hex.
- Prefer built-in components. Exact export list and prop types: read `sdk/index.d.ts` in THIS skill folder (`<skill-dir>/sdk/`). Referencing a non-existent export is the #1 runtime error. Read `sdk/chart-primitives.d.ts` before using charts and `sdk/ui-primitives.d.ts` before using Table/Stat/Card.
- Cursor's original copy of the SDK types lives at `~/.cursor/skills-cursor/canvas/sdk/` (use if present; it is newer than this copy).

Available exports (verify in `sdk/index.d.ts`): `Stack Row Grid Divider Spacer Table Text H1 H2 H3 Code Link Card CardHeader CardBody Button Pill Stat Callout BarChart LineChart PieChart UsageBar CollapsibleSection TodoList DiffView Select TextInput Toggle useHostTheme useCanvasState useState useMemo`.

Skeleton (adapt; props verified against the d.ts):

```tsx
import { Stack, Grid, H1, H2, Text, Stat, Table, BarChart, Callout, Divider } from "cursor/canvas";

export default function Report() {
  return (
    <Stack gap={24}>
      <Stack gap={4}>
        <H1>API error rate by service</H1>
        <Text tone="secondary" size="small">Source: Datadog · last 7 days</Text>
      </Stack>
      <Grid columns={3} gap={16}>
        <Stat value="2.4%" label="Overall error rate" tone="danger" />
        <Stat value="12,840" label="Total requests" />
        <Stat value="3" label="Services above SLO" tone="warning" />
      </Grid>
      <Callout tone="warning" title="Headline">Checkout service drives 71% of errors.</Callout>
      <Divider />
      <H2>Error rate by service (%)</H2>
      <BarChart categories={["checkout", "search", "auth"]} series={[{ name: "Error rate (%)", data: [5.1, 1.2, 0.4] }]} valueSuffix="%" horizontal />
      <H2>Detail</H2>
      <Table headers={["Service", "Errors", "Requests", "Rate (%)"]} rows={[["checkout", "510", "10,000", "5.1"]]} columnAlign={["left", "right", "right", "right"]} striped />
    </Stack>
  );
}
```
(The values above are illustrative of SYNTAX only. Never ship them.)

After the write, the tool result shows a `Canvas TypeScript check` line. If it lists errors, fix and rewrite until "no errors". If the canvas appears blank: it is not directly inside `CANVAS_DIR`; re-save there. Do not mkdir.

## Step 4B - Write (Mode B: standalone HTML)

1. Copy structure from `<skill-dir>/templates/report.html` (self-contained: inline CSS, light/dark via `prefers-color-scheme`, no external resources).
2. Create `<ARTIFACT_DIR>/<NAME>.html` with the write-file tool; fill in the template's marked blocks:
   - `<!-- STATS -->` one `.stat` per KPI
   - `<!-- SECTIONS -->` one `<section>` per planned section
   - Table = plain `<table>`; right-align number columns with `class="num"`.
   - Bar chart = rows of `.bar-row` with inline `style="width:NN%"` computed from real values (width = value / max * 100). No JS needed.
   - Line/other charts: inline `<svg>` with computed coordinates, axis labels, and `<title>`; OR use a table if coordinates are hard. A correct table beats a wrong chart.
3. Every section keeps: heading with metric name, unit labels, caption `Source ... · time range`.
4. No `<script src>`, no `<link href>` to remote, no `@import`. Inline JS only if sorting/filtering was requested.
5. Verify (see Step 5).

Mode B-md: write `<ARTIFACT_DIR>/<NAME>.md` with: `# Title`, headline sentence, KPI table, one `##` per section with GitHub tables, caption lines. Mermaid blocks allowed for relationships/timelines.

## Step 5 - Self-check (tick every box before replying)

- [ ] Every number traces to a command output/file/user message.
- [ ] No empty/placeholder sections. No leftover template text (`{{`, `TODO`, `Lorem`).
- [ ] Every chart/table has title, units, legend (if >1 series), source + time range.
- [ ] One clear headline; stats first.
- [ ] Slop scan: no gradients, emojis, shadows, rainbow colors, giant text, wall of identical cards. If >=2 present -> redesign.
- [ ] Mode A: TypeScript check says no errors. Mode B: run `grep -nE "\{\{|TODO|src=\"http|href=\"http|@import|fetch\(" <file>` -> must print nothing.

## Step 6 - Reply to user

Template:

```
Wrote [<Title>](<absolute path>). <Mode A: Open it beside the chat. | Mode B: Open the file in your browser (VS Code: right-click -> "Open with Live Preview" or `xdg-open <path>`).>
Headline: <1 sentence>.
Data sources: <list>. Time range: <range>.
Caveats: <missing/derived data, or "none">.
```

First artifact in this workspace: add one sentence explaining what the artifact is. If user did not explicitly ask for an artifact: add one sentence saying why you chose it over chat text.

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Canvas blank/missing (Mode A) | File not directly in `CANVAS_DIR`; re-save. Do not mkdir. |
| TS error "no exported member" | Re-read `sdk/index.d.ts`; use only listed exports. |
| Can't tell which mode | Use Mode B. It always works. |
| Data too large for inline | Aggregate to top N rows + "Other"; state this in the caption. Never silently truncate. |
