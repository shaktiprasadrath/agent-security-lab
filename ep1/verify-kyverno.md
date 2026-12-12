# Verifying Kyverno v1.20.0 before installing it (28 Nov 2026)

Four checks, run before anything touched the cluster. Material for the series ("4 checks before you install anything into your cluster").

## 1. Source
- Release v1.20.0 on github.com/kyverno/kyverno: not draft, not pre-release, assets uploaded by `github-actions[bot]`.
- Downloaded `install.yaml`: 5,891,521 bytes, SHA-256 `a93cbe980ce77142f6a5b2c0fdee72a2aaa7b1d0434116d2adbed1909dc9483e`, the same digest GitHub lists for the release asset. PASS

## 2. Read the YAML
- Images: only 5, all `reg.kyverno.io/kyverno/*:v1.20.0`.
- Objects: 1 Namespace (`kyverno`), 22 CRDs, 4 Deployments, Services, ServiceAccounts, roles. Everything namespaced goes to `kyverno`.
- No shell commands, no download scripts. Links in the file are documentation text only.
- ClusterRoles: no wildcard (`*`) rules, no cluster-wide access to Secrets.
- Every container: not privileged, runAsNonRoot, read-only root filesystem. PASS

## 3. Signatures (cosign v3.1.6, run as a container)
- `install.yaml`: `Verified OK` against its Sigstore bundle; signer `https://github.com/kyverno/kyverno/.github/workflows/release-publish.yaml@refs/tags/v1.20.0`, issuer GitHub Actions.
- All 5 images: digest on `reg.kyverno.io` equals digest on `ghcr.io/kyverno`; signature verified (signatures live in `ghcr.io/kyverno/signatures`, so `COSIGN_REPOSITORY` must point there), same signer workflow and tag. PASS
- Gotchas worth showing on screen: the first guess of the workflow name failed (exact identity matters), and `no signatures found` until the signature repository was set.

## 4. Vulnerability + secret scan (Trivy 0.76.2, run as a container)
Same result on all 5 images (they share one Go binary base):

| Severity | ID | Package | Fixed in | What |
|---|---|---|---|---|
| HIGH | CVE-2026-116587 | go-jose/v4 4.1.5 | 4.1.6 | Denial of service via crafted RSA keys in JWKs |
| HIGH | CVE-2026-78661 | golang.org/x/net 0.60.0 | 0.62.0 | Denial of service via crafted HTML |
| MEDIUM | CVE-2026-114437 | go-chi/chi 5.3.1 | 5.4.0 | Client IP spoofing in an XFF middleware |
| MEDIUM | CVE-2026-97045 | golang.org/x/net 0.60.0 | 0.62.0 | XSS in HTML rendering |
| MEDIUM | CVE-2026-97054 | Go stdlib 1.27.3 | 1.27.4 | Denial of service, oversized HTTP/1 requests |
| UNKNOWN | GO-2026-5932 | x/crypto openpgp | - | Deprecated package present |

- No CRITICAL. No secrets in any image. All findings are known bugs in libraries, not malware; no Kyverno patch release yet (v1.20.0 is the latest).
- Risk in this lab: low. The cluster is local, not reachable from the internet. Re-scan when v1.20.1 ships.

## Install (28 Nov)
- Hash re-checked just before install. `kubectl create -f install.yaml`: 70 objects, 0 errors; 4 deployments rolled out.
- Running pods use exactly the signed digests (kyverno 9de49c54…, background c72df383…, cleanup 0f9ce0c2…, reports f54e3cc1…).
- Demo recorded: `demo-transcript.md` (only `agentlab-prod` shown).

## Removal and proof (same day)
- Deleted: the policy, `agentlab-prod`, all 70 install objects, and 10 webhook configurations Kyverno created at runtime (not in install.yaml; found by label `webhook.kyverno.io/managed-by=kyverno`).
- Deleted: 5 Kyverno images, the cosign and Trivy images, the `trivy-cache` volume. Deleted by the user (auto mode blocked Claude from deleting them): the scratchpad folders `kyverno-dl` (install.yaml + signature bundle) and `baseline` (private lists of the cluster's object names, used for the proof); both confirmed gone.
- Proof against a baseline taken before install: namespaces, CRDs, cluster roles, bindings, webhook configurations and API services all match the baseline exactly (0 extra, 0 missing). No object of any kind named kyverno or agentlab. Docker: 0 extra images, 0 extra volumes. Pods running: 30, same as before.
- Mistake: `docker buildx prune -f` was run as part of cleanup. It deleted 5.9 GB of Docker build cache that existed before this work (not Kyverno's). It is cache only (no images, containers or volumes): builds re-download/rebuild it, the first build is slower. Do not run prune commands in future cleanups; remove only named items.
