# 23-mtls - Mutual TLS (Istio-managed and Java-managed)

Mutual TLS (mTLS) means BOTH ends of a connection prove who they are with a
certificate, and the connection is encrypted. This toolkit shows it twice:

  Istio-managed mTLS   The sidecars do it. Every workload gets a short-lived
                       certificate with its identity (SPIFFE), issued and
                       renewed by istiod. Applications notice nothing.
  Java-managed mTLS    The applications do it themselves with their own
                       certificate authority, key stores and trust stores
                       (java-mtls-server and java-mtls-client).

Who is responsible for what:
  HTTPS                     encrypts application traffic
  TLS                       sets up the encrypted connection
  mTLS                      authenticates BOTH ends of the connection
  Istio mTLS                authenticates mesh workloads (service accounts)
  Java mTLS                 authenticates the peers of an application's own TLS
  OAuth 2.0                 delegates access
  OpenID Connect            authenticates users
  JWT                       carries signed claims
  Keycloak                  provides identity and access management
  AuthorizationPolicy       controls which network requests are permitted
  Spring Security           enforces authentication and authorization in the app

An HTTP 200 never proves mutual TLS: in PERMISSIVE mode plain-text calls
succeed too. The scripts therefore collect evidence at four levels:
configuration, controlled connection tests (one that must work and one that
must fail), the proxies' own certificates, and telemetry.

Application-managed TLS INSIDE the mesh is encrypted twice. The sidecar then
sees only bytes: no HTTP metrics, no path-based routing and no JWT or path
rules for that port. Use it when the application itself must know the peer.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-mtls-status` | Show the mutual TLS situation of a namespace - the mode in force, exceptions, sidecar coverage and client-side TLS settings. | No | `./get-mtls-status.sh --namespace demo` |
| `get-peer-authentication` | List PeerAuthentication policies with workload selector, mode and port-level exceptions. | No | `./get-peer-authentication.sh --namespace demo` |
| `get-destination-rule-tls` | List the client-side TLS settings of DestinationRules (how callers are told to connect to a host). | No | `./get-destination-rule-tls.sh --namespace demo` |
| `get-workload-identity` | List the pods of a namespace with their service account and the mesh identity (SPIFFE ID) that follows from it. | No | `./get-workload-identity.sh --namespace demo` |
| `get-spiffe-identity` | Read the mesh identity (SPIFFE ID) of one pod from the certificate its sidecar actually holds. | No | `./get-spiffe-identity.sh --namespace demo --pod java-api-server-7c9d8b6f5-abcde` |
| `get-proxy-certificates` | List the certificates of one pod's sidecar with identity, validity and days left. | No | `./get-proxy-certificates.sh --namespace demo --pod java-api-server-7c9d8b6f5-abcde` |
| `get-certificate-expiration` | List the TLS Secrets of a namespace with the expiry date and days left of their certificates. | No | `./get-certificate-expiration.sh --namespace istio-ingress` |
| `create-demo-ca` | Create a private certificate authority (CA) for the demonstration - one key and one self-signed CA certificate. | Yes | `./create-demo-ca.sh --dry-run` |
| `create-kubernetes-tls-secret` | Create or update a Kubernetes TLS Secret from certificate and key files (optionally with the CA certificate as ca.crt). | Yes | `./create-kubernetes-tls-secret.sh --namespace demo --name java-mtls-server-tls --cert-file ./certificates/java-mtls/server-fullchain.crt --key-file ./certificates/java-mtls/server.key --ca-file ./certificates/java-mtls/ca.crt --dry-run` |
| `validate-certificate-chain` | Check that a certificate was issued by a given CA and is inside its validity period. | No | `./validate-certificate-chain.sh --cert-file ./certificates/server.crt --ca-file ./certificates/ca.crt` |
| `verify-certificate-san` | Check that a certificate is valid for the given names (subject alternative names). | No | `./verify-certificate-san.sh --cert-file ./certificates/server.crt --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local` |
| `verify-certificate-expiration` | Check that a certificate does not expire within a given number of days. | No | `./verify-certificate-expiration.sh --cert-file ./certificates/server.crt` |
| `enable-namespace-mtls` | Set the mutual TLS mode of a namespace with a PeerAuthentication (STRICT, PERMISSIVE or DISABLE). | Yes | `./enable-namespace-mtls.sh --namespace demo --mode PERMISSIVE --dry-run` |
| `enable-workload-mtls` | Set the mutual TLS mode of one workload, optionally with a different mode for single ports. | Yes | `./enable-workload-mtls.sh --namespace demo --app java-api-server --mode STRICT --dry-run` |
| `configure-istio-mutual-tls` | Tell callers to always use mesh mutual TLS for a host with a DestinationRule (tls.mode ISTIO_MUTUAL). | Yes | `./configure-istio-mutual-tls.sh --namespace demo --host java-api-server --dry-run` |
| `configure-java-mtls` | Store the Java mTLS demonstration certificates as Kubernetes Secrets for java-mtls-server and java-mtls-client. | Yes | `./configure-java-mtls.sh --namespace demo --dry-run` |
| `test-mtls-success` | Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work). | No | `./test-mtls-success.sh --namespace demo --service java-api-server --path /api/hello` |
| `test-mtls-rejection` | Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload. | No | `./test-mtls-rejection.sh --namespace demo --service java-api-server --path /api/hello` |
| `verify-mtls` | Verify mutual TLS in a namespace with evidence from configuration, controlled tests and (when available) telemetry. | No | `./verify-mtls.sh --namespace demo` |
| `generate-mtls-report` | Write a mutual TLS report for a namespace - policies, identities and client-side TLS settings (for reviews and audits). | No | `./generate-mtls-report.sh --namespace demo --output markdown --output-file ./reports/mtls-demo.md` |
| `enable-mtls-permissive` | Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text). | Yes | `./enable-mtls-permissive.sh --namespace demo --dry-run` |
| `enable-mtls-strict` | Set the mutual TLS mode of a namespace to STRICT (accept ONLY mutual TLS). | Yes | `./enable-mtls-strict.sh --namespace demo --dry-run` |
| `create-server-certificate` | Create a private key and a server certificate (with the DNS names and IP addresses clients will use), signed by the demonstration CA. | Yes | `./create-server-certificate.sh --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --dry-run` |
| `create-client-certificate` | Create a private key and a client certificate (the identity a client presents to a server that asks for one), signed by the demonstration CA. | Yes | `./create-client-certificate.sh --name client --dry-run` |
| `create-java-keystore` | Create a PKCS12 key store: a private key with its certificate chain, for a Java application's OWN identity. | Yes | `./create-java-keystore.sh --cert-file ./certificates/java-mtls/server.crt --key-file ./certificates/java-mtls/server.key --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/server.p12 --password-file ./secrets/store-password.txt --dry-run` |
| `create-java-truststore` | Create a PKCS12 trust store: the CA certificates a Java application TRUSTS. | Yes | `./create-java-truststore.sh --ca-file ./certificates/java-mtls/ca.crt --store-file ./certificates/java-mtls/truststore.p12 --password-file ./secrets/store-password.txt --dry-run` |
| `test-invalid-certificate` | Negative test for Java mTLS: connect to a server with a client certificate from an UNTRUSTED certificate authority and expect to be refused. | No | `./test-invalid-certificate.sh --cacert ./certificates/java-mtls/ca.crt` |
| `test-expired-certificate` | Negative test for Java mTLS: connect to a server with an EXPIRED client certificate from the trusted certificate authority and expect to be refused. | No | `./test-expired-certificate.sh --cacert ./certificates/java-mtls/ca.crt` |

More: [docs/18-mTLS-Explained.md](../../docs/18-mTLS-Explained.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication>
- <https://istio.io/latest/docs/reference/config/security/peer_authentication/>
- <https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/>
- <https://docs.spring.io/spring-boot/reference/features/ssl.html>
