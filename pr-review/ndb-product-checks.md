# NDB product checks (airavata — trigger-gated)

Apply **only** when `GIT_ROOT` is `nutanix-era-airavata` (or a sibling NDB service repo that
shares the same conventions). Run **only** the sections whose Trigger matches the diff.
Cite `path:line`. Intro: `NDB product checks: <sections applied>` or
`NDB product checks: N/A (not airavata / no triggers)`.

**Also load repo review material at base** when present (do not invent paths):

- `.cursor/skills/code-review/` (`references/rubric.md`, `language-dispatch.md`,
  `plus2-review-focus.md`, `review-workflow.md`)
- Language skills the dispatch names (`go-code-review`, `python-code-review`) when on disk
- `services/docs/hermes-go-service-code-organization.md` for Go service placement (G5)

This file owns NDB-specific probes. Artifact shape and publish still follow `pr-review`.
Severity: clear product defects → **Blocking**; design ownership unclear → **Question**;
style/placement that does not break behavior → Non-Blocking / Nit.

Before any legacy-upgrade / old-data **Blocking** finding, apply the **release-scope gate**
in [evidence-depth.md](evidence-depth.md).

---

## G1. Hermes and workflow tasks

**Trigger:** Hermes workflows, workers, orchestrators, or task handlers.

| IF | THEN |
|----|------|
| Task can be redelivered after crash/retry | Prove idempotency at each step boundary — `AlreadyExists` / no double side effects |
| Step N succeeds and N+1 fails | Retry must not redo N or skip N+1; compensation must be idempotent |
| Payload carries credentials, connection params, or NDB entity IDs | **Blocking** — strip; use opaque handles |
| New workflow/task not registered, or generated protobuf hand-edited | **Blocking** |
| Retryable vs terminal errors misclassified | **Blocking** |
| Status codes wrong vs RUNNING `1`, FAILED `4`, SUCCESS `5`, EXPIRED `9`, COMPLETED_WITH_WARNING `17`, ROLLBACK_SUCCESS `18`, ROLLBACK_FAILURE `19` | **Blocking** |
| Customer-visible errors are raw `NDBError` / infra errors | **Blocking** — `validation.New` / `AppError` at the boundary |

---

## G2. db_service handlers and core

**Trigger:** `services/db_service/service/**`, task protos, or `services/db_service/pkg/**`.

| IF | THEN |
|----|------|
| Handler does SQL, shell, direct connections, NDB APIs, or `era_repos` queries | **Blocking** — handlers orchestrate/translate only |
| Payload has secrets / connection params / NDB IDs | **Blocking** |
| Engine branching instead of capability interfaces (Pattern A) or wrong Pattern B layout | Non-Blocking / Question per guide |
| Connections not via `ConnectionHandle` / `ConnectionFactory`; shell secrets on argv/logs | **Blocking** |
| Commands without finite timeouts; benign already-done exits not success | **Blocking** / Non-Blocking |
| Distinct outcomes share one error; missing catalog / gRPC map | **Blocking** |

---

## G3. Work dispatch and control plane

**Trigger:** `era_drivers/**`, work-depot, `mgmt_app/**`, agent polling.

| IF | THEN |
|----|------|
| Retried driver action not re-entry safe; exit leaves op RUNNING with no path to terminal | **Blocking** |
| New input missing from `driver.json` / `main.yml` / roles / validation | **Blocking** |
| Shared Ansible/`era_common` change not checked against consuming engines | **Question** / Non-Blocking |
| New operation missing create / submit / steps / status / poll updates | **Blocking** |
| Setup/migrations not rerunnable or not append-only | **Blocking** / Question |
| Customer validation vs domain vs infra errors mislabeled | **Blocking** |

---

## G4. Config, deploy, diagnostics, engines

**Trigger:** flags, Helm/VM/SMSP deploy, diagnostics, shared engine helpers.

| IF | THEN |
|----|------|
| New flag lacks registration, default, tested **off** path, safe customer message | **Blocking** / Non-Blocking |
| Only one of VM vs SMSP/K8s paths updated when both apply | **Blocking** / Question |
| New failure mode missing from diagnostic bundle | Non-Blocking |
| Shared helper changed for one engine only | Check PG/MySQL/MariaDB/Mongo/Oracle/SQL Server/K8s variants — gap → finding or Question |
| Legacy-upgrade finding without supported-matrix evidence | Demote to Question / out-of-scope note |

---

## G5. Go service organization

**Trigger:** any Go change, especially `db_lcm_service`, `primus_service`, `hermes_service`,
`agent_service`. Read `services/docs/hermes-go-service-code-organization.md` at **base**
(and head if the PR edits it).

| IF | THEN |
|----|------|
| Domain package imports I/O, protobuf, IDF, or infra | **Blocking** / Non-Blocking (worsening vs pre-existing) |
| Business logic in transport or persistence | Non-Blocking / Question |
| Wrong `container/` vs `vm/` or mapper boundary (`mapper/{container,vm}/{proto,idf,task}`) | Non-Blocking |
| Duplicates something that belongs in `services/pkg/` | Non-Blocking — reuse framework/`AppError`/clients/logging |
| Fat `main.go` instead of shared framework wire | Non-Blocking |
| Tests not beside source / wrong mock location vs service rules | Nit / Non-Blocking |
| Pre-existing deviation unchanged | Pre-existing (FYI) — only flag if this PR **worsens** it |

---

## G6. +2 / serviceability overlay

When `.cursor/skills/code-review/references/plus2-review-focus.md` exists, skim it for the
diff’s surfaces (APIs, flags, schema, privilege, upgrades, Jira/test docs). Fold hits into
normal buckets; do not create a parallel severity system.

---

## Cheap exit checklist

- [ ] Only triggered G-sections ran; untriggered marked N/A  
- [ ] Release-scope gate applied before legacy-upgrade Blocking  
- [ ] Go placement judged against hermes-go-service guide at base  
- [ ] Repo `code-review` rubric/dispatch loaded when present  
- [ ] Findings cite `path:line` and survived [evidence-depth.md](evidence-depth.md) skeptic if Blocking  
