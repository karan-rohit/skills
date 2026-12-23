# Appendix G: NDB product checks

Apply only in `nutanix-era-airavata` and only the sections triggered by the diff. Cite `path:line`; list applied sections in report section 6. Also apply the repo's `plus2-review-focus.md` for serviceability, APIs, flags, schema, privilege escalation, upgrades, and Jira/test documentation.

## G1. Hermes and workflow tasks

Trigger: Hermes workflows, workers, orchestrators, or their task handlers. Epsilon/NATS can redeliver after crashes and retries, so treat every task as running twice.

- Re-running after success or failure at every step boundary converges to the same state; `AlreadyExists`, duplicate inserts, and double side effects are handled.
- If step N succeeds and N+1 fails, retry does not redo N or skip N+1. Rollback and compensation are idempotent.
- Payloads contain no credentials, connection parameters, or NDB entity IDs. New workflows/tasks are registered and generated protobuf is not hand-edited.
- Errors are classified as retryable or terminal correctly; statuses match RUNNING `1`, FAILED `4`, SUCCESS `5`, EXPIRED `9`, COMPLETED_WITH_WARNING `17`, ROLLBACK_SUCCESS `18`, or ROLLBACK_FAILURE `19`.
- Customer-visible task errors start with `validation.New`/`NewWithCause` for invalid input and are converted to `apperror.AppError`; internal `NDBError` and raw infrastructure errors do not cross that boundary.

## G2. db_service handlers and core

Trigger: `services/db_service/service/**`, its task protos, or `services/db_service/pkg/**`.

- Handlers only orchestrate and translate: no SQL, shell, direct connection creation, NDB APIs, or `era_repos` queries. Payloads contain no secrets, connection parameters, or NDB IDs.
- Pattern A uses capability interfaces and `HasCapability` without engine branching; Pattern B puts engine handlers under `service/handlers/<engine>/` and keeps selection in `registerEngineTasks`. Shared dependencies use cohesive groups, not dependency bags.
- Proto outputs use `RegisterProtoTask`; wiring is in `wiring.go` or `registerEngineTasks`.
- Connections use `ConnectionHandle`/`ConnectionFactory`; shell secrets use `ShellCredentialRenderer`, never argv/logs/interpolation; commands use `RunWithEnv` with finite timeouts; benign already-done exits are classified as success; capabilities are registered.
- Use `validation.New` for malformed customer input, convert with the service's `*InvalidInputFrom` helper, and use `NewWithCause` when needed. Resource state, not-found, conflict, and operational outcomes require distinct `AppError`s with code, `ArgMap`, non-nil cause, catalog entry, and gRPC mapping. No raw validation error, `NDBError`, or `fmt.Errorf` reaches a customer boundary.

## G3. Work dispatch and control plane

Trigger: `era_drivers/**`, work-depot code, `mgmt_app/**`, or agent polling.

- Retried driver actions and status updates are re-entry safe; every exit reports status or the operation can remain RUNNING until expiry.
- New inputs are declared in `driver.json`, threaded through `main.yml`/roles, and validated. Shared Ansible/`era_common` changes are checked against every consuming engine.
- Control-plane business logic stays in services; operation creation, work submission, step generation, status handling, and polling are all updated for a new operation.
- Setup/migrations are rerunnable and append-only. Customer input uses `validation.New` translated to invalid-input `AppError`; customer domain outcomes use dedicated `AppError`; infrastructure causes are wrapped in the appropriate `AppError`, never mislabeled as validation. Verify safe `Message()`, code, `ArgMap`, cause, catalog, mapping, and boundary conversion.

## G4. Config, deployment, diagnostics, and engines

- New flags have registration, default, tested off path, and safe customer messages. VM and SMSP/Kubernetes deploy paths are both checked when applicable. First establish the supported release/upgrade matrix: for a first-release feature with no supported upgrade from earlier deployments, legacy-data migration is out of scope, while fresh install, same-release rollout, rollback, and explicitly supported mixed-version paths remain in scope. Do not file a blocking legacy-upgrade finding without evidence that the path is supported.
- New failure modes and logs are included in the diagnostic bundle.
- Shared code, interfaces, roles, and helpers are checked for PostgreSQL, MySQL, MariaDB, MongoDB, Oracle, SQL Server, and applicable Kubernetes variants.

## G5. Go service organization guide

Trigger: any Go change, especially `db_lcm_service`, `primus_service`, `hermes_service`, or `agent_service`. Read `services/docs/hermes-go-service-code-organization.md` at base; read head too when it changes.

- Domain is pure: no I/O, protobuf, IDF, or infrastructure imports. Transport is thin; business logic is in `service/`, persistence in `repository/`, mappings in `mapper/`, infrastructure in `k8s/` or `vm/`, and engine behavior behind `engines/<engine>/` kits.
- Follow the `container/` versus `vm/` split and the guide's entity/boundary layout. Engine-specific libraries stay in engine/infrastructure packages.
- Hermes handlers are grouped by infrastructure kind, then workflow; engine-specific subpackages exist only for material differences. Check registration and payload conventions against the Hermes docs named by the guide.
- Proto, IDF, and task mappers use their matching `mapper/{container,vm}/{proto,idf,task}` boundary; `common/` is not a general utility dump.
- Reuse `services/pkg/` for framework, IDF, `AppError`, sanitization, gRPC mapping, Hermes dispatch, clients, logging, K8s helpers, ETag/CAS, and fault injection. New services keep `cmd/<service>/main.go` thin and use the shared framework. Tests sit beside source in `_test.go`, use black-box packages where practical, and use the service's approved mocking tool and documented generated-mock location.
- Separate new violations from pre-existing deviations; cite the guide and ask a question when service rules conflict unless the diff clearly worsens the architecture.
