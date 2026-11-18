---
name: smsp-deploy-test
description: >-
  Builds primus, db_lcm or ndb-service images from a nutanix-era-airavata checkout or worktree,
  deploys them to the SMSP dev cluster (rohit-smsp-dev) non-interactively using the
  build_deploy_* helpers in ~/.bashrc, calls the feature from outside the cluster, and collects
  redacted log evidence for a test summary. Use when asked to deploy to SMSP, test on the dev
  cluster, or collect service logs for a PR test summary.
disable-model-invocation: true
---

# SMSP deploy and test

Follow the steps in order. Deploying changes a **shared cluster**: never run step 4 without the
human's explicit approval of the exact preview (unless a standing approval for deploys exists in
the current session).

## Variables

```text
SVC=        # primus | db_lcm | ndb_service  (one per run; repeat for several)
SRC=        # checkout/worktree to build from, usually the _test worktree: $HOME/.tmp/wt-<BRANCH>-test
KCFG=rohit-smsp-dev     # name under ~/.kube/configs
NS=ntnx-ndb
OUT=        # where artifacts go, e.g. ~/agents-metadata/<KEY>/test-artifacts
RUN=        # run number
D=~/skills/smsp-deploy-test/scripts
```

## Step 1: Test branch worktree (if not already prepared)

```bash
cd ~/nutanix-era-airavata
git show-ref --verify --quiet "refs/heads/<BRANCH>_test" || git branch "<BRANCH>_test" "<BRANCH>"
[ -d "$SRC" ] || git worktree add "$SRC" "<BRANCH>_test"
git -C "$SRC" rebase "<BRANCH>"
```

Runner code (test-only hook with greppable `TESTRUNNER` log lines) is committed in `$SRC` only.

## Step 2: Preflight (read-only)

```bash
$D/preflight.sh $KCFG
```

Every FAIL must be fixed first. A WARN about the `ndbcli` active cluster means the deploy will
switch it: say so in the approval preview.

## Step 3: Approval preview

Show (see the agent's `gates.md` template): service(s), source dir + branch + commit, cluster
`$KCFG`, the exact command from step 4, the `ndbcli` switch if any, and rollback ("re-run step 4
with `SRC=~/nutanix-era-airavata` on `master`").

## Step 4: Deploy

```bash
$D/deploy.sh $SVC "$SRC" $KCFG 2>&1 | tee "$OUT/deploy-$SVC-$RUN.log"
```

The script sources `~/.bashrc`, replaces the interactive `kuse` picker with `kuse $KCFG`, runs
`build_deploy_<svc>` (docker build, `ndbcli refresh-image-from-local ... --yes`), waits for the
rollout, and prints the pod names and image ids. Look for `DEPLOY OK`. On failure read the first
`ERROR [...]` line:

| Error step | Likely cause | Do |
|------------|--------------|----|
| `build-image` | compile error, missing `GITHUB_TOKEN`, ssh-agent empty | code -> fix; creds -> `source ~/.bashrc` |
| `ndbcli-align` | Prism creds or endpoint missing | check `NUTANIX_*` vars |
| `refresh-image` | cluster/ndbcli issue | rerun once; then ask the human |

## Step 5: Call the feature from outside the cluster

See [endpoints.md](endpoints.md) (port-forward + `grpcurl` for gRPC services, REST via NDB core or
Prism Central). Save each command and response to `$OUT/run-$RUN-calls.txt`, piped through
`~/agents/era-airavata-coding-agent/scripts/redact.sh`.

## Step 6: Collect logs

```bash
$D/collect-logs.sh $SVC 15m 'TESTRUNNER|<KEY>|<feature-specific pattern>' "$OUT/run-$RUN-$SVC.log" $KCFG
```

Choose 5-20 lines that prove the behaviour (request received, decision made, result) for the
summary. Never paste unredacted output.

## Step 7: Report

Return: per-case PASS/FAIL, commands, response snippets, log excerpts, image ids, source commit.
The caller records them in `test-summary.md`.

## Rules

- Never deploy to a cluster other than `$KCFG` without explicit approval.
- Never `kubectl delete`, scale, or edit cluster resources by hand as part of testing.
- Leave the cluster state documented: which image from which branch is running.
- Never print `~/.ndbcli/config.json`, kubeconfigs, or tokens.
