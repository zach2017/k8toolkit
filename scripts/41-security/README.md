# 41-security - Security Checks

Find risky workload settings (privileged containers, root users, host access,
extra capabilities, missing limits and probes), compare namespaces with the
Kubernetes Pod Security Standards, and review network isolation and public
exposure. Every script here is read-only: it reports and explains, and never
changes a workload.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-privileged-pods` | List containers that run in privileged mode (full access to the node). | No | `./get-privileged-pods.sh --namespace demo` |
| `get-root-containers` | List containers that are allowed to run as the root user. | No | `./get-root-containers.sh --namespace demo` |
| `get-host-network-pods` | List pods that share the node's network, process or IPC namespace. | No | `./get-host-network-pods.sh --namespace demo` |
| `get-host-path-volumes` | List pods that mount a folder of the node's own file system (hostPath). | No | `./get-host-path-volumes.sh --namespace demo` |
| `get-unrestricted-capabilities` | List containers that add Linux capabilities, keep the default set, or allow privilege escalation. | No | `./get-unrestricted-capabilities.sh --namespace demo` |
| `get-pods-without-limits` | List containers that lack CPU or memory requests or a memory limit. | No | `./get-pods-without-limits.sh --namespace demo` |
| `get-pods-without-probes` | List containers that have no readiness probe or no liveness probe. | No | `./get-pods-without-probes.sh --namespace demo` |
| `check-pod-security-standards` | Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted). | No | `./check-pod-security-standards.sh --namespace demo` |
| `check-namespace-security` | Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets). | No | `./check-namespace-security.sh --namespace demo` |
| `check-network-isolation` | Review how well a namespace is isolated on the network (NetworkPolicies, Istio mTLS and authorization, exposed Services). | No | `./check-network-isolation.sh --namespace demo` |
| `check-public-services` | List everything that is reachable from outside the cluster (load balancers, node ports, Ingress and gateway hosts). | No | `./check-public-services.sh --all-namespaces` |
| `generate-security-report` | Produce one security report for the whole cluster (risky workloads, RBAC, exposure, isolation). | No | `./generate-security-report.sh ` |

More: [docs/32-Security-Best-Practices.md](../../docs/32-Security-Best-Practices.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/security/pod-security-standards/>
- <https://kubernetes.io/docs/concepts/security/pod-security-admission/>
- <https://kubernetes.io/docs/concepts/security/security-checklist/>
