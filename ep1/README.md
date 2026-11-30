# Episode 1: an AI agent may not delete prod (Kyverno)

Tested 28 Nov 2026 with Kyverno v1.20.0 on Kubernetes v1.34.1.

| File | What it is |
|---|---|
| [`block-prod-delete.yaml`](block-prod-delete.yaml) | The Kyverno `ValidatingPolicy`: denies DELETE on namespaces labelled `agentlab=true` and `env=prod` |
| [`prod-namespace.yaml`](prod-namespace.yaml) | The pretend prod namespace with one ConfigMap |
| [`demo-transcript.md`](demo-transcript.md) | The real commands and output from the video |
| [`install-checklist.md`](install-checklist.md) | 4 checks before you install a tool into your cluster |
| [`cleanup-checklist.md`](cleanup-checklist.md) | How to remove Kyverno completely, including the webhooks it creates at runtime |

## Try it

```bash
# 1. Install Kyverno v1.20.0 (run install-checklist.md first)
kubectl create -f install.yaml

# 2. Pretend prod, then the policy
kubectl apply -f prod-namespace.yaml
kubectl apply -f block-prod-delete.yaml
kubectl get validatingpolicy block-prod-namespace-delete   # wait for READY true

# 3. The agent's command: now denied
kubectl delete namespace agentlab-prod
```

## Gotcha

Most tutorials still show the old `kyverno.io/v1` `ClusterPolicy`. Kyverno v1.20 refuses it:
"Kyverno v1.20 removed execution of legacy kyverno.io policy types and no longer accepts create or update requests for them".
Use the CEL-based `ValidatingPolicy` (`policies.kyverno.io/v1`), as in this folder.

## Why the `agentlab` label

So this demo policy can never match anything else in your cluster. For real use, change the labels to match your own prod namespaces, and test on a throwaway cluster first.
