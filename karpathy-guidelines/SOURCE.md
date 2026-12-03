# Source

- **Upstream:** https://github.com/multica-ai/andrej-karpathy-skills
- **Upstream paths used:**
  - `skills/karpathy-guidelines/SKILL.md`
  - `.cursor/rules/karpathy-guidelines.mdc`
  - `CLAUDE.md` (body of OpenCode `AGENTS.md` adapter)
- **Local clone:** `~/src/andrej-karpathy-skills`
- **License:** MIT
- **Installed:** 2026-12-03 (shallow clone of `main`)

To refresh content from upstream:

```bash
git -C ~/src/andrej-karpathy-skills pull --ff-only
cp ~/src/andrej-karpathy-skills/skills/karpathy-guidelines/SKILL.md \
  ~/skills/karpathy-guidelines/SKILL.md
cp ~/src/andrej-karpathy-skills/.cursor/rules/karpathy-guidelines.mdc \
  ~/agents/adapters/cursor-rules/karpathy-guidelines.mdc
# Rebuild ~/agents/adapters/opencode-AGENTS.md from CLAUDE.md (keep local header)
~/agents/install.sh
```
