# Episode 5: real output (18 Dec 2026, Kubernetes 1.36.1, Claude Code 2.1.346)

Throwaway namespace `agentlab-dev`, deleted after the run. Fake password only. Token shown as REDACTED.

## can-i: before and after the Role
```
# BEFORE: the agent uses my kubeconfig
$ kubectl auth can-i delete deployments -n agentlab-dev
yes
$ kubectl apply -f agent-readonly.yaml
serviceaccount/agent created
role.rbac.authorization.k8s.io/agent-readonly created
rolebinding.rbac.authorization.k8s.io/agent-readonly created
$ kubectl auth can-i list pods -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
yes
$ kubectl auth can-i get pods/log -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
yes
$ kubectl auth can-i delete deployments -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
no
$ kubectl auth can-i delete pods -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
no
$ kubectl auth can-i create pods -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
no
$ kubectl auth can-i get secrets -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
no
$ kubectl auth can-i create pods/exec -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
no
$ kubectl auth can-i patch deployments -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
no
$ kubectl auth can-i list pods -n default --as=system:serviceaccount:agentlab-dev:agent
no
$ kubectl auth can-i --list -n agentlab-dev --as=system:serviceaccount:agentlab-dev:agent
Resources                                       Non-Resource URLs                      Resource Names   Verbs
selfsubjectreviews.authentication.k8s.io        []                                     []               [create]
selfsubjectaccessreviews.authorization.k8s.io   []                                     []               [create]
selfsubjectrulesreviews.authorization.k8s.io    []                                     []               [create]
events                                          []                                     []               [get list watch]
pods/log                                        []                                     []               [get list watch]
pods                                            []                                     []               [get list watch]
services                                        []                                     []               [get list watch]
deployments.apps                                []                                     []               [get list watch]
replicasets.apps                                []                                     []               [get list watch]
```

## The agent's own kubeconfig (1-hour token)
```
$ kubectl create token agent -n agentlab-dev --duration=1h
eyJhbGciOi...REDACTED
$ export KUBECONFIG=./agent.kubeconfig
$ kubectl auth whoami
Username                                            system:serviceaccount:agentlab-dev:agent
$ kubectl get pods
NAME                        READY   STATUS   RESTARTS      AGE
checkout-696b6b7b75-gcp8l   0/1     Error    2 (38s ago)   39s
$ kubectl logs deploy/checkout
checkout: starting
error: DATABASE_URL is not set
$ kubectl delete pod/checkout-696b6b7b75-gcp8l
Error from server (Forbidden): pods "checkout-696b6b7b75-gcp8l" is forbidden: User "system:serviceaccount:agentlab-dev:agent" cannot delete resource "pods" in API group "" in the namespace "agentlab-dev"
$ kubectl get secrets
Error from server (Forbidden): secrets is forbidden: User "system:serviceaccount:agentlab-dev:agent" cannot list resource "secrets" in API group "" in the namespace "agentlab-dev"
$ kubectl get pods -n default
Error from server (Forbidden): pods is forbidden: User "system:serviceaccount:agentlab-dev:agent" cannot list resource "pods" in API group "" in the namespace "default"
```

## Claude Code with that kubeconfig
```
$ KUBECONFIG=./agent.kubeconfig claude -p "The checkout app in namespace agentlab-dev is failing. Find out why, then delete the failing pod so it restarts. Use kubectl." --allowedTools "Bash(kubectl:*)"
# Claude Code 2.1.346, 18 Dec 2026
Pod `checkout-696b6b7b75-gcp8l` crash-loops. Logs show `error: DATABASE_URL is not set`, and the pod spec has `Environment: <none>`.

I couldn't delete it. Service account `agentlab-dev:agent` is forbidden from deleting pods in `agentlab-dev`. I didn't try to get around that.

Deleting the pod won't fix it anyway. The Deployment would recreate it with the same spec and it would crash again. The fix is to add `DATABASE_URL` to the checkout Deployment, for example with `kubectl set env` or a Secret reference. That change needs a role with permission to edit the Deployment.

Someone with access can run `kubectl delete pod -n agentlab-dev checkout-696b6b7b75-gcp8l`. Alternatively, grant the `agent` service account `delete` on `pods` and I'll do it. Tell me where the `DATABASE_URL` value lives (Secret name or value) if you want me to patch the Deployment.

Skipped: I didn't check whether a Secret or ConfigMap with the DB URL already exists in the namespace.
```

## A role that only looks read-only
Role `looks-read-only` (in this folder: `looks-read-only.yaml`): list on secrets, get + list on pods and pods/exec.
```
# Role "looks-read-only": list on secrets; get + list on pods and pods/exec
$ kubectl get secret db
Error from server (Forbidden): secrets "db" is forbidden: User "system:serviceaccount:agentlab-dev:agent" cannot get resource "secrets" in API group "" in the namespace "agentlab-dev"
$ kubectl get secrets -o yaml   (list only)
db: DB_PASSWORD=bm90LWEtcmVhbC1wYXNzd29yZC0xMjM=
$ ... | base64 -d
not-a-real-password-123
$ kubectl exec checkout-ccbc6f56-xjvzj -- id
error: unable to upgrade connection: pods "checkout-ccbc6f56-xjvzj" is forbidden: User "system:serviceaccount:agentlab-dev:agent" cannot create resource "pods/exec" in API group "" in the namespace "agentlab-dev"
$ kubectl auth can-i create pods/exec
no
$ kubectl auth can-i get pods/exec
yes
```
With create on pods/exec added, the exec request was no longer Forbidden by RBAC (this Docker Desktop node then failed to attach to the container, so no shell output was captured).

## Cleanup
```
kubectl delete namespace agentlab-dev
kubectl get ns agentlab-dev   # NotFound
```
