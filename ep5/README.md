# Episode 5: Your AI agent doesn't need admin (read-only Kubernetes access, keyword SECURE)

Tested 18 Dec 2026 on **Kubernetes 1.36.1** with **Claude Code 2.1.346**, in a throwaway namespace `agentlab-dev` (deleted after). Fake password only. Full output: [`demo-transcript.md`](demo-transcript.md).

## The file
[`agent-readonly.yaml`](agent-readonly.yaml): a ServiceAccount `agent`, a Role `agent-readonly` (get, list, watch on pods, pods/log, services, events, and on deployments and replicasets in the `apps` group), and a RoleBinding. Keep the core group (`""`) and `apps` in separate rules: mixing them in one rule grants odd combinations like `services.apps`.

```bash
kubectl create namespace agentlab-dev
kubectl apply -f agent-readonly.yaml
```

## Prove it
```bash
SA=system:serviceaccount:agentlab-dev:agent
kubectl auth can-i list pods            -n agentlab-dev --as=$SA   # yes
kubectl auth can-i delete deployments   -n agentlab-dev --as=$SA   # no
kubectl auth can-i get secrets          -n agentlab-dev --as=$SA   # no
kubectl auth can-i list pods            -n default      --as=$SA   # no
kubectl auth can-i --list               -n agentlab-dev --as=$SA
```

## Give the agent its own short-lived kubeconfig
```bash
TOKEN=$(kubectl create token agent -n agentlab-dev --duration=1h)
SERVER=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
kubectl config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > ca.crt
export KUBECONFIG=./agent.kubeconfig
kubectl config set-cluster lab --server="$SERVER" --certificate-authority=ca.crt --embed-certs=true
kubectl config set-credentials agent --token="$TOKEN"
kubectl config set-context agent --cluster=lab --user=agent --namespace=agentlab-dev
kubectl config use-context agent
rm ca.crt
```
Start the agent with that `KUBECONFIG`. Never commit `agent.kubeconfig`: it holds the token. In the test, Claude Code found the bug (`DATABASE_URL is not set`), then said deleting the pod was forbidden and that it didn't try to get around that.

## Checklist
- [ ] The agent has its own ServiceAccount. It never gets your kubeconfig.
- [ ] A **Role**, not a ClusterRole, with get, list, watch only.
- [ ] **No secrets, not even `list`.** In the test, `get secret db` was Forbidden, but `list` printed every secret with its value ([`looks-read-only.yaml`](looks-read-only.yaml) is the bad example). The built-in `view` role leaves secrets out.
- [ ] **No `pods/exec`.** `kubectl exec` needs `create` on `pods/exec`, a shell in the container. (`get` alone was refused on 1.36.1.)
- [ ] **No wildcards** (`*`) in verbs or resources: they also match resources added later.
- [ ] Short-lived tokens (`kubectl create token --duration`).
- [ ] Check with `kubectl auth can-i --list --as=...` before you trust it.

## Sources
- kubernetes.io: Using RBAC Authorization (Role vs ClusterRole, user-facing roles, wildcard and secrets warnings), `kubectl auth can-i`, `kubectl create token`.
