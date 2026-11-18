#!/usr/bin/env bash
# Build one service image from a source tree and deploy it to the SMSP dev cluster, using the
# build_deploy_* functions from ~/.bashrc without their interactive kubeconfig picker.
# Run ONLY after the human approved the deploy (it changes a shared cluster).
#
# Usage: deploy.sh <primus|db_lcm|ndb_service> <source-dir> [<kubeconfig-name>]
#   source-dir       nutanix-era-airavata checkout or worktree to build from (e.g. the _test worktree)
#   kubeconfig-name  name under ~/.kube/configs (default: rohit-smsp-dev)
set -uo pipefail

if [[ $# -lt 2 ]]; then
    sed -n '2,9p' "$0"
    exit 2
fi

svc="$1"; src="$2"; name="${3:-${TEST_KUBECONFIG_NAME:-rohit-smsp-dev}}"
case "$svc" in
    primus)      fn=build_deploy_primus;      match='primus' ;;
    db_lcm)      fn=build_deploy_db_lcm;      match='db-lcm|dblcm' ;;
    ndb_service) fn=build_deploy_ndb_service; match='ndb-service|ndb-core' ;;
    *) echo "ERROR: service must be primus, db_lcm or ndb_service" >&2; exit 2 ;;
esac
[[ -d "$src/.git" || -f "$src/.git" ]] || { echo "ERROR: $src is not a git checkout/worktree" >&2; exit 2; }

set +u
# shellcheck disable=SC1090,SC1091
source "$HOME/.bashrc" >/dev/null 2>&1
set -u
declare -F "$fn" >/dev/null || { echo "ERROR: $fn not defined in ~/.bashrc" >&2; exit 1; }

# Replace the interactive picker with a fixed, named kubeconfig.
_bd_pick_kubeconfig() {
    _bd_step 1 7 "Select kubeconfig '$name' (non-interactive)"
    kuse "$name" >/dev/null || { _bd_fail "select-kubeconfig" "kuse $name failed"; return 1; }
    [[ -e "${KUBECONFIG:-}" ]] || { _bd_fail "select-kubeconfig" "KUBECONFIG missing after kuse"; return 1; }
    _bd_ok "Selected kubeconfig: $name"
}

export AIRAVATA_HOME
AIRAVATA_HOME="$(cd "$src" && pwd)"
echo "Source:  $AIRAVATA_HOME ($(git -C "$AIRAVATA_HOME" branch --show-current) @ $(git -C "$AIRAVATA_HOME" rev-parse --short HEAD))"

"$fn" </dev/null
rc=$?
[[ $rc -eq 0 ]] || { echo "DEPLOY FAILED (rc=$rc)"; exit $rc; }

ns="${TEST_NAMESPACE:-ntnx-ndb}"
echo
echo "== Rollout (deployments matching '$match' in $ns)"
for d in $(kubectl -n "$ns" get deploy -o name 2>/dev/null | grep -E "$match"); do
    kubectl -n "$ns" rollout status "$d" --timeout=300s 2>&1 || echo "WARN: $d did not finish rolling out; check pods below"
done
kubectl -n "$ns" get pods -o wide 2>/dev/null | grep -E "NAME|$match" || true
echo
echo "== Image on cluster"
kubectl -n "$ns" get pods -o jsonpath='{range .items[*]}{.metadata.name}{"  "}{.status.containerStatuses[*].imageID}{"\n"}{end}' 2>/dev/null \
    | grep -E "$match" || true
echo "DEPLOY OK: $svc from $(git -C "$AIRAVATA_HOME" rev-parse --short HEAD)"
