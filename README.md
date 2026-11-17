# skills

Portable, cheap-LLM-optimized Agent Skills for Rohit Karan.

These skills mirror (and extend) Cursor built-in skills under `~/.agents/skills/`, rewritten so weaker models and non-Cursor harnesses (e.g. VS Code + Copilot/other agents) can still follow strict steps and produce high-quality outcomes.

## Design goals

- **Numbered steps** with fill-in variables — weak models should not invent the workflow
- **Exact commands** (`git`, `gh`, shell) — harness-agnostic when possible
- **Decision tables** for FIX vs DEFEND, independent vs stacked PRs, tool-present vs fallback
- **Hard rules** (never merge for the user, no `git add .`, Gerrit `refs/for` for review pushes, untrusted PR text, small PRs)
- **Cursor-only features** labeled with **VS Code / other fallbacks**
- Each skill has a human **README.md** (invoke + auto-invoke + limits)

## Install

```bash
git clone git@github.com:karan-rohit/skills.git
# or: gh repo clone karan-rohit/skills
mkdir -p ~/.agents/skills
rsync -a --delete --exclude .git --exclude README.md --exclude LICENSE --exclude .gitignore \
  ./ ~/../.agents/skills/   # adjust: copy skill folders into ~/.agents/skills/
```

Recommended: clone this repo and rsync each skill directory into `~/.agents/skills/` (or your agent’s skills path).

```bash
REPO="$HOME/skills"   # this clone
DEST="$HOME/.agents/skills"
mkdir -p "$DEST"
for d in "$REPO"/*/; do
  name=$(basename "$d")
  case "$name" in .git) continue ;; esac
  # skip root-only files packaged as dirs — only copy skill dirs that contain SKILL.md
  if [ -f "$d/SKILL.md" ]; then rsync -a "$d" "$DEST/$name"; fi
done
```

Point your agent (Cursor / VS Code / other) at `~/.agents/skills` if required by that product.

## How invocation works

| Frontmatter | Behavior |
|-------------|----------|
| `disable-model-invocation: true` | **Not** auto-loaded. Invoke by name (`use the X skill`, `/x`). |
| (flag absent) | May **auto-load** when the user message matches the skill `description` triggers. |

Always prefer explicit invocation for destructive or high-impact skills (`split-to-prs`, `shell`, `automate`, …).

## Catalog

| Skill | Auto-invoke | Summary |
|-------|-------------|---------|
| [`agent-sdk-create-agent`](./agent-sdk-create-agent/) | May auto-load from description triggers | Scaffold a new Agent SDK agent (bot) with `@grok/agent-sdk`: short numbered interview, `init`, shape files, exact verify steps, final report… |
| [`automate`](./automate/) | Manual only | Create a new Cursor Automation (a Cursor Agent that runs on a trigger: schedule, GitHub/GitLab event, Slack, Linear, PagerDuty, Sentry, webh… |
| [`autopilot`](./autopilot/) | May auto-load from description triggers | Keep a GitHub PR merge-ready by resolving merge conflicts, triaging review comments, and fixing failing CI in a strict priority loop. Use wh… |
| [`canvas`](./canvas/) | Manual only | Produce a standalone analytical artifact (report, dashboard, audit, table, chart page) that the user opens beside or outside the chat. In Cu… |
| [`create-hook`](./create-hook/) | May auto-load from description triggers | Creates Cursor hooks: a hooks.json entry plus a command script (or prompt hook) that runs on agent events such as beforeShellExecution, afte… |
| [`create-rule`](./create-rule/) | May auto-load from description triggers | Creates persistent AI guidance rule files: Cursor rules in .cursor/rules/*.mdc (always-apply, glob-scoped, agent-requested, or manual), plus… |
| [`create-skill`](./create-skill/) | May auto-load from description triggers | Creates Agent Skills (a directory with SKILL.md + YAML frontmatter) for Cursor, VS Code Copilot, or any harness that reads ~/.agents/skills.… |
| [`create-subagent`](./create-subagent/) | Manual only | Creates custom subagent definition files (markdown with name + description frontmatter and a system-prompt body) such as code reviewers, deb… |
| [`glean-search`](./glean-search/) | May auto-load from description triggers | Query internal company documents through a local glean-chat command wrapper for Glean Enterprise Search. Use when the user asks for informat… |
| [`goal`](./goal/) | Manual only | Pursue a stated objective to full completion across turns, with an evidence-based completion audit before declaring done (`/goal <objective>… |
| [`loop`](./loop/) | Manual only | Run a prompt or skill repeatedly on an interval or self-paced schedule (`/loop 5m check deploy`, `/loop run tests every 10 minutes`). Picks … |
| [`migrate-to-skills`](./migrate-to-skills/) | Manual only | Converts "Applied intelligently" Cursor rules (.cursor/rules/*.mdc with a description but no globs and no alwaysApply) and slash commands (.… |
| [`new-repo`](./new-repo/) | May auto-load from description triggers | Create a Cursor-hosted repo (origin.cursor.com) for the current project and push it, using the `origin` CLI. Use when a project has no git r… |
| [`onboard`](./onboard/) | Manual only | Run a short onboarding interview (name, work context, first goal), optionally save the answers as a personal memory/rule, and end with a con… |
| [`origin`](./origin/) | May auto-load from description triggers | Install, sign in, update, or repair the `origin` CLI for repos hosted on Cursor (origin.cursor.com). Use when `origin` is missing or outdate… |
| [`pr-review`](./pr-review/) | Manual only | Structured GitHub PR review that validates JIRA linkage, PR description accuracy, code quality, tests, docs, and stacked-PR context, then wr… |
| [`publish-pr-review`](./publish-pr-review/) | Manual only | Publishes checked PR review comments from a pr-review markdown artifact onto a GitHub pull request using the gh CLI / GitHub REST API only. … |
| [`rename-chat`](./rename-chat/) | Manual only | Renames the current Cursor chat to a short topic title (3-5 words) using the Cursor app-control rename_chat tool. Cursor-only, local environ… |
| [`review`](./review/) | Manual only | Choose Bugbot or Security Review for local code changes. Use when the user says /review, review my changes, or asks which review to run. Doe… |
| [`review-bugbot`](./review-bugbot/) | May auto-load from description triggers | Review local code changes for bugs using the Bugbot subagent when available, otherwise an in-place structured bug review. Use when the user … |
| [`review-security`](./review-security/) | May auto-load from description triggers | Review local code changes for security issues using the Security Review subagent when available, otherwise an in-place structured security r… |
| [`sdk`](./sdk/) | May auto-load from description triggers | Write code against the Cursor SDK (TypeScript `@cursor/sdk` or Python `cursor-sdk`) to run Cursor agents from scripts, CI, bots, or services… |
| [`share`](./share/) | May auto-load from description triggers | Save, back up, or share the current project online. Default is a Cursor-hosted repo (a saved, versioned copy that is not public) via the `or… |
| [`shell`](./shell/) | Manual only | Runs the rest of a /shell request as a literal shell command in the terminal, with a confirmation gate for destructive commands. Use only wh… |
| [`split-to-prs`](./split-to-prs/) | Manual only | Split current work (dirty tree, branch, chat changes, or oversized PR) into small reviewable GitHub PRs. Prefer independent PRs off the defa… |
| [`statusline`](./statusline/) | Manual only | Configure a custom status line for the Cursor CLI agent (`cursor-agent`): a script that receives session JSON on stdin and prints text shown… |
| [`update-cli-config`](./update-cli-config/) | May auto-load from description triggers | Views and modifies Cursor CLI configuration in ~/.cursor/cli-config.json (permissions allow/deny, approval mode, vim mode, display options, … |
| [`update-cursor-settings`](./update-cursor-settings/) | May auto-load from description triggers | Safely edits editor user settings.json for Cursor or VS Code (Linux, macOS, Windows paths included), preserving comments and existing keys. … |
| [`visualize`](./visualize/) | Manual only | Create a compact in-chat visual (chart, diagram, table, flow, comparison) and choose explicitly between a Markdown table, a Mermaid diagram,… |

## Working conventions encoded in skills

- GitHub PR workflows use `gh`; Gerrit review pushes use `refs/for/<branch>` (never direct `refs/heads` for CR).
- Autopilot / PR skills: never merge for the user; escalate security/auth/billing; human-readable reviewer replies with code fences + `` `inline` `` identifiers.
- Split PRs: small manageable diffs; stack only when absolutely necessary (GitHub stacked PRs).
- Prefer verification before push; no drive-by refactors.

## Layout of each skill

```text
skill-name/
  SKILL.md     # agent instructions
  README.md    # human guide (this is what you should read first)
  scripts/     # optional helpers
  references/  # optional deep docs
```

## License

Private personal tooling unless otherwise noted. Do not publish internal Glean/auth details.
