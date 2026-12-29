# Security Best Practices

> The rules the toolkit follows, and the checks that tell you how your namespace is doing.

This guide has 18 parts, always in the same order. New to the topic? Read parts 1 to 6. In a hurry? Go to part 10.

| | | |
|---|---|---|
| [1. What it is](#1-what-it-is) | [2. Why it matters](#2-why-it-matters) | [3. How it works](#3-how-it-works) |
| [4. Grocery store analogy](#4-grocery-store-analogy) | [5. School analogy](#5-school-analogy) | [6. Architecture diagram](#6-architecture-diagram) |
| [7. Prerequisites](#7-prerequisites) | [8. Installation steps](#8-installation-steps) | [9. Configuration](#9-configuration) |
| [10. Commands](#10-commands) | [11. Explanation of every command](#11-explanation-of-every-command) | [12. Expected output](#12-expected-output) |
| [13. Verification](#13-verification) | [14. Common mistakes](#14-common-mistakes) | [15. Troubleshooting](#15-troubleshooting) |
| [16. Security considerations](#16-security-considerations) | [17. Cleanup](#17-cleanup) | [18. Official links](#18-official-links) |

## 1. What it is

Security here means a few plain habits: give everyone the smallest rights that work, never show or type secrets, encrypt traffic, close doors that need not be open, and ask before deleting.

## 2. Why it matters

Most incidents are not clever attacks. They are a password in a script, a dashboard open to the internet, a pod running as root, a "temporary" exception nobody removed.

## 3. How it works

The toolkit builds the habits into the scripts: secrets are read from prompts or protected files and stored only as Kubernetes Secrets; deletions need `--yes`; system namespaces are protected; images are pinned; containers run without root.

The security scripts read your namespace and report what does not follow the rules, with the exact objects.

## 4. Grocery store analogy

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be?

## 5. School analogy

Security checks are like the caretaker's evening round: are the doors locked and the windows shut?

## 6. Architecture diagram

**Role-based authorization**

```mermaid
flowchart LR
  V["viewer"] --> RP["read products"]
  U["user"] --> RP
  U --> RI["read inventory"]
  D["developer"] --> RP
  D --> RI
  D --> WP["create and update products"]
  AD["admin"] --> RP
  AD --> RI
  AD --> WP
  AD --> DP["delete products"]
  AD --> ST["admin status"]
  SR["service-reader"] --> RP
  SW["service-writer"] --> RP
  SW --> WP
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` with read access to the namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Get the overview: `check-namespace-security`.
2. Look at pods: `check-pod-security-standards`, `get-root-containers`, `get-privileged-pods`.
3. Look at the network: `check-network-isolation` and `check-public-services`.
4. Look at rights: `get-effective-permissions`.
5. Write it down: `generate-security-report`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `PROTECTED_NAMESPACES` | `default,kube-system,kube-public,kube-node-lease,istio-system,aks-istio-system,gatekeeper-system,calico-system,tigera-operator` | Namespaces the toolkit refuses to delete or clean. |
| `PROTECTED_CONTEXTS` | `*prod*,*production*` | Contexts in which destructive scripts refuse to run. |
| `MTLS_MODE` | `STRICT` | The mTLS mode the demonstration aims for. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets) | `./scripts/41-security/check-namespace-security.sh --namespace demo` | `scripts\41-security\check-namespace-security.bat --namespace demo` |
| Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted) | `./scripts/41-security/check-pod-security-standards.sh --namespace demo` | `scripts\41-security\check-pod-security-standards.bat --namespace demo` |
| Review how well a namespace is isolated on the network (NetworkPolicies, Istio mTLS and authorization, exposed Services) | `./scripts/41-security/check-network-isolation.sh --namespace demo` | `scripts\41-security\check-network-isolation.bat --namespace demo` |
| List everything that is reachable from outside the cluster (load balancers, node ports, Ingress and gateway hosts) | `./scripts/41-security/check-public-services.sh --all-namespaces` | `scripts\41-security\check-public-services.bat --all-namespaces` |
| List containers that are allowed to run as the root user | `./scripts/41-security/get-root-containers.sh --namespace demo` | `scripts\41-security\get-root-containers.bat --namespace demo` |
| List containers that run in privileged mode (full access to the node) | `./scripts/41-security/get-privileged-pods.sh --namespace demo` | `scripts\41-security\get-privileged-pods.bat --namespace demo` |
| List containers that lack CPU or memory requests or a memory limit | `./scripts/41-security/get-pods-without-limits.sh --namespace demo` | `scripts\41-security\get-pods-without-limits.bat --namespace demo` |
| List pods that mount a folder of the node's own file system (hostPath) | `./scripts/41-security/get-host-path-volumes.sh --namespace demo` | `scripts\41-security\get-host-path-volumes.bat --namespace demo` |
| List everything you (or an impersonated user or service account) may do in a namespace | `./scripts/15-rbac/get-effective-permissions.sh --namespace demo` | `scripts\15-rbac\get-effective-permissions.bat --namespace demo` |
| Install one of the toolkit's ready-made least-privilege Roles into a namespace | `./scripts/15-rbac/apply-rbac-persona.sh --namespace demo --persona read-only-developer` | `scripts\15-rbac\apply-rbac-persona.bat --namespace demo --persona read-only-developer` |
| Produce one security report for the whole cluster (risky workloads, RBAC, exposure, isolation) | `./scripts/41-security/generate-security-report.sh` | `scripts\41-security\generate-security-report.bat` |

## 11. Explanation of every command

### `check-namespace-security`

Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets).

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? This script inspects the security settings and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl get networkpolicies -o go-template=<fields>`
  - `kubectl get resourcequotas -o go-template=<fields>`
- **Another example:** `./scripts/41-security/check-namespace-security.sh --namespace demo --output json`

### `check-pod-security-standards`

Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted).

The Pod Security Standards are three levels of house rules for pods: privileged (anything goes), baseline (no obviously dangerous settings) and restricted (current best practice). A namespace can enforce a level with a label, and Kubernetes then refuses pods that break the rules.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl label --dry-run=server --overwrite namespace <ns> pod-security.kubernetes.io/enforce=<level>`
  - `kubectl get pods -o go-template=<fields>`
- **Another example:** `./scripts/41-security/check-pod-security-standards.sh --namespace demo --level baseline`

### `check-network-isolation`

Review how well a namespace is isolated on the network (NetworkPolicies, Istio mTLS and authorization, exposed Services).

A NetworkPolicy is like a staff-only sign on a door: it says who may walk through and who may not. This script inspects the network policies and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get networkpolicies -o go-template=<fields>`
  - `kubectl get peerauthentications.security.istio.io -o go-template=<fields>`
  - `kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>`
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
- **Another example:** `./scripts/41-security/check-network-isolation.sh --namespace demo --output json`

### `check-public-services`

List everything that is reachable from outside the cluster (load balancers, node ports, Ingress and gateway hosts).

A Service is like the phone number of a department: you call one number and whoever is on duty answers. This script inspects the services and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get services -o go-template=<fields>`
  - `kubectl get ingresses -o go-template=<fields>`
  - `kubectl get gateways.networking.istio.io -o go-template=<fields>`
- **Another example:** `./scripts/41-security/check-public-services.sh --namespace istio-ingress`

### `get-root-containers`

List containers that are allowed to run as the root user.

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? This script reads the current security settings and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/41-security/get-root-containers.sh --namespace demo --output json`

### `get-privileged-pods`

List containers that run in privileged mode (full access to the node).

A privileged container is an employee with the master key to the whole building, not only to their own counter. A few infrastructure pods truly need it (network plugins, storage drivers). An ordinary application never does.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/41-security/get-privileged-pods.sh --namespace demo --output json`

### `get-pods-without-limits`

List containers that lack CPU or memory requests or a memory limit.

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? This script reads the current security settings and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/41-security/get-pods-without-limits.sh --namespace demo --output json`

### `get-host-path-volumes`

List pods that mount a folder of the node's own file system (hostPath).

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? This script reads the current security settings and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/41-security/get-host-path-volumes.sh --namespace demo --output json`

### `get-effective-permissions`

List everything you (or an impersonated user or service account) may do in a namespace.

RBAC is like the job descriptions of the store: a cashier may open the till, only the manager may open the safe. This script reads the current permission rules and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl auth can-i --list --as=<as-sa>`
  - `kubectl auth can-i --list [--as=<user>] [--as-group=<_>]`
- **Another example:** `./scripts/15-rbac/get-effective-permissions.sh --namespace demo --user jane@example.com`

### `apply-rbac-persona`

Install one of the toolkit's ready-made least-privilege Roles into a namespace.

Instead of writing a job description from scratch, pick one from the folder of standard ones: 'may look but not touch', 'may restart and scale', 'runs the backups'. Each is written to allow only what that job needs.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <root>/manifests/rbac/<persona>.yaml --field-manager=k8s-platform-toolkit (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/15-rbac/apply-rbac-persona.sh --namespace demo --persona deployment-automation --dry-run`

### `generate-security-report`

Produce one security report for the whole cluster (risky workloads, RBAC, exposure, isolation).

A report is like the end-of-day summary for the manager: the important numbers on one page. This script collects information about the reports and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl get clusterrolebindings -o go-template=<fields>`
  - `kubectl get clusterroles -o go-template=<fields>`
  - `kubectl get services -o go-template=<fields>`
  - `kubectl get peerauthentications.security.istio.io -o go-template=<fields>`
- **Another example:** `./scripts/41-security/generate-security-report.sh --output html --output-file ./output/security-report.html`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-namespace-security` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-pod-security-standards` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-network-isolation` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-public-services` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-root-containers` | A table with one row per item. Columns: NAMESPACE, POD, CONTAINER, RUN-AS-USER, POD-RUN-AS-USER, WHY. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-privileged-pods` | One row per privileged container, including init containers. 'No resources found' is the good answer for application namespaces. |
| `get-pods-without-limits` | A table with one row per item. Columns: NAMESPACE, POD, CONTAINER, CPU-REQUEST, MEMORY-REQUEST, CPU-LIMIT, MEMORY-LIMIT, QOS. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-host-path-volumes` | A table with one row per item. Columns: NAMESPACE, POD, VOLUME, HOST-PATH, TYPE, NODE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-effective-permissions` | The table printed by 'kubectl auth can-i --list': resources, non-resource URLs, resource names and verbs. |
| `apply-rbac-persona` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `generate-security-report` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/41-security/check-namespace-security.sh --namespace demo` - Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets).
- `./scripts/41-security/check-pod-security-standards.sh --namespace demo` - Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted).
- `./scripts/41-security/check-network-isolation.sh --namespace demo` - Review how well a namespace is isolated on the network (NetworkPolicies, Istio mTLS and authorization, exposed Services).
- `./scripts/42-testing/run-security-tests.sh --namespace demo` - Test the security of an installed demonstration - namespace hardening, policies, token checks at the mesh and at the API.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Believing base64 in a Secret is encryption. | It is only an encoding. Limit who may read Secrets, encrypt etcd, or use an external secret store. |
| A password as a command-line option. | Options show up in the process list and the shell history. Use a prompt or a protected file. |
| The cluster-admin role for everyday work. | Use the ready-made roles in `manifests/rbac/`: `apply-rbac-persona`. |
| Disabling a check to make something pass. | Fix the workload. If you really need an exception, write down why and for how long. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A pod is rejected by Pod Security. | `check-pod-security-standards` |
| You do not know who may do what. | `get-effective-permissions` |
| Something is reachable from outside and should not be. | `check-public-services` |
| You need a summary for a review. | `generate-security-report` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Secrets: never printed, never on a command line, never committed. An external secret store (for example Azure Key Vault) is supported.
- Access: least privilege, separate roles for reading, deploying and administrating.
- Network: mTLS in the mesh, network policies per namespace, dashboards not published.
- Supply chain: pinned versions, no `latest`, official sources, checksums for offline bundles.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

The checks only read. Roles created with `apply-rbac-persona` are removed with `kubectl delete -f` on the same file, or by deleting the namespace.

## 18. Official links

- <https://kubernetes.io/docs/concepts/configuration/secret/#information-security-for-secrets>
- <https://kubernetes.io/docs/concepts/security/>
- <https://kubernetes.io/docs/concepts/security/pod-security-standards/>
- <https://kubernetes.io/docs/concepts/security/pod-security-admission/>
- <https://kubernetes.io/docs/concepts/security/security-checklist/>
- <https://kubernetes.io/docs/reference/access-authn-authz/rbac/>
- <https://kubernetes.io/docs/reference/access-authn-authz/authorization/>
- <https://kubernetes.io/docs/concepts/security/rbac-good-practices/>
- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>

---

Next: [Troubleshooting](33-Troubleshooting.md) - Back to the [list of guides](README.md).
