# Episode 2 demo: real output (3 Dec 2026)

Lab: temporary WSL2 Ubuntu 24.04, Docker Engine 29.10.1, gVisor release-20261130.0, kind v0.33.0 (Kubernetes v1.37.0). The file `agent.env` holds a fake key made for the demo.

```
##### PART 1: same command, two runtimes
$ docker run --rm busybox:1.37 cat /proc/version
Linux version 6.6.87.2-microsoft-standard-WSL2 (root@439a258ad544) (gcc (GCC) 11.2.0, GNU ld (GNU Binutils) 2.37) #1 SMP PREEMPT_DYNAMIC Thu Jun  5 18:30:46 UTC 2025

$ docker run --rm --runtime=runsc busybox:1.37 cat /proc/version
Linux version 4.19.0-gvisor #1 SMP Sun Jan 10 15:06:54 PST 2016

$ docker run --rm --runtime=runsc busybox:1.37 dmesg | head -8
dmesg: klogctl: Operation not permitted

$ docker run -d --name agentlab-agent --runtime=runsc busybox:1.37 sleep 300
bd437dcdce5ea123be2e16cfdd8afd3b6f02ce23707d11691b9920aebb00d2ff

$ docker inspect --format '{{.HostConfig.Runtime}}' agentlab-agent
runsc

$ docker rm -f agentlab-agent
agentlab-agent

##### PART 2: handed-over access works in BOTH runtimes
$ docker run --rm -v /root/agentlab-files:/work busybox:1.37 cat /work/agent.env
FAKE_API_KEY=demo-only-not-real

$ docker run --rm --runtime=runsc -v /root/agentlab-files:/work busybox:1.37 cat /work/agent.env
FAKE_API_KEY=demo-only-not-real

## docker.sock mounted: the agent starts a NEW container with the host disk
$ docker run --rm -v /var/run/docker.sock:/var/run/docker.sock docker:29-cli docker run --rm -v /root/agentlab-files:/host-files busybox:1.37 cat /host-files/agent.env
FAKE_API_KEY=demo-only-not-real

$ docker run --rm --runtime=runsc -v /var/run/docker.sock:/var/run/docker.sock docker:29-cli docker run --rm -v /root/agentlab-files:/host-files busybox:1.37 cat /host-files/agent.env
Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?

##### PART 3: cost: syscall-heavy loop (1,000,000 one-byte reads)
$ docker run --rm busybox:1.37 sh -c 'time dd if=/dev/zero of=/dev/null bs=1 count=1000000'
1000000+0 records in
1000000+0 records out
1000000 bytes (976.6KB) copied, 2.630764 seconds, 371.2KB/s
real	0m 2.63s
user	0m 1.25s
sys	0m 1.37s

$ docker run --rm --runtime=runsc busybox:1.37 sh -c 'time dd if=/dev/zero of=/dev/null bs=1 count=1000000'
1000000+0 records in
1000000+0 records out
1000000 bytes (976.6KB) copied, 43.722194 seconds, 22.3KB/s
real	0m 43.74s
user	0m 39.24s
sys	0m 1.92s

##### PART 4: compatibility: host-only files
$ docker run --rm busybox:1.37 sh -c 'ls /proc | grep -c . ; ls /sys/kernel | head -3'
64
address_bits
boot_params
btf

$ docker run --rm --runtime=runsc busybox:1.37 sh -c 'ls /proc | grep -c . ; ls /sys/kernel | head -3'
25
mm

##### PART 5: Kubernetes RuntimeClass
$ cat /root/runtimeclass.yaml
apiVersion: node.k8s.io/v1
kind: RuntimeClass
metadata:
  name: gvisor
handler: runsc

$ kubectl apply -f /root/runtimeclass.yaml
runtimeclass.node.k8s.io/gvisor created

$ kubectl create namespace agentlab-sandbox
namespace/agentlab-sandbox created

$ kubectl apply -f /root/agent-pods.yaml
pod/agent-plain created
pod/agent-gvisor created

$ kubectl -n agentlab-sandbox wait --for=condition=Ready pod/agent-plain pod/agent-gvisor --timeout=120s
pod/agent-plain condition met
pod/agent-gvisor condition met

$ kubectl -n agentlab-sandbox get pods -o custom-columns=NAME:.metadata.name,RUNTIME:.spec.runtimeClassName,STATUS:.status.phase
NAME           RUNTIME   STATUS
agent-gvisor   gvisor    Running
agent-plain    <none>    Running

$ kubectl -n agentlab-sandbox exec agent-plain -- cat /proc/version
Linux version 6.6.87.2-microsoft-standard-WSL2 (root@439a258ad544) (gcc (GCC) 11.2.0, GNU ld (GNU Binutils) 2.37) #1 SMP PREEMPT_DYNAMIC Thu Jun  5 18:30:46 UTC 2025

$ kubectl -n agentlab-sandbox exec agent-gvisor -- cat /proc/version
Linux version 4.19.0-gvisor #1 SMP Sun Jan 10 15:06:54 PST 2016

$ docker run --rm --runtime=runsc --annotation dev.gvisor.flag.host-uds=open -v /var/run/docker.sock:/var/run/docker.sock docker:29-cli docker run --rm -v /root/agentlab-files:/host-files busybox:1.37 cat /host-files/agent.env
FAKE_API_KEY=demo-only-not-real
```
