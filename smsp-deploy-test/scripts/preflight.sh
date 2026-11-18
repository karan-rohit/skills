#!/usr/bin/env bash
# Read-only checks before deploying to the SMSP dev cluster. Prints PASS/FAIL per check and never
# prints secret values or file contents.
#
# Usage: preflight.sh [<kubeconfig-name>]     (default: rohit-smsp-dev, a name under ~/.kube/configs)
set -uo pipefail

name="${1:-${TEST_KUBECONFIG_NAME:-rohit-smsp-dev}}"
ns="${TEST_NAMESPACE:-ntnx-ndb}"
kc="$HOME/.kube/configs/$name"
fails=0

ok()   { printf 'PASS  %s\n' "$*"; }
bad()  { printf 'FAIL  %s\n' "$*"; fails=$((fails + 1)); }
warn() { printf 'WARN  %s\n' "$*"; }

set +u
# shellcheck disable=SC1090,SC1091
[[ -z "${GITHUB_TOKEN:-}" ]] && source "$HOME/.bashrc" >/dev/null 2>&1
set -u

if [[ -e "$kc" ]]; then ok "kubeconfig '$name' exists ($kc)"; else bad "kubeconfig '$name' not found under ~/.kube/configs (kadd $name <path>)"; fi

if [[ -e "$kc" ]]; then
    if kubectl --kubeconfig "$kc" get ns "$ns" --request-timeout=15s >/dev/null 2>&1; then
        ok "cluster reachable, namespace $ns exists"
    else
        bad "cannot reach cluster or namespace $ns with '$name'"
    fi
fi

if command -v ndbcli >/dev/null 2>&1; then
    active="$(ndbcli cluster active 2>/dev/null | awk 'NR>2 && NF {print $1, $4; exit}')"
    active_name="${active%% *}"; active_path="${active#* }"
    if [[ -n "$active_path" && -e "$kc" && "$(readlink -f "$active_path")" == "$(readlink -f "$kc")" ]]; then
        ok "ndbcli active cluster is '$active_name' (matches $name)"
    else
        warn "ndbcli active cluster is '${active_name:-none}', not $name. deploy.sh will switch it: include that in the approval."
    fi
else
    bad "ndbcli not on PATH"
fi

if docker info >/dev/null 2>&1; then ok "docker daemon reachable"; else bad "docker daemon not reachable"; fi

for v in GITHUB_TOKEN NUTANIX_USER NUTANIX_PASSWORD NUTANIX_PRISM_CENTRAL_ENDPOINT; do
    if [[ -n "${!v:-}" ]]; then ok "$v set"; else bad "$v missing (source ~/.bashrc)"; fi
done

if ssh-add -l >/dev/null 2>&1; then ok "ssh-agent has keys (needed by db_lcm docker build)"; else warn "ssh-agent has no keys; db_lcm build may fail (source ~/.bashrc loads id_ed25519)"; fi

if [[ $fails -gt 0 ]]; then
    printf '\n%d check(s) failed. Fix them before deploying.\n' "$fails"
    exit 1
fi
echo
echo "Preflight OK."
