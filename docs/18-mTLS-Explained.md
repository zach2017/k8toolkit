# mTLS Explained

> Both sides of a connection show a certificate. How the mesh does it for you, and how to prove that it is really on.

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

With normal TLS only the server shows a certificate - like a shop showing its licence. With **mutual TLS** the client shows one too. Both sides know who the other is, and everything between them is encrypted.

## 2. Why it matters

Inside a cluster, without mTLS, any pod can pretend to be any other pod and read traffic that passes by. With mTLS a pod can only speak as itself, and nobody can listen in.

## 3. How it works

In the mesh, istiod gives every sidecar a short-lived certificate with the identity of the pod's service account. The sidecars do the handshake; the applications notice nothing.

A **PeerAuthentication** sets the mode. PERMISSIVE accepts both encrypted and plain traffic - good while you move workloads into the mesh. STRICT accepts only mutual TLS.

## 4. Grocery store analogy

mTLS is like two employees who both show their staff badges before they hand anything over, and then speak in a code nobody else understands.

## 5. School analogy

mTLS is like two teachers who both check each other's badges before swapping exam papers in a sealed envelope.

## 6. Architecture diagram

**mTLS certificate flow**

```mermaid
sequenceDiagram
  participant CA as Certificate authority
  participant C as Client
  participant S as Server
  CA-->>C: client certificate
  CA-->>S: server certificate
  C->>S: hello
  S-->>C: server certificate
  Note over C: checks issuer, host name, dates
  S->>C: please show your certificate
  C-->>S: client certificate
  Note over S: checks issuer, dates, allowed name
  C->>S: request, now encrypted
  S-->>C: answer, now encrypted
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Istio, and workloads with sidecars.
- Two test pods: one inside the mesh, one outside.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Look at the current state: `get-mtls-status`.
2. Start with `enable-mtls-permissive`.
3. Make sure every workload has a sidecar: `verify-sidecars`.
4. Switch to `enable-mtls-strict`.
5. Prove it: `test-mtls-success` from a mesh pod and `test-mtls-rejection` from a pod outside the mesh.
6. Summarise: `verify-mtls` or `generate-mtls-report`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `MTLS_MODE` | `STRICT` | Mode the demonstration aims for: PERMISSIVE or STRICT. |
| `ISTIO_NAMESPACE` | `istio-system` | Namespace of istiod, which issues the certificates. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show the mutual TLS situation of a namespace - the mode in force, exceptions, sidecar coverage and client-side TLS settings | `./scripts/23-mtls/get-mtls-status.sh --namespace demo` | `scripts\23-mtls\get-mtls-status.bat --namespace demo` |
| Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text) | `./scripts/23-mtls/enable-mtls-permissive.sh --namespace demo --dry-run` | `scripts\23-mtls\enable-mtls-permissive.bat --namespace demo --dry-run` |
| Set the mutual TLS mode of a namespace to STRICT (accept ONLY mutual TLS) | `./scripts/23-mtls/enable-mtls-strict.sh --namespace demo --dry-run` | `scripts\23-mtls\enable-mtls-strict.bat --namespace demo --dry-run` |
| Set the mutual TLS mode of a namespace with a PeerAuthentication (STRICT, PERMISSIVE or DISABLE) | `./scripts/23-mtls/enable-namespace-mtls.sh --namespace demo --mode PERMISSIVE --dry-run` | `scripts\23-mtls\enable-namespace-mtls.bat --namespace demo --mode PERMISSIVE --dry-run` |
| Set the mutual TLS mode of one workload, optionally with a different mode for single ports | `./scripts/23-mtls/enable-workload-mtls.sh --namespace demo --app java-api-server --mode STRICT --dry-run` | `scripts\23-mtls\enable-workload-mtls.bat --namespace demo --app java-api-server --mode STRICT --dry-run` |
| List PeerAuthentication policies with workload selector, mode and port-level exceptions | `./scripts/23-mtls/get-peer-authentication.sh --namespace demo` | `scripts\23-mtls\get-peer-authentication.bat --namespace demo` |
| List the pods of a namespace with their service account and the mesh identity (SPIFFE ID) that follows from it | `./scripts/23-mtls/get-workload-identity.sh --namespace demo` | `scripts\23-mtls\get-workload-identity.bat --namespace demo` |
| List the certificates of one pod's sidecar with identity, validity and days left | `./scripts/23-mtls/get-proxy-certificates.sh --namespace demo --pod java-api-server-7c9d8b6f5-abcde` | `scripts\23-mtls\get-proxy-certificates.bat --namespace demo --pod java-api-server-7c9d8b6f5-abcde` |
| Start a small temporary pod with curl plus an Istio sidecar to test from inside the cluster | `./scripts/11-networking/deploy-mesh-test-pod.sh --namespace demo` | `scripts\11-networking\deploy-mesh-test-pod.bat --namespace demo` |
| Start a small temporary pod with curl WITHOUT an Istio sidecar to test from inside the cluster | `./scripts/11-networking/deploy-nonmesh-test-pod.sh --namespace demo` | `scripts\11-networking\deploy-nonmesh-test-pod.bat --namespace demo` |
| Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work) | `./scripts/23-mtls/test-mtls-success.sh --namespace demo --service java-api-server --path /api/hello` | `scripts\23-mtls\test-mtls-success.bat --namespace demo --service java-api-server --path /api/hello` |
| Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload | `./scripts/23-mtls/test-mtls-rejection.sh --namespace demo --service java-api-server --path /api/hello` | `scripts\23-mtls\test-mtls-rejection.bat --namespace demo --service java-api-server --path /api/hello` |

## 11. Explanation of every command

### `get-mtls-status`

Show the mutual TLS situation of a namespace - the mode in force, exceptions, sidecar coverage and client-side TLS settings.

This is the report card for 'do both sides show their badge here?'. It shows the rule that is in force, the exceptions, and who has no badge at all.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get peerauthentications.security.istio.io -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl get destinationrules.networking.istio.io -o go-template=<fields>`
- **Another example:** `./scripts/23-mtls/get-mtls-status.sh --namespace demo --output json`

### `enable-mtls-permissive`

Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text).

PERMISSIVE is the migration setting: the door accepts visitors with and without a badge, so that nothing breaks while workloads are still getting their sidecars.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl apply -f <generated manifest: PeerAuthentication>`
- **Another example:** `./scripts/23-mtls/enable-mtls-permissive.sh --namespace demo`

### `enable-mtls-strict`

Set the mutual TLS mode of a namespace to STRICT (accept ONLY mutual TLS).

STRICT makes the badge compulsory: a caller without a mesh certificate is turned away before a single byte of HTTP is exchanged.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl apply -f <generated manifest: PeerAuthentication>`
- **Another example:** `./scripts/23-mtls/enable-mtls-strict.sh --namespace demo`

### `enable-namespace-mtls`

Set the mutual TLS mode of a namespace with a PeerAuthentication (STRICT, PERMISSIVE or DISABLE).

PERMISSIVE is a door that accepts visitors with and without a badge - useful while everyone is still getting their badge. STRICT is the same door once the badge is compulsory.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl apply -f <generated manifest: PeerAuthentication>`
- **Another example:** `./scripts/23-mtls/enable-namespace-mtls.sh --namespace demo --mode STRICT`

### `enable-workload-mtls`

Set the mutual TLS mode of one workload, optionally with a different mode for single ports.

mTLS is like two employees who both show their staff badges before they hand anything over, and then speak in a code nobody else understands. This script switches a feature on for the mTLS settings.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: PeerAuthentication>`
- **Another example:** `./scripts/23-mtls/enable-workload-mtls.sh --namespace demo --app java-mtls-server --mode STRICT --port-mode 8443=DISABLE`

### `get-peer-authentication`

List PeerAuthentication policies with workload selector, mode and port-level exceptions.

mTLS is like two employees who both show their staff badges before they hand anything over, and then speak in a code nobody else understands. This script reads the current mTLS settings and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get peerauthentications.security.istio.io [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/23-mtls/get-peer-authentication.sh --all-namespaces`

### `get-workload-identity`

List the pods of a namespace with their service account and the mesh identity (SPIFFE ID) that follows from it.

A workload's identity in the mesh is its service account, written as a web-style name: spiffe://cluster.local/ns/demo/sa/java-api-server. It is the name on the badge; authorization rules use exactly this name.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods -o go-template=<fields>`
- **Another example:** `./scripts/23-mtls/get-workload-identity.sh --namespace demo --output json`

### `get-proxy-certificates`

List the certificates of one pod's sidecar with identity, validity and days left.

A mesh certificate is a day pass, not a passport: by default it is valid for 24 hours and the sidecar fetches a new one long before it runs out. That is certificate rotation, and it needs no restart.

- **Kind of operation:** reads only
- **Another example:** `./scripts/23-mtls/get-proxy-certificates.sh --namespace demo --pod java-api-server-7c9d8b6f5-abcde --output json`

### `deploy-mesh-test-pod`

Start a small temporary pod with curl plus an Istio sidecar to test from inside the cluster.

To find out whether a phone line inside the store works, you pick up a phone inside the store. This pod is that phone: a tiny helper with curl plus an Istio sidecar that lives in the namespace you choose, so tests see the network exactly as your applications do.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: Pod>`
  - `kubectl wait --for=condition=Ready pod/<name> --timeout=<timeout>s`
- **Another example:** `./scripts/11-networking/deploy-mesh-test-pod.sh --namespace demo --dry-run`

### `deploy-nonmesh-test-pod`

Start a small temporary pod with curl WITHOUT an Istio sidecar to test from inside the cluster.

To find out whether a phone line inside the store works, you pick up a phone inside the store. This pod is that phone: a tiny helper with curl WITHOUT an Istio sidecar that lives in the namespace you choose, so tests see the network exactly as your applications do.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: Pod>`
  - `kubectl wait --for=condition=Ready pod/<name> --timeout=<timeout>s`
- **Another example:** `./scripts/11-networking/deploy-nonmesh-test-pod.sh --namespace demo --dry-run`

### `test-mtls-success`

Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work).

mTLS is like two employees who both show their staff badges before they hand anything over, and then speak in a code nobody else understands. This script runs a controlled experiment against the mTLS settings and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`

### `test-mtls-rejection`

Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload.

To prove that a lock works you must try the door WITHOUT a key. This test sends a visitor with no badge; the test passes when the visitor is turned away.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-mtls-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `enable-mtls-permissive` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `enable-mtls-strict` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `enable-namespace-mtls` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `enable-workload-mtls` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-peer-authentication` | A table with one row per item. Columns: NAMESPACE, NAME, WORKLOAD, MODE, PORT-EXCEPTIONS, CREATED. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-workload-identity` | The requested information on standard output. Progress and hints go to standard error. |
| `get-proxy-certificates` | The requested information on standard output. Progress and hints go to standard error. |
| `deploy-mesh-test-pod` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `deploy-nonmesh-test-pod` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `test-mtls-success` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-mtls-rejection` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/23-mtls/verify-mtls.sh --namespace demo` - Verify mutual TLS in a namespace with evidence from configuration, controlled tests and (when available) telemetry.
- `./scripts/23-mtls/test-mtls-success.sh --namespace demo --service java-api-server --path /api/hello` - Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work).
- `./scripts/23-mtls/test-mtls-rejection.sh --namespace demo --service java-api-server --path /api/hello` - Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Taking an HTTP 200 as proof of mTLS. | It is not. In PERMISSIVE mode plain text also gets a 200. You need the pair: accepted from inside, refused from outside. |
| Switching to STRICT while some pods have no sidecar. | Those pods are cut off. Check `verify-sidecars` first. |
| Forgetting probes and metrics from outside the mesh. | Prometheus or a load balancer may need an exception for one port. |
| A DestinationRule that turns TLS off. | It overrides the automatic mTLS. `get-destination-rule-tls` shows it. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| Calls fail after switching to STRICT. | `diagnose-mtls` |
| A pod has no sidecar. | `diagnose-sidecar` |
| "connection reset by peer" between services. | `diagnose-mtls` |
| Certificates look expired. | `get-certificate-expiration` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- mTLS proves **which workload** is calling. It does not prove which **user** is behind the call: that is the job of tokens.
- Mesh certificates are short-lived and rotated automatically. Do not copy them out of pods.
- Move to STRICT in steps and test after each step.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/23-mtls/enable-mtls-permissive.sh --namespace demo --dry-run` - Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text).
- `./scripts/45-cleanup/cleanup-test-pods.sh --namespace demo --dry-run` - Delete the test pods that the toolkit's network, mesh and token tests created.

## 18. Official links

- <https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication>
- <https://istio.io/latest/docs/reference/config/security/peer_authentication/>
- <https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/>
- <https://docs.spring.io/spring-boot/reference/features/ssl.html>
- <https://kubernetes.io/docs/concepts/services-networking/>
- <https://kubernetes.io/docs/concepts/services-networking/network-policies/>
- <https://gateway-api.sigs.k8s.io/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/>

---

Next: [Keycloak Installation](19-Keycloak-Installation.md) - Back to the [list of guides](README.md).
