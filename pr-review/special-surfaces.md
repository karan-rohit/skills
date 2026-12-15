# Special review surfaces

When the PR touches these areas, run the extra checks. If none apply, skip this file.

## Public / external API

Signals: exported Go symbols used outside the package, Java `public` API modules, REST/gRPC handlers, OpenAPI/Swagger, protos.

Check:

1. Backward compatibility — removed/renamed fields, changed defaults, tighter validation.  
2. Error codes / HTTP status / gRPC status stability.  
3. AuthZ annotations present and consistent with sibling endpoints.  
4. Docs / OpenAPI / proto comments updated.  
5. Versioning or changelog note in PR description when breaking.

## Protobuf / gRPC

1. Field numbers not reused; reserved fields respected.  
2. New fields are optional/compatible; no renumbering.  
3. **Generated stubs policy** — run [generated-artifacts.md](generated-artifacts.md) before any
   "missing `*.pb.go` / `*_pb2.py`" finding:
   - gitignored + `make protogen` / CI regen → proto-only PR is fine; do not Block.  
   - tracked stubs in git → PR must update them (or document why CI commits them).  
   - unclear → **Question**, not Blocking.  
4. Wire compatibility called out in PR body when breaking.

## OpenAPI / Swagger / API specs

1. Spec matches implementation (paths, methods, schemas).  
2. Required vs optional fields accurate.  
3. Examples not leaking secrets.

## DB migrations / schema

1. Forward-only safe migration? Locking / long table rewrites on large tables?  
2. Rollback story stated, or expand/contract pattern.  
3. App code compatible with both old and new schema during roll-out.  
4. Seed/data backfill called out in Test Summary.

## Feature flags / kill switches

1. Default safe (off for risky behavior)?  
2. Flag removed or cleaned up plan?  
3. Tests for both flag on and off when behavior diverges.  
4. PR description names the flag.

## Config / Helm / env

1. New keys documented; defaults safe.  
2. Templates do not render `null` for required mounts.  
3. PR description matches actual config changes (false-claim check).  
4. Wholesale ConfigMap/template rewrites (`toYaml .Values.config`, new keys) must be
   **named in the PR body** with why — “no Helm change” while the template was rewritten is
   **Blocking** ([high-signal-probes.md](high-signal-probes.md) §O).  
5. Ambiguous defaults: “empty X defaults to Y” must say whether X is the **name** or the
   **value**.  
6. Drop closed-ticket noise and agent-oriented phrasing from config comments unless the
   ticket is an actionable follow-up.

## Auth / audit / IAM

1. Parity with existing RBAC behavior unless intentional change is documented.  
2. Audit messages accurate for async vs sync operations (“requested …” when the RPC only
   enqueues work).  
3. Actor attribution matches the consumer (often **both** username and UUID).  
4. Cross-language kill-switch / boolean parsing must match the other side and docs.  
5. When this repo validates server-owned fields that the public OAS still allows, link or
   raise the companion OpenAPI/spec PR (read-only / remove from samples).
