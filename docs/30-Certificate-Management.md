# Certificate Management

> Create, check, renew and rotate certificates - by hand for learning, with cert-manager for real work.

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

A certificate is a signed statement: "this key belongs to this name, until this date". A **certificate authority (CA)** signs it. Whoever trusts the CA trusts the certificate.

## 2. Why it matters

Certificates expire. An expired certificate at the gateway takes the whole platform offline, usually on a weekend. Knowing what you have, when it ends and how it is renewed prevents that.

## 3. How it works

For learning, the toolkit creates a demonstration CA and certificates with `openssl`. For real use it installs **cert-manager**, which creates certificates from an Issuer, stores them as Secrets and renews them before they expire.

The gateway reads its certificate from a Secret in its own namespace.

## 4. Grocery store analogy

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date.

## 5. School analogy

A certificate is like a staff ID card issued by the district: it proves who you are and it expires.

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

- `openssl`; for cert-manager: `helm` and cluster administrator rights.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Check what exists: `get-certificates` and `check-certificate-expiration`.
2. Learning path: `create-demo-ca`, then `create-gateway-tls-secret`.
3. Real path: `install-cert-manager`, `create-self-signed-issuer` or `create-ca-issuer`, then `create-gateway-certificate`.
4. Check an address from the outside: `validate-tls-endpoint`.
5. Practise renewal before you need it: `renew-certificate`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `CERT_MANAGER_NAMESPACE` | `cert-manager` | Namespace of cert-manager. |
| `ISTIO_GATEWAY_NAMESPACE` | `istio-ingress` | Where the gateway certificate Secret must be. |
| `KEYCLOAK_HOST` | `keycloak.demo.local` | One of the names in the gateway certificate. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Install cert-manager with its official Helm chart (including its CRDs) | `./scripts/38-certificates/install-cert-manager.sh --dry-run` | `scripts\38-certificates\install-cert-manager.bat --dry-run` |
| Show the state of cert-manager - its three components, CRDs, issuers and certificates that are not ready | `./scripts/38-certificates/get-cert-manager-status.sh` | `scripts\38-certificates\get-cert-manager-status.bat` |
| Create a self-signed issuer - certificates that sign themselves, for bootstrapping a CA or quick tests | `./scripts/38-certificates/create-self-signed-issuer.sh --namespace demo --dry-run` | `scripts\38-certificates\create-self-signed-issuer.bat --namespace demo --dry-run` |
| Create a CA issuer - cert-manager signs certificates with a CA whose certificate and key are in a Secret | `./scripts/38-certificates/create-ca-issuer.sh --namespace demo --name demo-ca --generate-ca --dry-run` | `scripts\38-certificates\create-ca-issuer.bat --namespace demo --name demo-ca --generate-ca --dry-run` |
| Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically | `./scripts/38-certificates/create-certificate.sh --namespace demo --name shop --dns-name shop.demo.local --issuer demo-ca --dry-run` | `scripts\38-certificates\create-certificate.bat --namespace demo --name shop --dns-name shop.demo.local --issuer demo-ca --dry-run` |
| Ask cert-manager for the Istio gateway's certificate - a Certificate in the gateway's namespace whose Secret the Gateway resource names as credentialName | `./scripts/38-certificates/create-gateway-certificate.sh --host shop.demo.local --host keycloak.demo.local --issuer platform-ca --dry-run` | `scripts\38-certificates\create-gateway-certificate.bat --host shop.demo.local --host keycloak.demo.local --issuer platform-ca --dry-run` |
| List cert-manager Certificates with readiness, Secret, issuer, expiry and planned renewal | `./scripts/38-certificates/get-certificates.sh --namespace istio-ingress` | `scripts\38-certificates\get-certificates.bat --namespace istio-ingress` |
| Show one Certificate in detail - specification, conditions, events and its recent requests | `./scripts/38-certificates/describe-certificate.sh --namespace istio-ingress --name demo-gateway` | `scripts\38-certificates\describe-certificate.bat --namespace istio-ingress --name demo-gateway` |
| Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates | `./scripts/38-certificates/check-certificate-expiration.sh --namespace istio-ingress` | `scripts\38-certificates\check-certificate-expiration.bat --namespace istio-ingress` |
| Check the certificate in a TLS Secret - readable, chain complete up to its CA, valid for a host name, and not about to expire | `./scripts/38-certificates/check-certificate-chain.sh --namespace istio-ingress --secret demo-tls --host shop.demo.local` | `scripts\38-certificates\check-certificate-chain.bat --namespace istio-ingress --secret demo-tls --host shop.demo.local` |
| Ask cert-manager to issue a Certificate again now, without waiting for its renewal time | `./scripts/38-certificates/renew-certificate.sh --namespace istio-ingress --name demo-gateway --dry-run` | `scripts\38-certificates\renew-certificate.bat --namespace istio-ingress --name demo-gateway --dry-run` |
| Connect to a TLS address, look at the certificate it presents and check name, expiry and trust | `./scripts/38-certificates/validate-tls-endpoint.sh --host shop.demo.local --port 443 --address 127.0.0.1 --ca-file ./certificates/ca.crt` | `scripts\38-certificates\validate-tls-endpoint.bat --host shop.demo.local --port 443 --address 127.0.0.1 --ca-file .\certificates/ca.crt` |

## 11. Explanation of every command

### `install-cert-manager`

Install cert-manager with its official Helm chart (including its CRDs).

cert-manager is the school secretary who issues and renews every pupil's ID card on time, so that nobody has to remember the expiry dates.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm status <release> --namespace=<cert_manager_namespace> --output=json`
  - `kubectl get customresourcedefinition certificates.cert-manager.io -o name`
  - `kubectl get deployments --all-namespaces --selector=app.kubernetes.io/name=cert-manager -o name`
  - `kubectl create namespace <cert_manager_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `helm upgrade --install <pinned cert_manager chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/38-certificates/install-cert-manager.sh`

### `get-cert-manager-status`

Show the state of cert-manager - its three components, CRDs, issuers and certificates that are not ready.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script reads the current certificates and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get customresourcedefinition certificates.cert-manager.io -o name`
  - `kubectl get deployments --all-namespaces --selector=app.kubernetes.io/instance=<release> -o go-template=<fields>`
  - `kubectl get clusterissuers.cert-manager.io -o go-template=<fields>`
  - `kubectl get certificates.cert-manager.io --all-namespaces -o go-template=<fields>`
- **Another example:** `./scripts/38-certificates/get-cert-manager-status.sh --output json`

### `create-self-signed-issuer`

Create a self-signed issuer - certificates that sign themselves, for bootstrapping a CA or quick tests.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script creates new certificates from the options you give it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition issuers.cert-manager.io -o name`
  - `kubectl apply -f <generated manifest: %{kind}>`
- **Another example:** `./scripts/38-certificates/create-self-signed-issuer.sh --namespace demo`

### `create-ca-issuer`

Create a CA issuer - cert-manager signs certificates with a CA whose certificate and key are in a Secret.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script creates new certificates from the options you give it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition issuers.cert-manager.io -o name`
  - `kubectl get namespace <cans> -o name`
  - `kubectl apply -f <generated manifest: Issuer>`
  - `kubectl apply -f <generated manifest: Certificate>`
  - `kubectl get secret <ca-secret> --namespace=<cans> -o name`
  - `kubectl apply -f <generated manifest: %{kind}>`
- **Another example:** `./scripts/38-certificates/create-ca-issuer.sh --namespace demo --name demo-ca --generate-ca`

### `create-certificate`

Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script creates new certificates from the options you give it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition certificates.cert-manager.io -o name`
  - `kubectl get clusterissuers.cert-manager.io <issuer> -o name`
  - `kubectl get issuers.cert-manager.io <issuer> -o name`
  - `kubectl apply -f <generated manifest: Certificate>`
- **Another example:** `./scripts/38-certificates/create-certificate.sh --namespace demo --name shop --dns-name shop.demo.local --dns-name www.shop.demo.local --issuer demo-ca`

### `create-gateway-certificate`

Ask cert-manager for the Istio gateway's certificate - a Certificate in the gateway's namespace whose Secret the Gateway resource names as credentialName.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script creates new certificates from the options you give it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: create-certificate --namespace <ns> --name <name> --secret-name <secret-name> [--dns-name=<_>] --issuer <issuer> --issuer-kind <issuer-kind> --days <days> --renew-days <renew-days> [--dry-run] [--context=<ctx>]`
- **Another example:** `./scripts/38-certificates/create-gateway-certificate.sh --host '*.demo.local' --issuer platform-ca`

### `get-certificates`

List cert-manager Certificates with readiness, Secret, issuer, expiry and planned renewal.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script reads the current certificates and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get certificates.cert-manager.io [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/38-certificates/get-certificates.sh --all-namespaces --output json`

### `describe-certificate`

Show one Certificate in detail - specification, conditions, events and its recent requests.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script prints the full details of one certificate, including recent events, so you can read its whole story.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl describe certificates.cert-manager.io <name>`
  - `kubectl get certificaterequests.cert-manager.io --sort-by=.metadata.creationTimestamp`

### `check-certificate-expiration`

Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script inspects the certificates and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get customresourcedefinition certificates.cert-manager.io -o name`
  - `kubectl get certificates.cert-manager.io -o go-template=<fields>`
- **Another example:** `./scripts/38-certificates/check-certificate-expiration.sh --namespace demo --min-days 60 --output json`

### `check-certificate-chain`

Check the certificate in a TLS Secret - readable, chain complete up to its CA, valid for a host name, and not about to expire.

A chain check is following the signatures upwards: the ID card was stamped by the school office, the office's stamp was issued by the ministry. If one link is missing, the card proves nothing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get secret <secret> -o go-template=<fields>`
- **Another example:** `./scripts/38-certificates/check-certificate-chain.sh --namespace demo --secret java-mtls-server-tls --ca-file ./certificates/java-mtls/ca.crt --output json`

### `renew-certificate`

Ask cert-manager to issue a Certificate again now, without waiting for its renewal time.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script asks for a fresh certificate before the old one runs out.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get certificates.cert-manager.io <name> -o name`
  - `kubectl get certificates.cert-manager.io <name> -o go-template=<fields>`
  - `kubectl patch certificates.cert-manager.io <name> --type=merge --patch-file=<tmp>/rotation.json (adds --dry-run=server with --dry-run)`
  - `kubectl patch certificates.cert-manager.io <name> --subresource=status --type=json --patch-file=<tmp>/renew.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/38-certificates/renew-certificate.sh --namespace istio-ingress --name demo-gateway`

### `validate-tls-endpoint`

Connect to a TLS address, look at the certificate it presents and check name, expiry and trust.

This is the ID check at the door: ask the server for its card, read the name on it, check the date, and check that the office which stamped it is one you trust.

- **Kind of operation:** reads only
- **Another example:** `./scripts/38-certificates/validate-tls-endpoint.sh --host keycloak.demo.local --port 8443 --address 127.0.0.1 --ca-file ./certificates/ca.crt --output json`

## 12. Expected output

| Script | What you should see |
|---|---|
| `install-cert-manager` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-cert-manager-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `create-self-signed-issuer` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-ca-issuer` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-certificate` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-gateway-certificate` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-certificates` | A table with one row per item. Columns: NAMESPACE, NAME, READY, SECRET, ISSUER, NOT-AFTER, RENEWAL, NAMES. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `describe-certificate` | The requested information on standard output. Progress and hints go to standard error. |
| `check-certificate-expiration` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-certificate-chain` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `renew-certificate` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `validate-tls-endpoint` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/38-certificates/get-cert-manager-status.sh` - Show the state of cert-manager - its three components, CRDs, issuers and certificates that are not ready.
- `./scripts/38-certificates/check-certificate-expiration.sh --namespace istio-ingress` - Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.
- `./scripts/38-certificates/check-certificate-chain.sh --namespace istio-ingress --secret demo-tls --host shop.demo.local` - Check the certificate in a TLS Secret - readable, chain complete up to its CA, valid for a host name, and not about to expire.
- `./scripts/38-certificates/validate-tls-endpoint.sh --host shop.demo.local --port 443 --address 127.0.0.1 --ca-file ./certificates/ca.crt` - Connect to a TLS address, look at the certificate it presents and check name, expiry and trust.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Self-signed certificates in production. | Browsers and clients must be told to trust each one. Use a real CA. |
| Telling clients to skip certificate checks. | Trust the CA instead. Skipping the check removes the protection. |
| No alarm before expiry. | Run `check-certificate-expiration` on a schedule, or use the alert rule in the monitoring chart. |
| Replacing a CA in one step. | Everything signed by the old CA stops being trusted at once. Trust both for a while, then remove the old one. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A certificate is not issued. | `get-certificate-requests` |
| Browsers warn about the certificate. | `validate-tls-endpoint` |
| Chain or name errors. | `diagnose-certificate` |
| cert-manager reports errors. | `get-cert-manager-logs` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Private keys are created in protected files or directly in Secrets, and are never printed.
- The project ships no private keys. The folder `certificates/` is ignored by git.
- Replacing a CA is a destructive operation and asks for confirmation.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Delete demonstration certificates on your computer by hand (`./certificates/`). Secrets created from them are removed with `delete-secret`.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/38-certificates/uninstall-cert-manager.sh --dry-run` - Remove cert-manager. Issued certificates keep working until they expire, but nothing renews them any more.

## 18. Official links

- <https://cert-manager.io/docs/>
- <https://cert-manager.io/docs/usage/certificate/>
- <https://cert-manager.io/docs/configuration/ca/>
- <https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/>

---

Next: [Backup and Restore](31-Backup-and-Restore.md) - Back to the [list of guides](README.md).
