# Kubernetes Networking

> How pods find and reach each other: Services, DNS, endpoints, network policies - and how to test a connection from the inside.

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

Every pod gets its own address, but pods come and go. A **Service** is the stable name and address in front of them. The cluster's DNS turns the name into the address. A **NetworkPolicy** says who may talk to whom.

## 2. Why it matters

Most "it does not work" moments are network moments: a wrong selector, a pod that is not ready, a policy that blocks, a name that does not resolve. Knowing the path of a request tells you where to look.

## 3. How it works

A caller asks DNS for `java-api-server`. DNS answers with the Service address. The Service sends the request to one of the **ready** pods behind it, listed in an EndpointSlice. A pod that is not ready is taken off the list.

To test from where the applications are, the toolkit starts a small test pod and runs `curl` or `nslookup` inside it.

## 4. Grocery store analogy

Networking is like the aisles, doors and phone lines of the store: the paths people and messages travel.

## 5. School analogy

Networking is like the hallways and the intercom of a school: the paths people and messages travel.

## 6. Architecture diagram

**Service-to-pod routing**

```mermaid
flowchart LR
  C["Caller pod"] -->|"1. asks DNS for java-api-server"| DNS["CoreDNS"]
  DNS -->|"2. answers with the Service address"| C
  C -->|"3. calls the Service"| S["Service java-api-server"]
  S -->|"4. picks a ready pod"| E["EndpointSlice"]
  E --> P1["Pod A (ready)"]
  E --> P2["Pod B (ready)"]
  E -. "not used" .-> P3["Pod C (not ready)"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` and a namespace with at least one Service.
- Permission to create a pod (for the test pod).

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Look at what exists: `get-services` and `get-service-endpoints`.
2. Start the test pod: `deploy-curl-test-pod`.
3. Test the name: `check-dns-resolution`.
4. Test the connection: `check-service-connectivity`.
5. Add a policy carefully: `create-network-policy` with `--dry-run`, then check with `check-network-policy`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `CLUSTER_DNS_DOMAIN` | `cluster.local` | Internal DNS domain used to build full Service names. |
| `TEST_POD_NAME` | `tk-curl-test` | Name of the toolkit's curl test pod. |
| `TEST_IMAGE_CURL` | `(empty)` | Image for the test pod (empty: the pinned public image). |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| List Services with type, addresses, ports and pod selector | `./scripts/10-services/get-services.sh --namespace demo` | `scripts\10-services\get-services.bat --namespace demo` |
| List the pod addresses behind Services and whether each one is ready | `./scripts/10-services/get-service-endpoints.sh --namespace demo` | `scripts\10-services\get-service-endpoints.bat --namespace demo` |
| Show which pod labels Services select, or list the pods one Service selects | `./scripts/10-services/get-service-selectors.sh --namespace demo` | `scripts\10-services\get-service-selectors.bat --namespace demo` |
| Show the DNS names under which a Service can be reached from inside the cluster | `./scripts/10-services/get-service-dns.sh --namespace demo --service grocery-api` | `scripts\10-services\get-service-dns.bat --namespace demo --service grocery-api` |
| Start a small temporary pod with curl, nc and nslookup to test from inside the cluster | `./scripts/11-networking/deploy-curl-test-pod.sh --namespace demo` | `scripts\11-networking\deploy-curl-test-pod.bat --namespace demo` |
| Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name) | `./scripts/11-networking/check-dns-resolution.sh --namespace demo --service grocery-api` | `scripts\11-networking\check-dns-resolution.bat --namespace demo --service grocery-api` |
| Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP | `./scripts/11-networking/check-service-connectivity.sh --namespace demo --service grocery-api` | `scripts\11-networking\check-service-connectivity.bat --namespace demo --service grocery-api` |
| Test from one pod whether a TCP port of another pod (or of an IP address) accepts connections | `./scripts/11-networking/check-pod-connectivity.sh --namespace demo --to-pod grocery-api-7d9f8b6c5-x2x4q --port 8080` | `scripts\11-networking\check-pod-connectivity.bat --namespace demo --to-pod grocery-api-7d9f8b6c5-x2x4q --port 8080` |
| List NetworkPolicies with the pods they select and how many rules they have | `./scripts/11-networking/get-network-policies.sh --namespace demo` | `scripts\11-networking\get-network-policies.bat --namespace demo` |
| Create or update a NetworkPolicy from a well-known pattern (default deny, allow from a namespace, allow DNS ...) | `./scripts/11-networking/create-network-policy.sh --namespace demo --name default-deny --type default-deny-ingress --dry-run` | `scripts\11-networking\create-network-policy.bat --namespace demo --name default-deny --type default-deny-ingress --dry-run` |
| Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod | `./scripts/11-networking/check-network-policy.sh --namespace demo` | `scripts\11-networking\check-network-policy.bat --namespace demo` |
| Summarise the networking objects of a namespace or of the whole cluster | `./scripts/11-networking/get-network-summary.sh --namespace demo` | `scripts\11-networking\get-network-summary.bat --namespace demo` |

## 11. Explanation of every command

### `get-services`

List Services with type, addresses, ports and pod selector.

A Service is like the phone number of a department: you call one number and whoever is on duty answers. This script reads the current services and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get services [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/10-services/get-services.sh --namespace demo --output json`

### `get-service-endpoints`

List the pod addresses behind Services and whether each one is ready.

A Service is the name of a counter ('bakery'); the endpoints are the staff members actually standing behind it right now. If the list is empty, customers walk up to an unstaffed counter. READY=true means that staff member is able to serve.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get endpointslices [--selector=kubernetes.io/service-name=<service>] -o go-template=<columns>`
- **Another example:** `./scripts/10-services/get-service-endpoints.sh --namespace demo --output json`

### `get-service-selectors`

Show which pod labels Services select, or list the pods one Service selects.

A Service is like the phone number of a department: you call one number and whoever is on duty answers. This script reads the current services and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get service <service> -o go-template=<fields>`
  - `kubectl get pods --selector=<sel> -o go-template=<fields>`
  - `kubectl get services -o go-template=<fields>`
- **Another example:** `./scripts/10-services/get-service-selectors.sh --namespace demo --service grocery-api`

### `get-service-dns`

Show the DNS names under which a Service can be reached from inside the cluster.

Every Service gets an entry in the cluster's phone book (DNS). The short name works like an extension number that only people in the same department (namespace) can dial. The long name is the full phone number that works from every department.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get service <service> -o go-template=<fields>`
- **Another example:** `./scripts/10-services/get-service-dns.sh --namespace demo --service grocery-api --output json`

### `deploy-curl-test-pod`

Start a small temporary pod with curl, nc and nslookup to test from inside the cluster.

To find out whether a phone line inside the store works, you pick up a phone inside the store. This pod is that phone: a tiny helper with curl, nc and nslookup that lives in the namespace you choose, so tests see the network exactly as your applications do.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: Pod>`
  - `kubectl wait --for=condition=Ready pod/<name> --timeout=<timeout>s`
- **Another example:** `./scripts/11-networking/deploy-curl-test-pod.sh --namespace demo --dry-run`

### `check-dns-resolution`

Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name).

DNS is the cluster's phone book. A Service can be looked up under four spellings, from a short nickname to the full official name: service, service.namespace, service.namespace.svc and service.namespace.svc.cluster.local. This script tries each spelling from inside the cluster and shows which ones the phone book knows.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>`
  - `kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>.<service-namespace>`
  - `kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>.<service-namespace>.svc`
  - `kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>.<service-namespace>.svc.<domain>`
  - `kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <host>`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/11-networking/check-dns-resolution.sh --namespace demo --service keycloak --service-namespace keycloak`

### `check-service-connectivity`

Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP.

This script walks the path a real client takes: look the name up in the phone book (DNS), ring the number (TCP), and say hello (HTTP). It tells you at which of the three steps the call fails. The call is made from a small test pod, so it sees the network exactly as your applications do.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get service <service> --namespace=<target-namespace> -o go-template=<fields>`
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <host>`
  - `kubectl exec <from-pod> -- nc -z -w 5 <host> <port>`
  - `kubectl exec <from-pod> -- curl -sS -o /dev/null -m <max-time> [--insecure] -w HTTP %{http_code} in %{time_total}s from %{remote_ip} <scheme>://<host>:<port><path>`
- **Another example:** `./scripts/11-networking/check-service-connectivity.sh --namespace demo --service postgresql --target-namespace database --port 5432 --scheme tcp`

### `check-pod-connectivity`

Test from one pod whether a TCP port of another pod (or of an IP address) accepts connections.

Networking is like the aisles, doors and phone lines of the store: the paths people and messages travel. This script inspects the network paths and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <to-pod> --namespace=<to-namespace> -o go-template=<fields>`
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl exec <from-pod> -- nc -z -w 5 <to-ip> <port>`
- **Another example:** `./scripts/11-networking/check-pod-connectivity.sh --namespace demo --to-ip 10.244.1.15 --port 5432`

### `get-network-policies`

List NetworkPolicies with the pods they select and how many rules they have.

A NetworkPolicy is like a staff-only sign on a door: it says who may walk through and who may not. This script reads the current network policies and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get networkpolicies [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/11-networking/get-network-policies.sh --namespace demo --output json`

### `create-network-policy`

Create or update a NetworkPolicy from a well-known pattern (default deny, allow from a namespace, allow DNS ...).

A NetworkPolicy is a rule about which doors inside the store may be used. 'Default deny' locks every internal door; 'allow' policies then hand out keys to exactly the staff who need them. This script writes the most common rules for you.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: NetworkPolicy>`
- **Another example:** `./scripts/11-networking/create-network-policy.sh --namespace demo --name allow-gateway --type allow-from-namespace --from-namespace istio-ingress --pod-selector app=grocery-api --port 8080`

### `check-network-policy`

Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod.

A NetworkPolicy is like a staff-only sign on a door: it says who may walk through and who may not. This script inspects the network policies and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get networkpolicies -o go-template=<fields>`
  - `kubectl get networkpolicies,pods -o go-template=<fields>`
- **Another example:** `./scripts/11-networking/check-network-policy.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q`

### `get-network-summary`

Summarise the networking objects of a namespace or of the whole cluster.

Networking is like the aisles, doors and phone lines of the store: the paths people and messages travel. This script reads the current network paths and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get services -o go-template=<fields>`
- **Another example:** `./scripts/11-networking/get-network-summary.sh --all-namespaces`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-services` | A table with one row per item. Columns: NAMESPACE, NAME, TYPE, CLUSTER-IP, EXTERNAL-IP, PORTS, AGE, SELECTOR. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-service-endpoints` | One row per pod address behind each Service. 'No resources found' means the Service has no endpoints at all. |
| `get-service-selectors` | The requested information on standard output. Progress and hints go to standard error. |
| `get-service-dns` | The requested information on standard output. Progress and hints go to standard error. |
| `deploy-curl-test-pod` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `check-dns-resolution` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-service-connectivity` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-pod-connectivity` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-network-policies` | A table with one row per item. Columns: NAMESPACE, NAME, POD-SELECTOR, POLICY-TYPES, INGRESS-RULES, EGRESS-RULES, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `create-network-policy` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `check-network-policy` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-network-summary` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/11-networking/check-dns-resolution.sh --namespace demo --service grocery-api` - Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name).
- `./scripts/11-networking/check-service-connectivity.sh --namespace demo --service grocery-api` - Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP.
- `./scripts/11-networking/check-network-policy.sh --namespace demo` - Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| A Service selector that matches no pod. | `get-service-endpoints` shows an empty list. Compare labels with `get-service-selectors`. |
| Testing from your laptop instead of from the cluster. | Your laptop is outside. Use the test pod, or `port-forward-service`. |
| A default-deny policy without a DNS rule. | Pods can then not resolve names. Allow DNS first (`--type allow-dns-egress`). |
| Mixing up `port` and `targetPort`. | `port` is what callers use; `targetPort` is where the container listens. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A name does not resolve. | `diagnose-dns` |
| A Service has no endpoints. | `diagnose-service` |
| A connection times out. | `diagnose-network` |
| Traffic from outside does not arrive. | `diagnose-ingress` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Without network policies every pod can reach every other pod. Start with allow-same-namespace and tighten from there.
- Apply restrictive policies in steps and test after each one, so you do not lock yourself out.
- Test pods are labelled and removed by `cleanup-test-pods`.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/45-cleanup/cleanup-test-pods.sh --namespace demo --dry-run` - Delete the test pods that the toolkit's network, mesh and token tests created.
- `./scripts/11-networking/delete-network-policy.sh --namespace demo --name default-deny --dry-run` - Delete a NetworkPolicy after confirmation.

## 18. Official links

- <https://kubernetes.io/docs/concepts/services-networking/service/>
- <https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/>
- <https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/>
- <https://kubernetes.io/docs/concepts/services-networking/>
- <https://kubernetes.io/docs/concepts/services-networking/network-policies/>
- <https://gateway-api.sigs.k8s.io/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/>

---

Next: [Istio Installation](15-Istio-Installation.md) - Back to the [list of guides](README.md).
