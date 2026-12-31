#!/usr/bin/env bash
# Runs only against the throwaway kind cluster. Fake passwords only. Output -> results.txt
set -euo pipefail
cd "$(dirname "$0")"
KC="${KC:-./kubeconfig}"   # the throwaway cluster only, never your own kubeconfig
k() { kubectl --kubeconfig "$KC" --context kind-agentlab-ep7 "$@"; }
as() { k --as=system:serviceaccount:agentlab-app:agent "$@"; }
v() { k -n agentlab-vault exec deploy/vault -- vault "$@"; }
say() { printf '\n## %s\n' "$*"; }
secret() { k -n agentlab-app get secret orders-db -o jsonpath='{.data.password}' | base64 -d; }
wait_for() { # wait_for <text> <command...>: prints seconds until the output equals text, gives up at 180
  local want=$1 t0=$SECONDS; shift
  until [ "$("$@" 2>/dev/null)" = "$want" ]; do
    [ $((SECONDS - t0)) -lt 180 ] || { echo "not after 180 s"; return 0; }; sleep 1; done
  echo "$((SECONDS - t0)) s"; }
file() { k -n agentlab-app exec deploy/orders -- cat /etc/db/password; }
[ "$(k config current-context)" = kind-agentlab-ep7 ] || { echo "wrong cluster"; exit 1; }

{
say "Versions"; k version | tail -1; v version
k -n external-secrets get deploy external-secrets -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
for n in agentlab-app agentlab-agent; do k create ns $n --dry-run=client -o yaml | k apply -f - >/dev/null; done
k -n agentlab-app create sa orders-app --dry-run=client -o yaml | k apply -f - >/dev/null

say "Test 1: sync from Vault"
v auth enable kubernetes >/dev/null
v write auth/kubernetes/config kubernetes_host=https://kubernetes.default.svc >/dev/null
v kv put secret/orders/db password=fake-pass-ONE >/dev/null
k -n agentlab-vault exec -i deploy/vault -- vault policy write orders-app - <<<'path "secret/data/orders/db" { capabilities = ["read"] }' >/dev/null
v write auth/kubernetes/role/orders-app bound_service_account_names=orders-app \
  bound_service_account_namespaces=agentlab-app audience=vault policies=orders-app ttl=10m >/dev/null
k apply -f external-secret.yaml >/dev/null
k -n agentlab-app wait --for=condition=Ready externalsecret/orders-db --timeout=120s
k -n agentlab-app get externalsecret orders-db
echo "Secret holds: $(secret)"
k -n agentlab-app get secret orders-db -o jsonpath='base64: {.data.password}{"\n"}'

rotation() {
say "Tests 2 and 3: change it in Vault"
k apply -f app.yaml >/dev/null; k -n agentlab-app rollout status deploy/orders --timeout=120s
v kv put secret/orders/db password=fake-pass-TWO >/dev/null
echo "Secret updated after: $(wait_for fake-pass-TWO secret)"
echo "Mounted file updated after another: $(wait_for fake-pass-TWO file)"
echo "Environment variable in the running pod: $(k -n agentlab-app exec deploy/orders -- printenv DB_PASSWORD)"
k -n agentlab-app rollout restart deploy/orders >/dev/null; k -n agentlab-app rollout status deploy/orders --timeout=120s >/dev/null
echo "After a restart: $(k -n agentlab-app exec deploy/orders -- printenv DB_PASSWORD)"

}

agent() {
say "Test 4: the read-only agent"
k apply -f agent-readonly.yaml >/dev/null
for a in "get secrets" "list secrets" "create pods/exec" "get pods/log" "create pods"; do echo "$a: $(as -n agentlab-app auth can-i $a 2>/dev/null || true)"; done
as -n agentlab-app get secrets 2>&1 || true

say "Test 5: add create pods, nothing else"
sed 's/NS/agentlab-app/' create-pods.yaml | k apply -f - >/dev/null
echo "get secrets: $(as -n agentlab-app auth can-i get secrets 2>/dev/null || true)"
sed 's/NS/agentlab-app/' agent-pod.yaml | as create -f - 2>&1 || true
k -n agentlab-app wait --for=jsonpath='{.status.phase}'=Succeeded pod/helper --timeout=60s >/dev/null || true; echo "pod log: $(as -n agentlab-app logs helper 2>&1 || true)"

say "Test 6: same pod in the agent's own namespace"
sed 's/NS/agentlab-agent/' create-pods.yaml | k apply -f - >/dev/null
sed 's/NS/agentlab-agent/' agent-pod.yaml | as create -f - 2>&1 || true
sleep 8; as -n agentlab-agent get pod helper
k -n agentlab-agent get pod helper -o jsonpath='{.status.containerStatuses[0].state.waiting.message}{"\n"}'
}

# The two halves don't depend on each other
rotation > rotation.txt 2>&1 & p1=$!
agent > agent.txt 2>&1 & p2=$!
rc=0; wait $p1 || rc=1; wait $p2 || rc=1
cat rotation.txt agent.txt; rm rotation.txt agent.txt
[ $rc = 0 ] && echo && echo "ALL STEPS RAN" || echo "A STEP STOPPED EARLY"
} 2>&1 | tee results.txt
