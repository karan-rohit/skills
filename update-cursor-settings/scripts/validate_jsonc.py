#!/usr/bin/env python3
"""Validate a VS Code / Cursor settings.json (JSON with comments + trailing commas allowed).
Usage: validate_jsonc.py <path>      -> prints OK and top-level key count, or FAIL: reason (exit 1)
"""
import json, re, sys
from pathlib import Path

p = Path(sys.argv[1]).expanduser()
s = p.read_text(encoding="utf-8-sig")
out, i, n, in_str = [], 0, len(s), False
while i < n:
    c = s[i]
    if in_str:
        out.append(c)
        if c == "\\" and i + 1 < n:
            out.append(s[i + 1]); i += 1
        elif c == '"':
            in_str = False
    elif c == '"':
        in_str = True; out.append(c)
    elif s.startswith("//", i):
        while i < n and s[i] != "\n":
            i += 1
        continue
    elif s.startswith("/*", i):
        j = s.find("*/", i + 2)
        i = n if j < 0 else j + 2
        continue
    else:
        out.append(c)
    i += 1
t = re.sub(r",(\s*[}\]])", r"\1", "".join(out))
try:
    data = json.loads(t) if t.strip() else {}
except Exception as e:
    print("FAIL:", e); sys.exit(1)
if not isinstance(data, dict):
    print("FAIL: top level must be an object"); sys.exit(1)
print(f"OK ({len(data)} top-level keys)")
