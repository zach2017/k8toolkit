# Java mTLS

> Two Java applications prove their identity to each other with their own certificates - without the mesh doing it for them.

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

Mesh mTLS happens between sidecars. Sometimes the applications themselves must do it: across clusters, towards a partner, or where no mesh exists. Then each application holds a key and a certificate and checks the other side's.

## 2. Why it matters

You learn what the mesh normally hides: trust stores, key stores, host name checks, and what exactly fails when a certificate is wrong.

## 3. How it works

`java-mtls-server` listens on HTTPS port 8443 and **requires** a client certificate. It accepts only clients signed by the demonstration CA whose name is on its allow-list. `java-mtls-client` shows its certificate and checks the server's certificate and host name.

The client also tries three things that must fail: no client certificate, a server signed by an unknown CA, and a wrong host name. The test passes only if the good call works **and** the three bad calls fail.

## 4. Grocery store analogy

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date.

## 5. School analogy

A certificate is like a staff ID card issued by the district: it proves who you are and it expires.

## 6. Architecture diagram

**Mutual TLS between two Java applications**

```mermaid
flowchart TB
  CA["Demonstration CA"] -. "signs" .-> S1["Secret java-mtls-client-tls"]
  CA -. "signs" .-> S2["Secret java-mtls-server-tls"]
  S1 -.-> CL
  S2 -.-> SV
  subgraph CL["java-mtls-client"]
    CK["client key and certificate"]
    CT["trusted CA"]
  end
  subgraph SV["java-mtls-server (port 8443)"]
    SK["server key and certificate"]
    ST["trusted CA and allowed client names"]
  end
  CL ==>|"HTTPS with client certificate"| SV
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `openssl` to create the demonstration certificates.
- Docker, `kubectl`, `helm`.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Everything at once: `run-mtls-demo` (with `--dry-run` first).
2. Or by hand: `create-demo-ca`, `create-server-certificate`, `create-client-certificate`.
3. Store them as Secrets: `configure-java-mtls`.
4. Deploy `deploy-java-mtls-server` and `deploy-java-mtls-client`.
5. Test: `test-java-mtls`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `DEMO_NAMESPACE` | `demo` | Namespace of the two applications. |
| `CLUSTER_DNS_DOMAIN` | `cluster.local` | Used for the host names in the server certificate. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves | `./scripts/46-demos/run-mtls-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-mtls-demo.bat --namespace demo --profile kind --dry-run` |
| Create a private certificate authority (CA) for the demonstration - one key and one self-signed CA certificate | `./scripts/23-mtls/create-demo-ca.sh --dry-run` | `scripts\23-mtls\create-demo-ca.bat --dry-run` |
| Create a private key and a server certificate (with the DNS names and IP addresses clients will use), signed by the demonstration CA | `./scripts/23-mtls/create-server-certificate.sh --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --dry-run` | `scripts\23-mtls\create-server-certificate.bat --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --dry-run` |
| Create a private key and a client certificate (the identity a client presents to a server that asks for one), signed by the demonstration CA | `./scripts/23-mtls/create-client-certificate.sh --name client --dry-run` | `scripts\23-mtls\create-client-certificate.bat --name client --dry-run` |
| Store the Java mTLS demonstration certificates as Kubernetes Secrets for java-mtls-server and java-mtls-client | `./scripts/23-mtls/configure-java-mtls.sh --namespace demo --dry-run` | `scripts\23-mtls\configure-java-mtls.bat --namespace demo --dry-run` |
| Deploy java-mtls-server (the HTTPS server that requires a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag | `./scripts/30-java-deploy/deploy-java-mtls-server.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` | `scripts\30-java-deploy\deploy-java-mtls-server.bat --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| Deploy java-mtls-client (the HTTPS client that presents a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag | `./scripts/30-java-deploy/deploy-java-mtls-client.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` | `scripts\30-java-deploy\deploy-java-mtls-client.bat --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused | `./scripts/30-java-deploy/test-java-mtls.sh --namespace demo` | `scripts\30-java-deploy\test-java-mtls.bat --namespace demo` |
| Check that a certificate was issued by a given CA and is inside its validity period | `./scripts/23-mtls/validate-certificate-chain.sh --cert-file ./certificates/server.crt --ca-file ./certificates/ca.crt` | `scripts\23-mtls\validate-certificate-chain.bat --cert-file .\certificates/server.crt --ca-file .\certificates/ca.crt` |
| Check that a certificate is valid for the given names (subject alternative names) | `./scripts/23-mtls/verify-certificate-san.sh --cert-file ./certificates/server.crt --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local` | `scripts\23-mtls\verify-certificate-san.bat --cert-file .\certificates/server.crt --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local` |
| Create a PKCS12 key store: a private key with its certificate chain, for a Java application's OWN identity | `./scripts/23-mtls/create-java-keystore.sh --cert-file ./certificates/java-mtls/server.crt --key-file ./certificates/java-mtls/server.key --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/server.p12 --password-file ./secrets/store-password.txt --dry-run` | `scripts\23-mtls\create-java-keystore.bat --cert-file .\certificates/java-mtls/server.crt --key-file .\certificates/java-mtls/server.key --ca-file .\certificates/java-mtls/ca.crt --store-file .\certificates/java-mtls/server.p12 --password-file .\secrets/store-password.txt --dry-run` |
| Create a PKCS12 trust store: the CA certificates a Java application TRUSTS | `./scripts/23-mtls/create-java-truststore.sh --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/truststore.p12 --password-file ./secrets/store-password.txt --dry-run` | `scripts\23-mtls\create-java-truststore.bat --ca-file .\certificates/java-mtls/ca.crt --store-file .\certificates/java-mtls/truststore.p12 --password-file .\secrets/store-password.txt --dry-run` |

## 11. Explanation of every command

### `run-mtls-demo`

Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves.

Mutual TLS means both sides show an ID card before they talk. In the mesh the guards in front of the rooms do that for the applications. The two Java applications show how it works when an application checks the ID cards itself.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition peerauthentications.security.istio.io -o name`
  - `step mesh-permissive: enable-mtls-permissive --namespace <ns>`
  - `step mesh-status: get-mtls-status --namespace <ns>`
  - `step mesh-strict: install-istio-security --namespace <ns> --stage mtls`
  - `step mesh-pod: deploy-mesh-test-pod --namespace <ns>`
  - `step mesh-verify: verify-mtls --namespace <ns>`
  - ... and 12 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-mtls-demo.sh --namespace demo --profile kind`

### `create-demo-ca`

Create a private certificate authority (CA) for the demonstration - one key and one self-signed CA certificate.

A certificate authority is the office that stamps ID cards. Anyone who trusts the office's stamp (ca.crt) trusts every card it stamped. Whoever holds the stamp itself (ca.key) can make cards for anybody - so the stamp stays locked away.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/23-mtls/create-demo-ca.sh`

### `create-server-certificate`

Create a private key and a server certificate (with the DNS names and IP addresses clients will use), signed by the demonstration CA.

A server certificate is the ID card a server shows to every caller. The card lists the addresses (names) it is valid for; a caller who dialled another address rejects it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/23-mtls/create-server-certificate.sh --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --output-dir ./certificates/java-mtls --ca-dir ./certificates/java-mtls`

### `create-client-certificate`

Create a private key and a client certificate (the identity a client presents to a server that asks for one), signed by the demonstration CA.

A client certificate is the ID card the CALLER shows. In mutual TLS the server asks for it and accepts only cards stamped by the office it trusts.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/23-mtls/create-client-certificate.sh --name client --output-dir ./certificates/java-mtls --ca-dir ./certificates/java-mtls`

### `configure-java-mtls`

Store the Java mTLS demonstration certificates as Kubernetes Secrets for java-mtls-server and java-mtls-client.

Java mTLS is two guards who check each other's ID cards themselves instead of leaving it to the hallway security. Each guard needs his own card (certificate and key) and a copy of the office stamp (the CA certificate) to check the other's card.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl create secret generic java-mtls-server-tls --type=kubernetes.io/tls --from-file=tls.crt=<cert-dir>/server-fullchain.crt --from-file=tls.key=<cert-dir>/server.key --from-file=ca.crt=<cert-dir>/ca.crt --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl create secret generic java-mtls-client-tls --type=kubernetes.io/tls --from-file=tls.crt=<cert-dir>/client-fullchain.crt --from-file=tls.key=<cert-dir>/client.key --from-file=ca.crt=<cert-dir>/ca.crt --dry-run=client -o yaml | kubectl apply -f -`
- **Another example:** `./scripts/23-mtls/configure-java-mtls.sh --namespace demo --cert-dir ./certificates/java-mtls`

### `deploy-java-mtls-server`

Deploy java-mtls-server (the HTTPS server that requires a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script installs or updates the application with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install java-mtls-server <root>/helm/java-application --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/30-java-deploy/deploy-java-mtls-server.sh --namespace demo --tag 1.0.0 --profile kind`

### `deploy-java-mtls-client`

Deploy java-mtls-client (the HTTPS client that presents a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script installs or updates the application with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install java-mtls-client <root>/helm/java-application --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/30-java-deploy/deploy-java-mtls-client.sh --namespace demo --tag 1.0.0 --profile kind`

### `test-java-mtls`

Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused.

Four visitors try the bank vault. The first shows a valid ID card and checks the bank's licence: he gets in. The second shows no card. The third does not believe the licence. The fourth asked for another bank. The last three must stay outside - if any of them gets in, the vault is not safe.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl exec <from-pod> -- curl --silent --max-time 60 <base>/call/all`
- **Another example:** `./scripts/30-java-deploy/test-java-mtls.sh --namespace demo --from-pod tk-mesh-test`

### `validate-certificate-chain`

Check that a certificate was issued by a given CA and is inside its validity period.

Checking the chain is checking the stamp on an ID card: was it really made by the office we trust, and is the card still in date?

- **Kind of operation:** reads only

### `verify-certificate-san`

Check that a certificate is valid for the given names (subject alternative names).

The names in a certificate are the addresses printed on an ID card. A client that dials java-mtls-server.demo.svc.cluster.local only accepts a card that lists exactly that address; the common name (CN) alone no longer counts.

- **Kind of operation:** reads only

### `create-java-keystore`

Create a PKCS12 key store: a private key with its certificate chain, for a Java application's OWN identity.

A key store is the wallet in which a Java application keeps its own ID card AND the secret that proves the card is its own. Losing the wallet means someone else can pretend to be the application.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/23-mtls/create-java-keystore.sh --cert-file ./certificates/java-mtls/server.crt --key-file ./certificates/java-mtls/server.key --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/server.p12 --password-file ./secrets/store-password.txt`

### `create-java-truststore`

Create a PKCS12 trust store: the CA certificates a Java application TRUSTS.

A trust store is the list of stamps a Java application accepts on other people's ID cards. It holds no secrets - only public CA certificates - but if someone can add a stamp to the list, the application trusts cards it should not.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/23-mtls/create-java-truststore.sh --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/truststore.p12 --password-file ./secrets/store-password.txt`

## 12. Expected output

| Script | What you should see |
|---|---|
| `run-mtls-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-demo-ca` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-server-certificate` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-client-certificate` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-java-mtls` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `deploy-java-mtls-server` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `deploy-java-mtls-client` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `test-java-mtls` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `validate-certificate-chain` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `verify-certificate-san` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `create-java-keystore` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-java-truststore` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/30-java-deploy/test-java-mtls.sh --namespace demo` - Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused.
- `./scripts/23-mtls/validate-certificate-chain.sh --cert-file ./certificates/server.crt --ca-file ./certificates/ca.crt` - Check that a certificate was issued by a given CA and is inside its validity period.
- `./scripts/23-mtls/verify-certificate-expiration.sh --cert-file ./certificates/server.crt` - Check that a certificate does not expire within a given number of days.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Switching off certificate or host name checks "for now". | Then TLS proves nothing. The applications have no switch for it. |
| A certificate without the right host name (SAN). | The client refuses it. `verify-certificate-san` shows the names in a certificate. |
| Committing private keys. | Keys are created in `certificates/`, which git ignores, and stored as Secrets. |
| Trusting any certificate from the CA. | The server also checks the client's name against an allow-list. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| "PKIX path building failed". | `validate-certificate-chain` |
| "No subject alternative names matching". | `verify-certificate-san` |
| "bad_certificate" or "certificate_required". | `diagnose-certificate` |
| A certificate has expired. | `verify-certificate-expiration` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The demonstration CA is for learning. Use your organisation's CA or cert-manager for anything real.
- Private keys never leave the Secret and the pod; the project ships none.
- Certificates are reloaded when the Secret changes, so rotation needs no downtime.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

The files in `./certificates/java-mtls/` on your computer are yours to delete.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/45-cleanup/cleanup-demo.sh --namespace demo --demo complete --dry-run` - Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.

## 18. Official links

- <https://docs.oracle.com/en/java/javase/25/security/java-secure-socket-extension-jsse-reference-guide.html>
- <https://docs.spring.io/spring-security/reference/servlet/authentication/x509.html>
- <https://kubernetes.io/docs/concepts/overview/>
- <https://istio.io/latest/docs/setup/getting-started/>
- <https://www.keycloak.org/getting-started/getting-started-kube>
- <https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication>
- <https://istio.io/latest/docs/reference/config/security/peer_authentication/>
- <https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/>
- <https://docs.spring.io/spring-boot/reference/features/ssl.html>
- <https://helm.sh/docs/helm/helm_upgrade/>

---

Next: [KEDA Autoscaling](26-KEDA-Autoscaling.md) - Back to the [list of guides](README.md).
