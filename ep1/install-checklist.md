# 4 checks before you install anything into your cluster

Shown with Kyverno v1.20.0 (28 Nov 2026). The same 4 checks work for any tool that ships a manifest and images.

## 1. Source: the hash

Download `install.yaml` from the official release page and compare its SHA-256 with the digest GitHub shows for that release asset.

```bash
sha256sum install.yaml
# Kyverno v1.20.0: a93cbe980ce77142f6a5b2c0fdee72a2aaa7b1d0434116d2adbed1909dc9483e
```

Same digest = same file, byte for byte. Also check the release is not a draft or pre-release.

## 2. Read the YAML

Before it runs, know what it does:

```bash
grep 'image:' install.yaml | sort -u                    # which images? (Kyverno: 5, all its own)
grep -nE 'curl|wget|sh -c|bash -c' install.yaml          # any scripts or downloads?
grep -n '"\*"' install.yaml                              # any wildcard permissions?
```

Also look at the ClusterRoles (cluster-wide access to Secrets?) and the securityContext of each container (privileged? runs as root? writable root filesystem?).
Kyverno v1.20.0: 5 images, no scripts, no wildcard rules, no cluster-wide Secrets access, every container non-root with a read-only root filesystem.

## 3. Signature: cosign

Was the file signed by the project's own release workflow?

```bash
cosign verify-blob install.yaml \
  --bundle install.yaml.sigstore.json \
  --certificate-identity 'https://github.com/kyverno/kyverno/.github/workflows/release-publish.yaml@refs/tags/v1.20.0' \
  --certificate-oidc-issuer 'https://token.actions.githubusercontent.com'
# Verified OK
```

And each image (Kyverno keeps image signatures in a separate repository):

```bash
export COSIGN_REPOSITORY=ghcr.io/kyverno/signatures
cosign verify ghcr.io/kyverno/kyverno:v1.20.0 \
  --certificate-identity 'https://github.com/kyverno/kyverno/.github/workflows/release-publish.yaml@refs/tags/v1.20.0' \
  --certificate-oidc-issuer 'https://token.actions.githubusercontent.com'
```

Gotchas:
- The signer identity must match exactly. A guessed workflow name (`release.yaml`) fails.
- Without `COSIGN_REPOSITORY`, cosign says `no signatures found`.

## 4. Scan: Trivy

Known vulnerabilities or secrets baked into the images?

```bash
trivy image --scanners vuln,secret reg.kyverno.io/kyverno/kyverno:v1.20.0
```

Kyverno v1.20.0 (28 Nov 2026): 0 critical, 0 secrets, 2 high and 3 medium bugs in libraries (go-jose, golang.org/x/net, go-chi, Go stdlib), all with upstream fixes but no Kyverno patch release yet.
In a local lab that is an acceptable risk. On a real cluster: write it down, and scan again when the patch ships.

## After installing

Check the running pods use exactly the image digests you verified, not just the same tags.
