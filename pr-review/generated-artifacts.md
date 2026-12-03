# Generated artifacts (codegen / stubs)

False "missing stubs" findings are a common high-severity mistake. Run this probe
**before** Blocking on absent `*.pb.go`, `*_pb2.py`, OpenAPI clients, or similar.

## Learning (why this exists)

A PR may change only `.proto` / schema sources while call sites reference new
generated fields. Local `go test` / `go build` then fails against **stale on-disk**
stubs left from an earlier checkout. That looks like "PR forgot to commit
generated code" — but many repos **gitignore** those trees and regenerate in
`make protogen` / `make test` / CI. Flagging that as Blocking is wrong.

Example (nutanix-era-airavata): `hermes_service/protogen/`,
`db_lcm_service/api/gen/*`, and `hermes_worker/.../protogen/*` are gitignored;
Makefiles run `protogen` before build/test. Proto-only diffs are the intended
shape.

## Decision tree (mandatory when the PR touches generators)

```text
Does the PR change .proto / OpenAPI / IDL / buf / swagger sources
OR add call sites that need newly generated symbols?
  NO  → skip this file
  YES → classify the output tree:

1. Is the generated path gitignored?
   git check-ignore -v <path-to-stub>
   (also read nearest .gitignore / Makefile)

2. Does build/test always regenerate?
   Signals: `build: protogen`, `test: protogen`, `clean` deletes protogen/,
   CI job runs `make protogen` / `buf generate` before compile.

3. Does recent history commit those stubs on similar PRs?
   git log --oneline -10 -- <generated-path>
   Empty history + gitignore → generate-on-build repo.
```

| Classification | What "no `*.pb.go` in the PR" means | When to comment |
|----------------|--------------------------------------|-----------------|
| **Generate-on-build** (gitignored + Makefile/CI regenerates) | Expected / correct | Do **not** ask to commit stubs. Local compile fail without regen is **reviewer setup**, not a PR defect. |
| **Commit-generated** (tracked stubs; recent PRs update them) | Likely incomplete | **Blocking** (or Question if policy unclear): regenerate and commit, or link CI that commits them. |
| **Mixed / unclear** | Unknown | **Question**: "Are stubs committed in this repo, or only regenerated in CI?" — never Blocking until answered. |

## Local compile / test hygiene

Before treating a compile error as a Bugbot **Blocking** finding:

1. Confirm the failing import/type lives under a generated tree.  
2. Run `git check-ignore -v` on that path.  
3. If ignored, run the repo's regen (`make protogen`, `make generate`, …) **then** rebuild.  
4. Only if it still fails after regen (or regen is not wired into the normal build) may you file a real defect.

Record in notes when you skipped a false compile:  
`Codegen: generate-on-build (gitignored stubs); local fail without protogen ignored`.

## What still *is* worth commenting

- Proto field number reuse / renumber / breaking wire changes ([special-surfaces.md](special-surfaces.md)).  
- Call-site logic bugs that remain after stubs would regenerate correctly.  
- Commit-generated repos where stubs are tracked and the PR left them stale.  
- Secrets or unsafe defaults inside generated output that the PR *does* commit.

## Anti-patterns (do not write)

- "PR file list has no `*.pb.go` / `*_pb2.py`" as proof of a bug, without the ignore/Makefile check.  
- "Bugbot also flagged missing stubs" without re-validating repo codegen policy (subagents miss gitignore often).  
- Demanding authors commit gitignored trees "so local `go test` works" when `make test` already regenerates.
