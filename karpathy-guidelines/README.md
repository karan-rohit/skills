# karpathy-guidelines

Always-on behavioral guidelines that reduce common LLM coding mistakes:
think before coding, simplicity first, surgical changes, goal-driven execution.

Upstream: [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)
(MIT). Local provenance: [`SOURCE.md`](SOURCE.md). Clone used for install:
`~/src/andrej-karpathy-skills`.

## Use it when

You want agents (Cursor, OpenCode, and anything reading `~/skills`) to default to
caution over speculative abstraction — clarifying assumptions, minimal diffs, and
verifiable success criteria.

This skill is **always on** via harness adapters (see below). You do not need to
`@` or `/` invoke it for the guidelines to apply. Naming it only helps when a
harness loads skills on demand and somehow missed the always-on path.

## What is installed (always-on map)

| Harness | Mechanism | Canonical file | Live link |
|---------|-----------|----------------|-----------|
| Cursor | Always-apply user rule | `~/agents/adapters/cursor-rules/karpathy-guidelines.mdc` | `~/.cursor/rules/karpathy-guidelines.mdc` |
| OpenCode | Global `AGENTS.md` | `~/agents/adapters/opencode-AGENTS.md` | `~/.config/opencode/AGENTS.md` |
| Cursor + OpenCode (+ Copilot) | Shared skill | `~/skills/karpathy-guidelines/SKILL.md` | via `~/.cursor/skills` and `~/.agents/skills` → `~/skills` |

`~/agents/install.sh` creates/refreshes the Cursor rule and OpenCode `AGENTS.md`
symlinks. Skills harness links are already covered by the same install script /
`~/skills` README.

## How to invoke

- **Normal:** do nothing — rules / `AGENTS.md` inject the guidelines every session.
- **Explicit:** `use karpathy-guidelines` or `@karpathy-guidelines` if you want the
  skill body loaded on demand as well.

## Layout

```text
~/skills/karpathy-guidelines/
  SKILL.md      # agent-facing skill (shared by harnesses that discover ~/skills)
  README.md     # this file
  SOURCE.md     # upstream URL / version notes

~/agents/adapters/cursor-rules/karpathy-guidelines.mdc   # Cursor always-on
~/agents/adapters/opencode-AGENTS.md                     # OpenCode always-on
~/src/andrej-karpathy-skills/                            # upstream clone (optional after install)
```

## Re-install / refresh links

```bash
# Refresh upstream text into adapters + skill (optional)
cp ~/src/andrej-karpathy-skills/skills/karpathy-guidelines/SKILL.md \
  ~/skills/karpathy-guidelines/SKILL.md
cp ~/src/andrej-karpathy-skills/.cursor/rules/karpathy-guidelines.mdc \
  ~/agents/adapters/cursor-rules/karpathy-guidelines.mdc
# Rebuild OpenCode adapter from CLAUDE.md if you use the header+body layout from install

~/agents/install.sh
~/agents/install.sh --check
```

## Uninstall (e2e — remove always-on everywhere)

Run these in order. After step 6, neither Cursor nor OpenCode should still see
Karpathy guidelines from this install.

### 1. Remove live harness links

```bash
rm -f ~/.cursor/rules/karpathy-guidelines.mdc
rm -f ~/.config/opencode/AGENTS.md
```

If `~/.config/opencode/AGENTS.md` is a **real file** you edited with other
instructions (not a symlink to `~/agents/adapters/opencode-AGENTS.md`), do **not**
`rm` it blindly — delete only the Karpathy sections, or restore from backup.

### 2. Remove the shared skill

```bash
rm -rf ~/skills/karpathy-guidelines
```

Harness skill dirs (`~/.cursor/skills`, `~/.agents/skills`, `~/.copilot/skills`)
are symlinks to `~/skills`, so deleting this folder removes the skill for all of them.

### 3. Remove canonical adapters under `~/agents`

```bash
rm -f ~/agents/adapters/cursor-rules/karpathy-guidelines.mdc
rm -f ~/agents/adapters/opencode-AGENTS.md
```

### 4. Stop `install.sh` from recreating the links

Edit `~/agents/install.sh` and delete the `link_one` lines that mention
`karpathy-guidelines.mdc` and `opencode-AGENTS.md`. Also remove any matching rows
from `~/agents/README.md` if present.

### 5. Drop the catalog entry in `~/skills`

Edit `~/skills/README.md` and remove the `karpathy-guidelines` row from the
catalog table (if you added one).

### 6. Optional: remove the upstream clone

```bash
rm -rf ~/src/andrej-karpathy-skills
```

Only needed if nothing else uses that clone.

### 7. Verify nothing remains

```bash
# Should print nothing (or only unrelated hits)
ls ~/.cursor/rules/karpathy-guidelines.mdc 2>/dev/null
ls ~/.config/opencode/AGENTS.md 2>/dev/null
ls ~/skills/karpathy-guidelines 2>/dev/null
ls ~/agents/adapters/cursor-rules/karpathy-guidelines.mdc 2>/dev/null
ls ~/agents/adapters/opencode-AGENTS.md 2>/dev/null

rg -n 'karpathy-guidelines|opencode-AGENTS' ~/agents/install.sh ~/agents/README.md ~/skills/README.md 2>/dev/null || true
```

Also check Cursor **Settings → Rules**: `karpathy-guidelines` should be gone.
This install does **not** write Cursor UI “User Rules”; if you pasted the text
there manually, delete it in the UI separately.

### 8. Restart sessions

Start a new Cursor agent chat and a new OpenCode session so cached instruction
snapshots drop the old text.

## Limitations

- Bias toward caution over speed; for trivial one-liners, judgment still applies.
- OpenCode global file is currently dedicated to these guidelines (plus a short
  local header). Extra global OpenCode policy belongs in the same adapter file.
- Cursor project rules in a repo’s `.cursor/rules/` are separate; this install is
  user-level only.
- Updating upstream: pull `~/src/andrej-karpathy-skills` and re-copy into
  `SKILL.md` / `.mdc` / `opencode-AGENTS.md` as in “Re-install / refresh links”.
