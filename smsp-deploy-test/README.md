# smsp-deploy-test

Builds and deploys `primus`, `db_lcm` or `ndb-service` images to the SMSP dev cluster
(`rohit-smsp-dev`), calls the change from outside the cluster, and collects redacted log evidence
for a PR test summary.

## Use it when

You say "deploy this to smsp-dev", "test on the cluster", or the `era-airavata-coding-agent`
reaches its test phase. Explicit invocation only.

## What it does

1. Prepares a `<branch>_test` worktree so test-only runner code never touches the PR branch.
   Commits on `_test` use `rohit.karan@nutanix.com` (see [`github-auth.md`](../github-auth.md)).
2. Runs read-only preflight checks (kubeconfig, cluster reachability, `ndbcli` active cluster,
   docker, tokens, ssh-agent).
3. Shows an approval preview. Nothing is deployed before you approve.
4. Deploys with `scripts/deploy.sh`, a non-interactive wrapper around `build_deploy_primus`,
   `build_deploy_db_lcm` and `build_deploy_ndb_service` from `~/.bashrc`. The wrapper replaces the
   interactive `kuse` picker with a fixed kubeconfig name.
5. Calls the feature through a port-forward or REST endpoint (`endpoints.md`).
6. Collects and redacts logs with `scripts/collect-logs.sh`.

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/preflight.sh [kubeconfig-name]` | Read-only readiness checks |
| `scripts/deploy.sh <svc> <src-dir> [kubeconfig-name]` | Build + deploy + rollout status + image ids |
| `scripts/collect-logs.sh <svc> <since> '<pattern>' <outfile> [kubeconfig-name]` | Filtered, redacted logs |

## Needs

`~/.bashrc` helpers (`kuse`, `build_deploy_*`), `kubectl`, `ndbcli`, `docker`, `grpcurl`, and
`GITHUB_TOKEN` (PAT; also export `GH_TOKEN`), `NUTANIX_USER`, `NUTANIX_PASSWORD`,
`NUTANIX_PRISM_CENTRAL_ENDPOINT` in the environment.

## Limits

Helm/umbrella-chart changes have no image helper; the caller writes the `helm`/`ndbcli` steps
into the approval preview instead.
