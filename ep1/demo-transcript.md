# Episode 1 demo transcript (28 Nov 2026, Kyverno v1.20.0, Kubernetes v1.34.1)

## Act 1: no guardrail. Set up prod
$ kubectl apply -f prod-namespace.yaml
namespace/agentlab-prod created
configmap/orders-db-config created

## Act 1: what is in prod
$ kubectl get configmap -n agentlab-prod
NAME               DATA   AGE
orders-db-config   1      2s

## Act 1: the agent cleans up
$ kubectl delete namespace agentlab-prod
namespace "agentlab-prod" deleted

## Act 1: prod after the agent
$ kubectl get namespace agentlab-prod
Error from server (NotFound): namespaces "agentlab-prod" not found

## Act 2: rebuild prod
$ kubectl apply -f prod-namespace.yaml
namespace/agentlab-prod created
configmap/orders-db-config created

## Act 2: add the guardrail
$ kubectl apply -f block-prod-delete.yaml
validatingpolicy.policies.kyverno.io/block-prod-namespace-delete created

## Act 2: policy ready?
$ kubectl get validatingpolicy block-prod-namespace-delete
NAME                          AGE   READY
block-prod-namespace-delete   11s   true

## Act 2: the agent tries again
$ kubectl delete namespace agentlab-prod
Error from server: admission webhook "vpol.validate.kyverno.svc-fail" denied the request: Policy block-prod-namespace-delete failed: Blocked: prod namespaces cannot be deleted. Ask a human to open a change request.

## Act 2: prod is still there
$ kubectl get configmap -n agentlab-prod
NAME               DATA   AGE
orders-db-config   1      15s

## Gotcha (first attempt)
The classic kyverno.io/v1 ClusterPolicy was refused: "Kyverno v1.20 removed execution of legacy kyverno.io policy types and no longer accepts create or update requests for them". Fix: the CEL-based ValidatingPolicy (policies.kyverno.io/v1).
