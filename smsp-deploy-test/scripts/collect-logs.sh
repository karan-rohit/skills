#!/usr/bin/env bash
# Collect recent logs for a service on the SMSP dev cluster, filter them, redact secrets, save the
# full filtered log to a file and print the last lines.
#
# Usage: collect-logs.sh <primus|db_lcm|ndb_service|hermes|<pod-name-substring>> <since> '<egrep pattern>' <outfile> [<kubeconfig-name>]
#   since    kubectl duration, e.g. 15m, 1h
#   pattern  extended regex, e.g. 'TESTRUNNER|ERA-12345|error'  (use '.' for everything)
set -uo pipefail

if [[ $# -lt 4 ]]; then
    sed -n '2,8p' "$0"
    exit 2
fi

target="$1"; since="$2"; pattern="$3"; out="$4"; name="${5:-${TEST_KUBECONFIG_NAME:-rohit-smsp-dev}}"
ns="${TEST_NAMESPACE:-ntnx-ndb}"
kc="$HOME/.kube/configs/$name"
case "$target" in
    primus) match='primus' ;;
    db_lcm) match='db-lcm|dblcm' ;;
    ndb_service) match='ndb-service|ndb-core' ;;
    hermes) match='hermes' ;;
    *) match="$target" ;;
esac
redact="$HOME/agents/era-airavata-coding-agent/scripts/redact.sh"

pods="$(kubectl --kubeconfig "$kc" -n "$ns" get pods --no-headers -o custom-columns=:metadata.name 2>/dev/null | grep -E "$match" || true)"
[[ -n "$pods" ]] || { echo "ERROR: no pod matching '$match' in $ns" >&2; exit 1; }

mkdir -p "$(dirname "$out")"
: > "$out.tmp"
for p in $pods; do
    echo "### pod $p (since $since, filter: $pattern)" >> "$out.tmp"
    kubectl --kubeconfig "$kc" -n "$ns" logs "$p" --all-containers=true --since="$since" --timestamps 2>&1 \
        | grep -E -- "$pattern" >> "$out.tmp" || true
done
"$redact" "$out.tmp" > "$out"
rm -f "$out.tmp"

lines="$(grep -vc '^### pod' "$out" || true)"
echo "Saved $lines matching line(s) to $out (redacted)."
echo "Last 25:"
tail -25 "$out"
if [[ "$lines" -eq 0 ]]; then
    echo "No matches on stdout. If this service writes log files inside the pod, see endpoints.md 'Logs not on stdout'."
fi
