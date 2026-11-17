#!/usr/bin/env python3
"""Migrate Cursor rules (.cursor/rules/*.mdc, 'applied intelligently' only) and
slash commands (.cursor/commands/*.md) to Agent Skills (.cursor/skills/<name>/SKILL.md).

Body content is copied byte-for-byte. Originals are moved to a backup dir (undoable).

Usage:
  migrate_to_skills.py --root <workspace> [--scope project|user|both]            # dry run
  migrate_to_skills.py --root <workspace> --scope both --apply                   # do it
  migrate_to_skills.py --undo <backup_dir>/manifest.json                         # restore
"""
import argparse, json, os, re, shutil, sys, time
from pathlib import Path

HOME = Path.home()
SKIP_DIRS = {"node_modules", ".git", ".venv", "venv", "__pycache__", "dist", "build", ".next", "target"}
IGNORED_PREFIXES = [HOME / ".cursor" / "worktrees", HOME / ".cursor" / "skills-cursor"]


def read(p):  # preserve line endings exactly
    with open(p, "r", encoding="utf-8", newline="") as f:
        return f.read()


def write(p, s):
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="") as f:
        f.write(s)


def ignored(p):
    rp = p.resolve()
    return any(str(rp).startswith(str(x)) for x in IGNORED_PREFIXES)


def walk_cursor_dirs(root):
    """Yield every directory named .cursor under root (pruned)."""
    for dp, dn, _ in os.walk(root):
        dn[:] = [d for d in dn if d not in SKIP_DIRS and d != "worktrees" or d == ".cursor"]
        if os.path.basename(dp) == ".cursor":
            yield Path(dp)
            dn[:] = []


def slug(stem):
    s = re.sub(r"[^a-z0-9]+", "-", stem.lower()).strip("-")[:64].strip("-")
    return s or "unnamed"


def split_frontmatter(text):
    """Return (frontmatter_lines, body) or (None, text). Body is verbatim."""
    m = re.match(r"---[ \t]*\r?\n", text)
    if not m:
        return None, text
    pos = m.end()
    lines = []
    while pos < len(text):
        nl = text.find("\n", pos)
        end = len(text) if nl < 0 else nl + 1
        line = text[pos:end]
        if re.match(r"---[ \t]*\r?\n?$", line):
            return lines, text[end:]
        lines.append(line)
        pos = end
    return None, text


def parse_rule(text):
    fm, body = split_frontmatter(text)
    if fm is None:
        return None
    desc_block, has_globs, always = [], False, False
    i = 0
    while i < len(fm):
        line = fm[i]
        k = re.match(r"([A-Za-z_]+):[ \t]*(.*?)\r?\n?$", line)
        if k:
            key, val = k.group(1), k.group(2)
            if key == "description":
                desc_block = [line]
                j = i + 1
                while j < len(fm) and re.match(r"[ \t]+\S", fm[j]):
                    desc_block.append(fm[j]); j += 1
                i = j
                continue
            if key == "globs" and val.strip() not in ("", "[]", '""', "''") and not val.strip().startswith("#"):
                has_globs = True
            if key == "alwaysApply" and val.strip().lower().startswith("true"):
                always = True
        i += 1
    return desc_block, has_globs, always, body


def first_heading(text):
    for line in text.splitlines():
        s = line.strip()
        if s:
            return re.sub(r"^#+\s*", "", s).strip()
    return ""


def collect(root, scope):
    items, seen = [], set()
    def add(kind, src, skills_root):
        rp = src.resolve()
        if rp in seen or ignored(src):
            return
        seen.add(rp)
        items.append({"kind": kind, "src": src, "skills_root": skills_root})
    if scope in ("project", "both"):
        for cdir in walk_cursor_dirs(root):
            if cdir == HOME / ".cursor":
                continue  # handled by user scope
            for f in sorted((cdir / "rules").glob("*.mdc")):
                add("rule", f, cdir / "skills")
            for f in sorted((cdir / "commands").glob("*.md")):
                add("command", f, cdir / "skills")
    if scope in ("user", "both"):
        for f in sorted((HOME / ".cursor" / "commands").glob("*.md")):
            add("command", f, HOME / ".cursor" / "skills")
    return items


def plan(item):
    src = item["src"]; text = read(src); stem = src.stem
    name = slug(stem)
    dest = item["skills_root"] / name / "SKILL.md"
    res = {"kind": item["kind"], "src": str(src), "dest": str(dest), "name": name, "status": "migrate", "content": None, "note": ""}
    if name != stem:
        res["note"] = f"name sanitized from {stem!r}"
    if item["kind"] == "rule":
        parsed = parse_rule(text)
        if parsed is None:
            res["status"] = "skip: no frontmatter"; return res
        desc_block, has_globs, always, body = parsed
        if not desc_block:
            res["status"] = "skip: no description"; return res
        if has_globs:
            res["status"] = "skip: has globs (file-scoped rule)"; return res
        if always:
            res["status"] = "skip: alwaysApply true"; return res
        res["content"] = "---\nname: " + name + "\n" + "".join(l if l.endswith("\n") else l + "\n" for l in desc_block) + "---\n" + body
    else:
        desc = first_heading(text) or name
        res["content"] = "---\nname: " + name + "\ndescription: " + json.dumps(desc, ensure_ascii=False) + "\ndisable-model-invocation: true\n---\n\n" + text
    if dest.exists():
        res["status"] = "skip: destination exists"
    return res


def undo(manifest_path):
    m = json.loads(Path(manifest_path).read_text())
    for e in m["entries"]:
        orig, bak, dest = Path(e["src"]), Path(e["backup"]), Path(e["dest"])
        if bak.exists():
            orig.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(bak, orig)
        if dest.exists():
            dest.unlink()
            try: dest.parent.rmdir()
            except OSError: pass
        print("restored", orig)
    print("undo complete. Backup kept at", Path(manifest_path).parent)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--scope", default="both", choices=["project", "user", "both"])
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--keep-originals", action="store_true", help="copy to backup but do not delete originals")
    ap.add_argument("--undo")
    a = ap.parse_args()
    if a.undo:
        return undo(a.undo)
    root = Path(a.root).expanduser().resolve()
    plans = [plan(i) for i in collect(root, a.scope)]
    todo = [p for p in plans if p["status"] == "migrate"]
    print(f"{'KIND':8} {'STATUS':36} SOURCE -> DEST")
    for p in plans:
        print(f"{p['kind']:8} {p['status']:36} {p['src']} -> {p['dest']} {p['note']}")
    print(f"\n{len(todo)} to migrate, {len(plans) - len(todo)} skipped.")
    if not a.apply:
        print("DRY RUN. Re-run with --apply to write."); return
    if not todo:
        return
    bdir = HOME / ".cursor" / "migrate-to-skills-backup" / time.strftime("%Y%m%d-%H%M%S")
    entries = []
    for n, p in enumerate(todo):
        bak = bdir / "files" / f"{n:03d}_{Path(p['src']).name}"
        bak.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p["src"], bak)
        write(Path(p["dest"]), p["content"])
        if not a.keep_originals:
            Path(p["src"]).unlink()
        entries.append({"src": p["src"], "dest": p["dest"], "backup": str(bak), "kind": p["kind"]})
    (bdir / "manifest.json").write_text(json.dumps({"entries": entries}, indent=2))
    print("\nMigrated:")
    for e in entries:
        print(f"  {e['src']} -> {e['dest']}")
    print(f"\nUndo with: python3 {sys.argv[0]} --undo {bdir}/manifest.json")


if __name__ == "__main__":
    main()
