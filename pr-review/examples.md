# Examples

## Findings → buckets

| Observation | Bucket |
|-------------|--------|
| Nil deref on new error path | Blocking |
| PR says "helm unchanged" but ConfigMap rewritten | Blocking |
| Missing JIRA link | Blocking |
| Table-driven test would halve duplication | Non-Blocking |
| Import in wrong group | Nit |
| "Is drain-on-shutdown required?" | Question |

## Human GitHub comments (copy this voice)

### Blocking — description vs diff

```markdown
**[Blocking]**

The description says the Helm ConfigMap needs no change, but `deploy/helm/templates/configmap.yaml` now calls `toYaml .Values.config` and adds `orchestrator_config.yaml`.

The rewrite may be justified — the old keys looked stale — but reviewers will miss it if the description still claims there is no Helm change. Please update the description, confirm the new key is actually mounted or read, and attach a `helm template` render of the ConfigMap.
```

### Non-Blocking — tests

```markdown
**[Non-Blocking]**

Every subtest repeats the same `audittest.Render` call and the same assertion. A table-driven test (`name`, `method`, `request`, `outcome`, `wantMessage`, `wantEmit`) would be smaller and would match `go-testing.mdc`. Prefer `assert.Equal` from testify over `t.Fatalf` for clearer failures.
```

### Question

```markdown
**[Question]**

Can you explain why this mutex is essential? Who runs concurrent `AddUnary` against `ServerOptions` during startup?
```

### Nit

```markdown
**[Nit]**

No format args — prefer `errors.New("audit client is required")`.
```

## Artifact

Always write `$REVIEW_DIR/${JIRA_KEY}-PR-Review.md` per artifact-guide.md. Cursor canvas is optional.
