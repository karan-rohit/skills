# diagram-design

Creates **branded, editorial diagrams** as one self-contained HTML file (inline SVG).
Fifty-four visual types, optional PNG/SVG/PDF export, and import from draw.io, Mermaid,
Excalidraw, or PlantUML.

Upstream: [cathrynlavery/diagram-design](https://github.com/cathrynlavery/diagram-design)
(v2.6 MIT). Local provenance: [`SOURCE.md`](SOURCE.md).

## Use it when

You want a real diagram file (architecture, sequence, flowchart, process, charts, …),
or you say `/diagram-design`, or you want to redraw/import Mermaid / draw.io /
Excalidraw / PlantUML into this design system.

**Not for:** ascii sketches, tables that already communicate the point, or in-chat-only
Mermaid when you do not want an HTML file.

## How to invoke

- `/diagram-design architecture of frontend, API, Redis, Postgres`
- `Draw a sequence diagram of login with token refresh on 401`
- `Redraw this Mermaid as a proper diagram` (paste fence or path)
- `Onboard diagram-design to https://example.com` (brand tokens)

Auto-invocation is on (no `disable-model-invocation`). The skill may load when the
message matches diagram / architecture / flowchart / import triggers in the description.
Prefer naming it when you want this HTML design system instead of a quick Mermaid fence.

## What the agent does

Numbered Steps 0→8 in `SKILL.md`:

0. Resolve `SKILL_DIR` + style-guide / profile gate  
1. Choose mode (`new` / `import` / `export` / `onboard` / `doctor` / `report`)  
2. Pick semantic pattern + visual type + size/detail dials  
3. Read only the required `references/*` files  
4. Copy a template from `assets/` and redraw  
5. Run `scripts/self_check.py` + `scripts/verify_geometry.py` until clean  
6. Render a scratch PNG and visually inspect (if Playwright is available)  
7. Taste gate  
8. Hand you the HTML path + optional export  

## Layout

```text
diagram-design/
  SKILL.md              # cheap-model execution playbook (agent-loaded)
  README.md             # this file (human)
  SOURCE.md             # upstream URL / version / update notes
  assets/               # templates + example HTML (light/dark/full/…)
  references/           # style guide, type specs, import/export, budgets
  scripts/              # extractors, self_check, verify_geometry, exporters
```

## Needs

- Python 3 on `PATH`
- For PNG preview/export: Playwright + browser (`scripts/export_png.py`)
- Network only if you choose URL-based brand onboarding (see upstream privacy docs)

## Rules to know

- Default complexity budget: ≤9 nodes, ≤12 arrows, ≤2 accent focals (split if larger).
- Orthogonal connectors only; 4px grid; accent is editorial signal, not decoration.
- Import extracts content then **redraws** — it does not restyle the source file in place.
- First diagram in a project with default tokens: the agent should ask before customizing.

## Update from upstream

```bash
git clone --depth 1 https://github.com/cathrynlavery/diagram-design.git /tmp/diagram-design-src
rsync -a /tmp/diagram-design-src/skills/diagram-design/assets/   ~/skills/diagram-design/assets/
rsync -a /tmp/diagram-design-src/skills/diagram-design/scripts/ ~/skills/diagram-design/scripts/
# Merge references carefully; keep local SKILL.md / README.md / SOURCE.md unless you intend to replace them
```

Or: `npx skills update diagram-design` if you installed via the skills CLI into another root —
this repo’s canonical copy is `~/skills/diagram-design`.
