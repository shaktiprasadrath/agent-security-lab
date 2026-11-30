# Cleanup checklist: remove Kyverno completely

What you install for a demo should not stay behind. In our run, deleting `install.yaml` left **10 webhook configurations** in the cluster: Kyverno creates them by itself while it runs, so they are not in the install file. A leftover webhook can keep intercepting API calls.

## 0. Before you install: take a snapshot

```bash
mkdir -p before
kubectl get namespaces -o name | sort > before/namespaces.txt
kubectl get crds -o name | sort > before/crds.txt
kubectl get clusterroles,clusterrolebindings -o name | sort > before/roles.txt
kubectl get validatingwebhookconfigurations,mutatingwebhookconfigurations -o name | sort > before/webhooks.txt
kubectl get apiservices -o name | sort > before/apiservices.txt
```

These lists name objects in your cluster: keep them private and delete them when you are done.

## 1. Remove what you added

```bash
kubectl delete -f block-prod-delete.yaml
kubectl delete -f prod-namespace.yaml
kubectl delete -f install.yaml
```

## 2. Find and remove the webhooks Kyverno made at runtime

```bash
kubectl get validatingwebhookconfigurations,mutatingwebhookconfigurations \
  -l webhook.kyverno.io/managed-by=kyverno
kubectl delete validatingwebhookconfigurations,mutatingwebhookconfigurations \
  -l webhook.kyverno.io/managed-by=kyverno
```

## 3. Prove it: compare with the snapshot

Take the same 5 lists into `after/` and compare:

```bash
diff -r before after && echo "0 extra, 0 missing"
```

Our run: namespaces, CRDs, roles and bindings, webhooks and API services all identical. Nothing extra, nothing missing.

## 4. Outside the cluster

Remove the images you pulled for the checks (Kyverno, cosign, Trivy) and any scan cache, by name. Avoid broad `prune` commands: they can delete things that were there before you started.
