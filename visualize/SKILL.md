---
name: visualize
description: >-
  Create a compact in-chat visual (chart, diagram, table, flow, comparison) and
  choose explicitly between a Markdown table, a Mermaid diagram, or (Cursor only)
  an inline HTML visualization. Invoke with /visualize when the user wants a
  quick chart, diagram, ERD, flowchart, sequence, comparison table, or mockup shown
  inside the conversation. Never invents data. For a durable standalone report
  or dashboard use the `canvas` skill instead. Markdown/Mermaid routes work in
  any harness; inline HTML needs Cursor's host runtime.
disable-model-invocation: true
---

# Visualize (inline visuals)

Goal: the SMALLEST truthful visual that answers the question. Follow **Steps 1 -> 6 in order**.

## Hard rules

1. NEVER invent data. Use only values the user gave or you obtained from commands/files. Missing value -> ask the user. Do not estimate. Do not present an estimate as an observation.
2. Keep values, labels, units, and order exactly as in the source unless the user asked for a transformation. Label derived values (e.g. "p95", "% of total").
3. Choose the format BEFORE writing (Step 2). Do not mix formats.
4. Answer first: the most important finding goes first, visual second. Do not repeat the visual's content in prose.
5. No emojis, no decorative styling, no gradients.
6. Geographic maps are out of scope. Never hand-draw outlines. Offer a table or bar chart by region instead.
7. Work silently. Do not announce "I will use the visualize skill" or narrate format choice.
8. Stop after delivering the visual.

## Step 1 - Identify the question and the data

Write down (for yourself):
- `QUESTION`: what must the reader learn? (1 sentence)
- `DATA`: the exact rows/values available (from the user or tool output)
- `SHAPE`: rows+columns | relationships | sequence | flow | structure | hierarchy | time series | comparison | UI layout

If `DATA` is incomplete for what is asked -> list what is missing and ask. STOP.

## Step 2 - Choose the format (use this table, top to bottom, first match wins)

| # | If the content is ... | Format | Files written? |
|---|-----------------------|--------|----------------|
| 1 | Ordinary rows and columns, comparison of items, a small set of numbers | **Markdown table** | No |
| 2 | Static labeled relationships: flowchart, sequence, state, ERD, DB schema, class diagram, dependency graph, timeline, mindmap | **Mermaid** (fenced ```` ```mermaid ````) | No |
| 3 | Needs real charts (bar/line/scatter/donut with axes), interaction, simulation, UI mockup, spatial layout, or artwork | **Inline HTML** | Yes (Cursor only) |
| 4 | Geographic map | Not supported -> table by region | No |
| 5 | User wants a durable report/dashboard/file to share | Use `canvas` skill, STOP this skill | - |
| 6 | User wants a real project file (page, component, app) | Build it in the project; not this skill | - |

Cheap-model shortcuts:
- Fewer than ~15 values and no axes needed -> **table**. A bar chart of 3 numbers is a table.
- One single number -> state it in a sentence (bold), no chart.
- "Show how X connects to Y" -> **Mermaid**.
- "Chart of X over time" -> if Cursor host available -> HTML (line chart); else Mermaid `xychart-beta` (see below) or a table.

## Step 3 - Detect environment (only if Step 2 chose Inline HTML)

Inline HTML requires ALL of:
1. You are running inside Cursor.
2. A writable store dir: env `CURSOR_AGENT_STORE_FILES_DIR`, or the path labeled "Current agent's store" in your context.
3. You can emit the content-reference tag (Step 5H).

```bash
echo "${CURSOR_AGENT_STORE_FILES_DIR:-<unset>}"
```

| Result | Action |
|--------|--------|
| All 3 true | Route H (Cursor inline HTML) |
| Any false (VS Code, CLI, other) | **Degrade**: pick the closest of (a) Mermaid `xychart-beta` for bar/line, (b) Markdown table with a text bar column, or (c) if the user wants a real chart, say "Inline HTML needs Cursor; I can write a standalone HTML file with the canvas skill (Mode B)" and offer it. Do not write `vis-*` HTML outside Cursor (those classes do not exist elsewhere). |

If store dir missing but you ARE in Cursor: tell the user "inline visualizations are unavailable in this environment". Do not guess another path.

## Step 4M - Route M: Markdown table / Mermaid

Markdown table rules:
- Header row names the units: `Latency (ms)`, `Cost (USD)`.
- Right-align numbers: `|---:|`.
- Preserve source order unless asked to sort. Put the key row/column first when sorting is allowed.
- Add a total row only if the source has one or the user asked.

Mermaid rules:
- Fenced block with language `mermaid`. GitHub-flavored markdown.
- Pick type: `flowchart TD|LR` (process/dependencies), `sequenceDiagram`, `stateDiagram-v2`, `erDiagram`, `classDiagram`, `gantt`/`timeline`, `pie`, `xychart-beta`, `mindmap`.
- Quote labels with special characters: `A["Label (with parens)"]`.
- Max ~15 nodes. Larger -> split into several diagrams or group.
- Node/edge text must come from the source. No invented components.

Mermaid `xychart-beta` template (use only with real numbers):

```mermaid
xychart-beta
    title "Requests per day"
    x-axis [Mon, Tue, Wed]
    y-axis "Requests (count)" 0 --> 1000
    bar [120, 340, 560]
```

Return the table/diagram as assistant text. Do not create files. Go to Step 6.

## Step 5H - Route H: Cursor inline HTML (Cursor only)

Read references (read ALL that apply, NONE that do not). Folder: `<skill-dir>/references/`.

| Content | MUST read |
|---------|-----------|
| Any HTML visual | `foundations.md` |
| Chart, plot, part-to-whole, parallel timeline | `charts.md` |
| Form, tool, comparison, card, table, structured view, simulation, explainer, dense grid | `components.md` |
| UI mockup / prototype | `mockups.md` |
| HTML flowchart, structural diagram, mechanism | `diagrams.md` |
| Artwork, illustration, poster | `art.md` |
| Need exact icons, or an unlisted token/class | `catalog.md` |

Then:

1. **Allocate.** `STORE` = `$CURSOR_AGENT_STORE_FILES_DIR` or the store path from context. List `STORE/visualizations/` (create dir if missing). Pick `SLUG`: lowercase letters/digits/interior hyphens, <= 64 chars, e.g. `revenue-by-quarter`. If taken, append `-2`, `-3`. File: `STORE/visualizations/SLUG.html`. NEVER overwrite an existing file. Updates = new slug + new tag.
2. **Author.** Write a literal HTML FRAGMENT with the file-write tool:
   - No `<!doctype>`, `<html>`, `<head>`, `<body>`.
   - One root element with a unique `id`; scope CSS/JS to it.
   - Real line breaks (no escaped `\n` or `\"` in the file). Inspect the file after writing.
   - All data embedded. Under 1 MB.
   - FORBIDDEN: `fetch`, `XMLHttpRequest`, `WebSocket`, `sendBeacon`, any external URL, `<script src>`, links, forms, `window.open`, React/Tailwind/shadcn, `document.currentScript`, fullscreen APIs, HTML/CSS comments.
   - Charts need exactly one `<script data-runtime="d3"></script>` marker (see `charts.md`).
   - Use host classes (`vis-*`) and tokens from the references before custom CSS.
   - No visible eyebrows, method notes, source footers, or artifact-type labels.
   - Controls only if requested. First paint must be useful with no input.
   - Works at 320-360px and ~736px wide.
3. **Validate.** `cat` the file. Check: no empty flex/grid children, no duplicated data in a second chart/table, every SVG/chart has an accessible name, every identifier/class is defined.
4. **Publish.** In the final response, on its OWN line, emit exactly one tag, and only after the write succeeded:

```html
<cursor-content kind="visualization" src="visualizations/SLUG.html"></cursor-content>
```

Completion gate: do not finish until the final message has exactly one such tag whose `src` matches the file you wrote. No tag = incomplete.

Do not start servers or open browsers.

## Step 6 - Self-check and return

- [ ] Format matches the Step 2 table (smallest that works).
- [ ] First thing the reader sees answers the QUESTION.
- [ ] Every value/label/unit/order matches the source. Nothing invented.
- [ ] Derived values labeled.
- [ ] Route M: complete text returned, no files. Route H: file written + exactly one tag.

Then STOP. Do not follow unrelated skills.

## Quick format examples

| User says | Format |
|-----------|--------|
| "compare these 4 DB options" | Markdown table |
| "diagram the auth flow" | Mermaid `sequenceDiagram` |
| "ERD for these tables" | Mermaid `erDiagram` |
| "chart signups by week" (data given) | Cursor: HTML bar/line. Elsewhere: Mermaid `xychart-beta` or table |
| "mock up a settings page" | Cursor: HTML mockup. Elsewhere: describe layout as a table/ASCII box, offer canvas Mode B |
| "map of customers by country" | Not supported -> table by country |
