# java-mtls-server - HTTPS that asks the caller for a certificate

**What it is:** an HTTPS server on port 8443 that only talks to callers who
present a client certificate signed by the trusted certificate authority (CA)
**and** whose name is on the server's guest list. The application does the
mutual TLS itself.

**Analogy:** ordinary HTTPS is a shop that shows its business licence to the
customer. Mutual TLS is a bank vault: the bank shows its licence and the
visitor must show an ID card issued by the bank's own office. Then the guard
looks for the name on the guest list.

| | |
|---|---|
| Java / framework | Java 25, Spring Boot 4.2.1 (Spring MVC, Spring Security X.509, SSL bundles, Actuator) |
| Port | **8443 HTTPS** (client certificate required), 8081 plain HTTP for health and metrics - on your own computer 9443 / 9091 |
| Certificates | Kubernetes Secret `java-mtls-server-tls` with `tls.crt`, `tls.key`, `ca.crt` (made by `configure-java-mtls`) |
| Kubernetes Service | `java-mtls-server`, port 8443 named `tls-app` (Istio passes it through untouched) |

## The two checks

| # | Where | Question | If the answer is no |
|---|---|---|---|
| 1 | TLS handshake (`server.ssl.client-auth: need`) | Is the client certificate signed by the CA in the trust store, and still valid? | the connection is closed before any HTTP |
| 2 | Spring Security (`SecurityConfig`) | Is the common name (CN) of the certificate on the guest list `APP_MTLS_ALLOWED_CLIENTS`? | HTTP 403 |

An HTTP 200 from this server proves that both checks passed - with a
certificate. An HTTP 200 from an ordinary HTTPS server proves nothing about
client certificates.

## Endpoint

| Address | Needs | Answer |
|---|---|---|
| `GET https://java-mtls-server:8443/api/secure/hello` | client certificate on the guest list | greeting, the name, issuer, serial number and expiry date read from the certificate |
| `GET http://...:8081/actuator/health/readiness` | nothing (management port) | health probe |

## Certificates: PEM or PKCS12

| Profile | Files | Settings |
|---|---|---|
| default (PEM) | server certificate chain, private key, CA certificate | `APP_MTLS_CERTIFICATE`, `APP_MTLS_PRIVATE_KEY`, `APP_MTLS_CA_CERTIFICATE` |
| `pkcs12` | a PKCS12 **key store** (own certificate + key) and a PKCS12 **trust store** (trusted CA) | `APP_MTLS_KEYSTORE`, `APP_MTLS_KEYSTORE_PASSWORD`, `APP_MTLS_TRUSTSTORE`, `APP_MTLS_TRUSTSTORE_PASSWORD` |

In Kubernetes the Helm chart mounts the Secret at `/etc/tls` and sets the
three PEM variables. For PKCS12 add the profile (`springProfiles: kubernetes,pkcs12`),
mount the stores and pass the passwords from a Secret (`extraEnvFromSecrets`).
Make the files with:

```bash
scripts/23-mtls/create-demo-ca.sh --output-dir ./certificates/java-mtls
scripts/23-mtls/create-server-certificate.sh --name server --output-dir ./certificates/java-mtls --ca-dir ./certificates/java-mtls \
    --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --dns-name localhost
scripts/23-mtls/create-client-certificate.sh --name client --common-name java-mtls-client --output-dir ./certificates/java-mtls --ca-dir ./certificates/java-mtls
scripts/23-mtls/configure-java-mtls.sh --namespace demo                    # stores them as Kubernetes Secrets
# only for the pkcs12 profile:
scripts/23-mtls/create-java-keystore.sh --help
scripts/23-mtls/create-java-truststore.sh --help
```

Private keys are created on your computer and are never part of this project.

## Other settings

| Environment variable | Default | Meaning |
|---|---|---|
| `APP_MTLS_PORT` / `SERVER_PORT` | `8443` | HTTPS port |
| `APP_MTLS_ALLOWED_CLIENTS` | `java-mtls-client` | guest list: allowed common names, separated by commas |
| `SPRING_PROFILES_ACTIVE` | `local` | `local`, `kind`, `aks`, `generic`, `production`, `test`; add `pkcs12` for PKCS12 stores |

With PEM files a renewed certificate is used without a restart
(`reload-on-update`). TLS 1.3 and 1.2 are enabled; older versions are not.

## Inside an Istio mesh

The sidecar must not wrap this port in a second layer of mesh TLS and cannot
check the application's certificates. Give the port an exception:

```bash
scripts/23-mtls/enable-workload-mtls.sh --namespace demo --app java-mtls-server --mode STRICT --port-mode 8443=DISABLE
```

## Build, test, deploy, try

```bash
scripts/29-java-build/test-java-project.sh --name java-mtls-server
scripts/29-java-build/build-java-docker-image.sh --name java-mtls-server --tag 1.0.0
scripts/30-java-deploy/deploy-java-mtls-server.sh --namespace demo --tag 1.0.0 --profile kind
scripts/30-java-deploy/test-java-mtls.sh --namespace demo
scripts/23-mtls/test-invalid-certificate.sh --help
```

## Test status

The unit tests cover check 2 (guest list). Check 1 (TLS handshake) needs a
running server and is exercised by `test-java-mtls`. Neither could be run
where this toolkit was produced (no JDK 25, no Maven Central, no cluster with
a kubelet); see `TEST-RESULTS.md` at the root of the toolkit.
