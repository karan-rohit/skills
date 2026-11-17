# visualize

## What
Produces a compact in-chat visual and forces an explicit choice: **Markdown table**, **Mermaid**, or **inline HTML** (Cursor only). Never invents data.

Bundled: `references/` (`foundations, charts, components, diagrams, mockups, art, catalog` .md), copied from Cursor. They govern inline HTML (`vis-*` host classes, D3 marker). They are only needed on the Cursor HTML route.

## When invoke
Manually as `/visualize` (or "use the visualize skill") when the user wants a quick chart/diagram/comparison inside the conversation. `disable-model-invocation: true`, so it will not auto-load.

## Auto-invoke cases
None automatic. Good triggers for the user to invoke it:
- "diagram this flow / schema / architecture"
- "compare X, Y, Z in a table"
- "chart these numbers"
- Explaining a mechanism or sequence visually
For a durable, shareable analytical report use the `canvas` skill instead.

## Examples
- `/visualize ERD for users, orders, order_items`
- `/visualize compare Postgres vs MySQL vs SQLite for this project`
- `/visualize bar chart of these monthly costs: Jan 120, Feb 150, Mar 90`

## Limits
- Inline HTML requires Cursor's host (store dir + `<cursor-content>` tag). In VS Code/other it degrades to Mermaid / Markdown table, or points to canvas Mode B (standalone HTML).
- No geographic maps.
- No network/CDN/external assets in HTML.
- Mermaid rendering depends on the viewer (GitHub, VS Code Markdown preview with a Mermaid extension).
- Data must be supplied or obtainable; missing data = it asks, not guesses.
