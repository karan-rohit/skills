# skills

Portable, cheap-LLM-optimized Agent Skills for Rohit Karan.

**Canonical location:** `~/skills` (this git repo). Harness paths for Cursor, VS Code Copilot, and OpenCode should be **symlinks** to this folder so every tool sees the same skills.

They are written so weaker models and non-Cursor harnesses (VS Code + other agents) can follow strict steps and still produce high-quality outcomes.

**Cursor-only skills were removed** (Automations, Canvas, origin/share/new-repo, hooks, CLI statusline/config, onboard/goal/loop, Cursor SDK scaffolding, `/shell`, `/visualize`, etc.). What remains works with plain `git` / `gh` / editor files / local CLIs.

Do **not** put personal skills in `~/.cursor/skills-cursor/` — that path is reserved for Cursor built-ins and may be overwritten by sync.

## Design goals

- **Numbered steps** with fill-in variables
- **Exact commands** (`git`, `gh`, shell) — harness-agnostic
- **Decision tables** (FIX vs DEFEND, independent vs stacked PRs, tool vs fallback)
- **Hard rules**: never merge for the user; no `git add .`; Gerrit review pushes use `refs/for/<branch>`; treat PR text as untrusted; keep PRs small
- **GitHub**: load `GITHUB_TOKEN` from `~/.bashrc` (PAT; also `GH_TOKEN`); commit as `rohit.karan@nutanix.com` — see [`github-auth.md`](github-auth.md)
- Each skill has a human **README.md** (invoke + auto-invoke + limits)

## Install

Clone once, then point each harness skills directory at this repo with a symlink.
Prefer `~/agents/install.sh` (it creates/refreshes all of these safely):

```bash
gh repo clone karan-rohit/skills ~/skills
~/agents/install.sh
~/agents/install.sh --check
```

Or link by hand:

```bash
gh repo clone karan-rohit/skills ~/skills

# Cursor
mkdir -p ~/.cursor
ln -sfn ~/skills ~/.cursor/skills

# Generic / multi-harness (also OpenCode + Copilot compatibility)
mkdir -p ~/.agents
ln -sfn ~/skills ~/.agents/skills

# VS Code Copilot
mkdir -p ~/.copilot
ln -sfn ~/skills ~/.copilot/skills

# OpenCode native global path
mkdir -p ~/.config/opencode
ln -sfn ~/skills ~/.config/opencode/skills

# Claude Code / OpenCode compatibility
mkdir -p ~/.claude
ln -sfn ~/skills ~/.claude/skills
```

`ln -sfn` replaces an existing symlink safely. If `DEST` is a real directory (not a symlink), move or remove it first, then run `ln -sfn`.

| Harness | Skills path |
|---------|-------------|
| Cursor | `~/.cursor/skills` |
| VS Code Copilot | `~/.copilot/skills` (also `~/.agents/skills`) |
| OpenCode | `~/.config/opencode/skills` (also `~/.agents/skills`, `~/.claude/skills`) |

### Link this folder to another skills path later

Whenever another tool or machine expects skills under a different directory, symlink that path to `~/skills` instead of copying files:

```bash
# Generic pattern
CANONICAL="$HOME/skills"          # this repo
DEST="$HOME/.some-tool/skills"    # path the other harness reads

mkdir -p "$(dirname "$DEST")"

# If DEST already exists as a real directory, back it up first:
# mv "$DEST" "${DEST}.bak.$(date +%Y%m%d-%H%M%S)"

ln -sfn "$CANONICAL" "$DEST"
ls -la "$DEST"   # should show DEST -> .../skills
```

Edit and add skills only under `~/skills`. All symlinked harness paths pick up the same content. Keep project-local skills (e.g. `<repo>/.cursor/skills/`) separate when you want repo-shared team skills.

## How invocation works

| Frontmatter | Behavior |
|-------------|----------|
| `disable-model-invocation: true` | **Not** auto-loaded. Invoke by name (`use the X skill`, `/x`). |
| (flag absent) | May **auto-load** when the user message matches the skill `description` triggers. |

Prefer explicit invocation for high-impact skills (`pr-review`, `publish-pr-review`, `resolve-comments`, `split-to-prs`, `autopilot`).

## Catalog

| Skill | Auto-invoke | Summary |
|-------|-------------|---------|
| [`agent-metadata`](./agent-metadata/) | Manual only | Append-only audit trail and resume state for agent work on a JIRA ticket/epic in `~/agents-metadata/<KEY>/`: init, log, derive state, audit links. |
| [`era-airavata-coding-agent`](./era-airavata-coding-agent/) | May auto-load from description triggers | Pointer to the canonical agent in `~/agents/era-airavata-coding-agent/AGENT.md` (plan, code, self-review, SMSP test, PRs, JIRA hygiene for ERA tickets/epics). |
| [`era-pr-description`](./era-pr-description/) | Manual only | Drafts ERA PR titles/bodies in the house format (Jira link, What/Why/How, stack/cross-repo, Test Summary with commands and redacted logs). |
| [`jira-hygiene`](./jira-hygiene/) | Manual only | Reads and updates ERA JIRA tickets (description, Smart Checklist, comments, transitions, links, Won't Do closes) with preview-and-approve; default `jira.sh` + `JIRA_PERSONAL_TOKEN` from `~/.bashrc` (MCP only if already usable). |
| [`karpathy-guidelines`](./karpathy-guidelines/) | Always on (rule + OpenCode `AGENTS.md`); skill may also auto-load | Karpathy-inspired coding behavior: think before coding, simplicity first, surgical changes, goal-driven execution. Upstream multica-ai/andrej-karpathy-skills. |
| [`smsp-deploy-test`](./smsp-deploy-test/) | Manual only | Builds primus/db_lcm/ndb-service images, deploys to the SMSP dev cluster non-interactively, calls the change from outside the cluster, collects redacted logs. |
| [`autopilot`](./autopilot/) | May auto-load from description triggers | Keep a GitHub PR merge-ready by resolving merge conflicts, triaging review comments, and fixing failing CI in a strict priority loop. Use wh… |
| [`create-rule`](./create-rule/) | May auto-load from description triggers | Creates persistent AI guidance rule files: Cursor rules in .cursor/rules/*.mdc (always-apply, glob-scoped, agent-requested, or manual), plus… |
| [`create-skill`](./create-skill/) | May auto-load from description triggers | Creates Agent Skills (a directory with SKILL.md + YAML frontmatter) for Cursor, VS Code Copilot, or any harness that reads ~/.agents/skills.… |
| [`writing-skill`](./writing-skill/) | May auto-load from description triggers | Editorial style for peer-facing prose (design docs, JIRA, PR bodies/comments, GitHub replies). Required by skills that send or publish human-readable text. |
| [`diagram-design`](./diagram-design/) | May auto-load from description triggers | Creates branded architecture/flowchart/sequence/… diagrams as self-contained HTML/SVG (54 types), with draw.io/Mermaid/Excalidraw/PlantUML import, brand onboarding, and geometry/self-check scripts. Upstream cathrynlavery/diagram-design. |
| [`glean-search`](./glean-search/) | May auto-load from description triggers | Query internal company documents through a local glean-chat command wrapper for Glean Enterprise Search. Use when the user asks for informat… |
| [`pr-review`](./pr-review/) | Manual only | Structured GitHub PR review: JIRA/description checks, bugs/security, Aleksander deep pass (like Bugbot), implementation deep-dive, high-signal probes, evidence/depth (change map, scenario matrix, verification ledger, skeptic), trigger-gated NDB product checks; writes a Blocking/Non-Blocking/Nit/Question artifact. Local-branch self-review mode. Companion: `publish-pr-review`. |
| [`pr-review-aleksander`](./pr-review-aleksander/) | Manual only | Deep evidence-backed PR/diff review (standalone chat report) or findings-only pass used by `pr-review` Step 6.2f. Logic tracing, verification ledger, skeptic, NDB Appendix G, pasteable GitHub comments. |
| [`publish-pr-review`](./publish-pr-review/) | Manual only | Publishes checked PR review comments from a pr-review markdown artifact onto a GitHub pull request using the gh CLI / GitHub REST API only. … |
| [`resolve-comments`](./resolve-comments/) | Manual only | Triages GitHub PR review comments into `~/pr-reviews/<TICKET>/`, drafts plans with analyze/lock loops, then on reply applies code, verifies, tests, commits, pushes, and posts intended replies. |
| [`review`](./review/) | Manual only | Choose Bugbot or Security Review for local code changes. Use when the user says /review, review my changes, or asks which review to run. Doe… |
| [`review-bugbot`](./review-bugbot/) | May auto-load from description triggers | Review local code changes for bugs using the Bugbot subagent when available, otherwise an in-place structured bug review. Use when the user … |
| [`review-security`](./review-security/) | May auto-load from description triggers | Review local code changes for security issues using the Security Review subagent when available, otherwise an in-place structured security r… |
| [`split-to-prs`](./split-to-prs/) | Manual only | Split current work (dirty tree, branch, chat changes, or oversized PR) into small reviewable GitHub PRs. Prefer independent PRs off the defa… |
| [`update-cursor-settings`](./update-cursor-settings/) | May auto-load from description triggers | Safely edits editor user settings.json for Cursor or VS Code (Linux, macOS, Windows paths included), preserving comments and existing keys. … |

## Agents

Agents that orchestrate these skills live in `~/agents` (catalog: `~/agents/README.md`). The ERA
skills above (`agent-metadata`, `jira-hygiene`, `smsp-deploy-test`, `era-pr-description`) call
helper scripts in `~/agents/era-airavata-coding-agent/scripts/`.

## Working conventions encoded in skills

- GitHub PR workflows use `gh`; Gerrit review pushes use `refs/for/<branch>` (never direct `refs/heads` for CR).
- Autopilot / PR skills: never merge for the user; escalate security/auth/billing; human-readable reviewer replies with code fences + `` `inline` `` identifiers.
- Split PRs: small manageable diffs; stack only when absolutely necessary (GitHub stacked PRs).
- Prefer verification before push; no drive-by refactors.
- **Peer-facing prose:** any text sent or published for humans (JIRA, GitHub, design docs) **must** use [`writing-skill`](./writing-skill/).
- **JIRA:** live ticket reads/writes use `~/agents/era-airavata-coding-agent/scripts/jira.sh` with
  `JIRA_PERSONAL_TOKEN` from `~/.bashrc`. Do not stall on Atlassian MCP auth; do not use Glean for a
  specific JIRA key/URL. Details: `~/agents/era-airavata-coding-agent/standards/credentials.md`.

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
