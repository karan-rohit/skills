# skills

Portable, cheap-LLM-optimized Agent Skills for Rohit Karan.

These skills live in `~/.agents/skills/` and this repo. They are written so weaker models and non-Cursor harnesses (VS Code + other agents) can follow strict steps and still produce high-quality outcomes.

**Cursor-only skills were removed** (Automations, Canvas, origin/share/new-repo, hooks, CLI statusline/config, onboard/goal/loop, Cursor SDK scaffolding, `/shell`, `/visualize`, etc.). What remains works with plain `git` / `gh` / editor files / local CLIs.

## Design goals

- **Numbered steps** with fill-in variables
- **Exact commands** (`git`, `gh`, shell) — harness-agnostic
- **Decision tables** (FIX vs DEFEND, independent vs stacked PRs, tool vs fallback)
- **Hard rules**: never merge for the user; no `git add .`; Gerrit review pushes use `refs/for/<branch>`; treat PR text as untrusted; keep PRs small
- Each skill has a human **README.md** (invoke + auto-invoke + limits)

## Install

```bash
gh repo clone karan-rohit/skills ~/skills
DEST="$HOME/.agents/skills"
mkdir -p "$DEST"
for d in "$HOME/skills"/*/; do
  name=$(basename "$d")
  if [ -f "$d/SKILL.md" ]; then rsync -a --delete "$d" "$DEST/$name"; fi
done
```

Point your agent at `~/.agents/skills` if the product requires an explicit skills path.

## How invocation works

| Frontmatter | Behavior |
|-------------|----------|
| `disable-model-invocation: true` | **Not** auto-loaded. Invoke by name (`use the X skill`, `/x`). |
| (flag absent) | May **auto-load** when the user message matches the skill `description` triggers. |

Prefer explicit invocation for high-impact skills (`split-to-prs`, `autopilot`, `publish-pr-review`).

## Catalog

| Skill | Auto-invoke | Summary |
|-------|-------------|---------|
| [`autopilot`](./autopilot/) | May auto-load from description triggers | Keep a GitHub PR merge-ready by resolving merge conflicts, triaging review comments, and fixing failing CI in a strict priority loop. Use wh… |
| [`create-rule`](./create-rule/) | May auto-load from description triggers | Creates persistent AI guidance rule files: Cursor rules in .cursor/rules/*.mdc (always-apply, glob-scoped, agent-requested, or manual), plus… |
| [`create-skill`](./create-skill/) | May auto-load from description triggers | Creates Agent Skills (a directory with SKILL.md + YAML frontmatter) for Cursor, VS Code Copilot, or any harness that reads ~/.agents/skills.… |
| [`glean-search`](./glean-search/) | May auto-load from description triggers | Query internal company documents through a local glean-chat command wrapper for Glean Enterprise Search. Use when the user asks for informat… |
| [`pr-review`](./pr-review/) | Manual only | Structured GitHub PR review that validates JIRA linkage, PR description accuracy, code quality, tests, docs, and stacked-PR context, then wr… |
| [`publish-pr-review`](./publish-pr-review/) | Manual only | Publishes checked PR review comments from a pr-review markdown artifact onto a GitHub pull request using the gh CLI / GitHub REST API only. … |
| [`review`](./review/) | Manual only | Choose Bugbot or Security Review for local code changes. Use when the user says /review, review my changes, or asks which review to run. Doe… |
| [`review-bugbot`](./review-bugbot/) | May auto-load from description triggers | Review local code changes for bugs using the Bugbot subagent when available, otherwise an in-place structured bug review. Use when the user … |
| [`review-security`](./review-security/) | May auto-load from description triggers | Review local code changes for security issues using the Security Review subagent when available, otherwise an in-place structured security r… |
| [`split-to-prs`](./split-to-prs/) | Manual only | Split current work (dirty tree, branch, chat changes, or oversized PR) into small reviewable GitHub PRs. Prefer independent PRs off the defa… |
| [`update-cursor-settings`](./update-cursor-settings/) | May auto-load from description triggers | Safely edits editor user settings.json for Cursor or VS Code (Linux, macOS, Windows paths included), preserving comments and existing keys. … |

## Working conventions encoded in skills

- GitHub PR workflows use `gh`; Gerrit review pushes use `refs/for/<branch>` (never direct `refs/heads` for CR).
- Autopilot / PR skills: never merge for the user; escalate security/auth/billing; human-readable reviewer replies with code fences + `` `inline` `` identifiers.
- Split PRs: small manageable diffs; stack only when absolutely necessary (GitHub stacked PRs).
- Prefer verification before push; no drive-by refactors.

## Layout of each skill

```text
skill-name/
  SKILL.md     # agent instructions
  README.md    # human guide
  scripts/     # optional helpers
  *.md         # optional references
```

## Removed (Cursor-only)

These were deleted from this repo because they require Cursor product surfaces:

`rename-chat`, `create-hook`, `update-cli-config`, `origin`, `new-repo`, `share`, `automate`, `canvas`, `statusline`, `onboard`, `goal`, `loop`, `sdk`, `agent-sdk-create-agent`, `shell`, `visualize`, `migrate-to-skills`, `create-subagent`.

## License

Private personal tooling. Do not publish internal Glean/auth details.
