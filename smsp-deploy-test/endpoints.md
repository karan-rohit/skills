# Calling services from outside the cluster

"Outside the cluster" means from this dev VM, through a tunnel or an exposed API, never by
`kubectl exec` into the pod being tested. Record the exact commands in the test summary, with
secrets as `$VARIABLES`.

Set up once per terminal:

```bash
export KUBECONFIG=$HOME/.kube/configs/rohit-smsp-dev
NS=ntnx-ndb
kubectl -n $NS get svc          # confirm names/ports below; charts can change
```

## In-cluster services (from the umbrella chart)

| Service | k8s Service | Port | Protocol |
|---------|-------------|------|----------|
| Primus | `ndb-primus-svc` | 50052 | gRPC |
| DB-LCM | `ndb-db-lcm-svc` | 50053 | gRPC |
| NDB core (ndb-service, Java/Python server) | see `kubectl get svc` (`ndb` / internal service), ports 8443 (https), 8080/8081 (http) | REST |
| Hermes | `kubectl get svc | grep hermes` (cmux port) | gRPC |

## gRPC services (Primus, DB-LCM): port-forward + grpcurl

```bash
kubectl -n $NS port-forward svc/ndb-primus-svc 50052:50052 >/tmp/pf-primus.log 2>&1 &
PF=$!
grpcurl -plaintext localhost:50052 list                     # works if server reflection is on
grpcurl -plaintext -d '{"extId":"<id>"}' localhost:50052 <package.Service>/<Method>
kill $PF
```

- If reflection is off, pass the protos: `grpcurl -import-path <repo>/services/<svc>/api/proto -proto <file>.proto ...`.
- If the server requires TLS or auth metadata, check the service config (`config/config.yaml.example`)
  and pass `-H 'authorization: ...'` with a variable, never a literal secret.
- The test runner on the `_test` branch can also expose a tiny RPC/route that triggers the code
  path; call it the same way.

## REST through NDB core (V4 / ndb-service APIs)

```bash
kubectl -n $NS port-forward svc/<ndb-core-service> 8443:8443 >/tmp/pf-ndb.log 2>&1 &
curl -sk -u "$NUTANIX_USER:$NUTANIX_PASSWORD" https://localhost:8443/<api path> | jq .
```

Or via Prism Central when the API is exposed there (pattern from the umbrella chart PR template):

```bash
curl -sk -u "$NUTANIX_USER:$NUTANIX_PASSWORD" "https://$NUTANIX_PRISM_CENTRAL_ENDPOINT:9440/api/<namespace>/<version>/<resource>" | jq .
```

## Shell into NDB core (inspection only)

`ndbcli access ndb-core` opens a shell in the NDB core pod. Use it to read log files or check
state. It does not count as the "call from outside" for the test itself.

## Logs not on stdout

Go services log to stdout (`collect-logs.sh` covers them). If a component writes log files inside
the pod:

```bash
kubectl -n $NS exec <pod> -- sh -c 'ls -t /path/to/logs | head'
kubectl -n $NS exec <pod> -- sh -c 'tail -n 2000 /path/to/logs/<file>' | grep -E '<pattern>' | ~/agents/era-airavata-coding-agent/scripts/redact.sh
```

Find the path from the component's logging config in the repo rather than guessing.

## Status of deployed apps

```bash
ndbcli list applications
ndbcli list services
```
