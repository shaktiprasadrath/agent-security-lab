# Episode 7: External Secrets Operator + HashiCorp Vault, and the permission that undoes it

Tested 30 Dec 2026, one run: Kubernetes 1.37.0 (kind 0.33.0), External Secrets Operator 3.0.0, Vault 2.2.3 in dev mode. All passwords are fake.

## What happened
| Test | Result |
|---|---|
| Sync from Vault | `SecretSynced` |
| Change the password in Vault (1 minute refresh) | Kubernetes Secret updated after 56 s |
| Environment variable in the running pod | still the old password, until the pod restarted |
| Same Secret mounted as a file | updated about 24 s after the Secret, no restart |
| Read-only agent: get secrets, exec, logs | no, no, yes |
| Same agent + `create pods` | still can't get secrets, but its new pod printed the password |
| Same pod in the agent's own namespace | `secret "orders-db" not found`, never started |

Full output: [results.txt](results.txt)

## The checklist
1. Keep the original in Vault, not in Git.
2. One Vault policy per app, one path each.
3. The agent gets no access to secrets, and no shell.
4. The agent never creates pods in the app's namespace. Give it its own, with no secrets in it. That also covers Deployments, Jobs and anything else that makes pods.
5. Never log a password. The agent reads your logs.

## Run it yourself (throwaway cluster only)
```bash
export KC=./kubeconfig
kind create cluster --name agentlab-ep7 --image kindest/node:v1.37.0 --kubeconfig $KC
helm install external-secrets external-secrets --repo https://charts.external-secrets.io --version 3.0.0 \
  -n external-secrets --create-namespace --kubeconfig $KC --wait
kubectl --kubeconfig $KC create ns agentlab-vault
kubectl --kubeconfig $KC apply -f vault.yaml
kubectl --kubeconfig $KC -n agentlab-vault rollout status deploy/vault
bash tests.sh
```
Clean up: `kind delete cluster --name agentlab-ep7 --kubeconfig ./kubeconfig`, then delete the `kubeconfig` file.

Vault dev mode keeps everything in memory, has no TLS and uses a fixed token. Never use it in production.
