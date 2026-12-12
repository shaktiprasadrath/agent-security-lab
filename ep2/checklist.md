# Safe `docker run` checklist for AI agents (Episode 2)

From the Episode 2 lab (3 Dec 2026). Every "seen in the lab" line is in [demo-transcript.md](demo-transcript.md).

## Before you add a sandbox: don't hand over the keys

- [ ] **No Docker socket.** Never `-v /var/run/docker.sock:/var/run/docker.sock`. Whoever can talk to the socket can start a new container with any host folder mounted. Seen in the lab: the agent read a key file from the host in one line.
- [ ] **No `--privileged`.** It switches off most of the container's isolation. If something "only works with privileged", find the one capability or device it needs instead.
- [ ] **No home folder.** Never `-v $HOME:/work`. That hands over `~/.ssh`, `~/.aws`, `~/.kube` and every token in your dotfiles.
- [ ] **Mount only the folder the task needs**, read-only when the task only reads: `-v ./task:/work:ro`.
- [ ] **No secrets in the image or the environment** unless the task needs that exact secret. Prefer a short-lived, narrow token.

## Then add the sandbox (code the agent wrote or downloaded)

- [ ] **Run it under gVisor:** `docker run --runtime=runsc ...` (or a micro-VM runtime such as Kata or Firecracker).
- [ ] **Check from outside, not inside:** `docker inspect --format '{{.HostConfig.Runtime}}' <container>` must print `runsc`. Anything inside the container can be faked.
- [ ] **Leave host sockets closed.** gVisor blocks host Unix sockets by default (`--host-uds=none`). Don't set `dev.gvisor.flag.host-uds=open`: in the lab it re-opened the Docker socket trick.
- [ ] **Kubernetes:** one RuntimeClass (`handler: runsc`, see [runtimeclass.yaml](runtimeclass.yaml)), and `runtimeClassName: gvisor` on the agent's pods only.

## Know the costs

- [ ] **Speed:** test your real workload. Worst case in the lab (1,000,000 one-byte reads): 2.63 s normal, 43.74 s under gVisor.
- [ ] **Compatibility:** `/proc` had 64 entries normally, 25 under gVisor; `/sys/kernel` held only `mm`; `dmesg` was refused. Tools that read host kernel files may fail.
- [ ] **Mounts are still mounts:** a mounted folder was readable under both runtimes. A sandbox protects the host kernel, not what you hand over.

## Installing the tools

- [ ] Verify before installing: release hash, read what it changes, signature where one exists, Trivy scan. See [verify-gvisor.md](verify-gvisor.md).
- [ ] Remove what you installed for a test when you're done, and prove nothing is left.
