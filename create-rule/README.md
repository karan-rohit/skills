# create-rule

## What it does
Walks an AI through creating a persistent rule file: a Cursor `.cursor/rules/*.mdc` rule, a VS Code Copilot instructions file (`.github/copilot-instructions.md` or `.github/instructions/*.instructions.md`), or a generic `AGENTS.md`. It picks the rule type (always / glob / agent-requested / manual), checks for duplicates, writes the file from a template, and verifies it.

## When to invoke
- You want the AI to always follow some convention in a repo.
- You want a rule that only applies to certain files (e.g. `**/*.ts`).
- You are unsure whether to write `.mdc`, `copilot-instructions.md`, or `AGENTS.md`.

## Auto-invocation cases
Auto-invoked (no `disable-model-invocation`). The description should load this skill when you say things like: "create a rule", "add coding standards", "set up project conventions", "file-specific rule", "write an .mdc file", or mention `.cursor/rules`, `AGENTS.md`, `copilot-instructions`.

## How to invoke
- `/create-rule always use pnpm, never npm, in this repo`
- `Use the create-rule skill: for backend/**/*.py enforce type hints`
- `Make a Copilot instructions file for our React conventions` (auto-triggered)

## Inputs / outputs
- Input: the convention (text or inferred from chat), scope, optional glob patterns, harness.
- Output: one new rule file at the path chosen in Step 4, plus a short report. Nothing is committed.

## Limitations
- Cursor `.mdc` details are Cursor-specific. VS Code path/frontmatter names (`applyTo`, `.github/instructions/`) are accurate as of writing; if VS Code does not pick the file up, check current VS Code docs.
- Does not edit Cursor "User Rules" stored in the Cursor app UI (not a file).
- Does not migrate old rules (use `migrate-to-skills`).
