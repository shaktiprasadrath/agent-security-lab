# Ep2 lab: install, verify, remove (3 Dec 2026)

Everything for Episode 2 ran in a temporary WSL2 distro, `agentlab-ep2`, created for the demo and deleted the same day. Nothing was installed in the main Docker Desktop or Kubernetes setup.

## What was installed, and the checks

| Tool | Version | 1. Source + hash | 2. Read it | 3. Signature | 4. Trivy (HIGH/CRITICAL) |
|---|---|---|---|---|---|
| Ubuntu 24.04 WSL image | noble, current | cloud-images.ubuntu.com, SHA-256 matches `SHA256SUMS` | standard Ubuntu image | (signed SHA256SUMS.gpg not checked) | n/a (OS base) |
| Docker Engine | 29.10.1, containerd 2.4.2 | download.docker.com apt repo | official packages | apt verifies the repo key; key fingerprint `9DC8 5822 9FC7 DD38 854A E2D8 8D81 803C 0EBF CD88` (Docker's published key) | n/a |
| gVisor (`runsc`, shim, `gvisor-bin/`) | release-20261130.0 | storage.googleapis.com/gvisor, `sha512sum -c` OK | tarball lists 3 entries + 7 helper binaries; `runsc install` only adds a `runsc` runtime to `/etc/docker/daemon.json` | gVisor does not publish cosign signatures for the tarball: hash only | runsc, sentry, netgofer, metric server: 0. containerd shim: 9 HIGH, checkpointgofer: 5 HIGH (Go standard library DoS bugs). 0 CRITICAL |
| kind | v0.33.0 | GitHub release, `sha256sum -c` OK | | not signed: hash only | 4 HIGH (Go standard library DoS), 0 CRITICAL |
| kubectl | v1.37.3 | dl.k8s.io, `sha256sum -c` OK | | | |
| cosign | v3.1.6 | GitHub release, SHA-256 matches `cosign_checksums.txt` | | | 0 |
| Trivy | 0.77.0 (image `aquasec/trivy`) | Docker Hub | | `cosign verify`: claims validated, transparency log checked (keyless, Trivy's GitHub workflow) | |
| busybox / docker CLI test images | busybox:1.37, docker:29-cli | Docker Hub official images | | | busybox: no OS packages to scan |

The HIGH findings are denial-of-service bugs in Go's HTTP/TLS code. The lab was local, short-lived and exposed nothing, so they were accepted and written down.

## Removal (same day)

1. `kind delete cluster --name agentlab`: "Deleted nodes", then "No kind clusters found".
2. `wsl --unregister agentlab-ep2`: removes the whole distro disk, with Docker Engine, gVisor, kind, kubectl, cosign, every image and volume inside it.
3. Proof: `wsl -l -v` lists only the two distros that were there before. No prune command was run.
4. The downloaded Ubuntu image file is deleted separately (outside the distro).

Kept: only files written for the episode: `runtimeclass.yaml`, `agent-pods.yaml`, `kind-gvisor.yaml`, `demo-transcript.md`.
