# java-mtls-client - HTTPS with a client certificate

**What it is:** a small service that calls `java-mtls-server` over HTTPS and
presents its own certificate. It also shows, on purpose, three ways of doing
it wrong - and that each one is refused.

**Analogy:** the visitor at a bank vault. He checks the bank's licence (is it
genuine, and is the name on it the bank I wanted?) and shows his own ID card.
Leave out either step and the door must stay closed.

| | |
|---|---|
| Java / framework | Java 25, Spring Boot 4.2.1 (Spring MVC, SSL bundles, JDK HTTP client, Actuator) |
| Port | 8080 (plain HTTP inside the cluster), 8081 (health and metrics) - on your own computer 9092 / 9093 |
| Certificates | Kubernetes Secret `java-mtls-client-tls` with `tls.crt`, `tls.key`, `ca.crt` (made by `configure-java-mtls`) |
| Kubernetes Service | `java-mtls-client` (cluster-internal; not routed from the gateway) |

## The demonstrations

| Address | What is done | A correct setup shows |
|---|---|---|
| `GET /call` | client certificate + trusted CA + right host name | HTTP 200, the server's greeting |
| `GET /call/no-client-certificate` | the client shows **no** certificate | refused by the **server** |
| `GET /call/untrusted-server` | the client trusts only the JDK's public CAs, **not** the demonstration CA | refused by the **client** |
| `GET /call/wrong-host-name` | the server is called by its IP address, which is not in its certificate | refused by the **client** (host name verification) |
| `GET /call/all` | all four | `allAsExpected: true` |

Status of each endpoint: **200** = the outcome is the one a correct setup
must show (for the three controlled failures that means "refused"), **502** =
it is not. A report:

```json
{"demonstration": "WRONG_HOST_NAME", "target": "https://10.96.14.7:8443/api/secure/hello",
 "expectSuccess": false, "connected": false, "asExpected": true, "status": 0, "durationMillis": 31,
 "answer": null, "error": "SSLHandshakeException: No subject alternative names matching IP address 10.96.14.7 found",
 "explanation": "Refused, as it must be. The server certificate was not issued for this address, so the client stops (host name verification)."}
```

**Certificate validation and host name verification are never switched off.**
The controlled failures take something away (the client certificate, the
trust in the CA, the right name) and show that the connection is then refused.
If the server cannot be reached at all, a controlled failure "proves nothing"
and is reported as not as expected.

## How the Java SSL context is built

`MtlsCaller` reads the Spring Boot SSL bundle `mtls` and builds a
`javax.net.ssl.SSLContext`:

* **key managers** = what the client shows (its certificate and private key)
* **trust managers** = whom the client believes (the CA that signed the server certificate)

The context is given to the JDK HTTP client, which checks the server
certificate against the trust managers and the host name against the names in
the certificate.

## Settings

| Environment variable | Default | Meaning |
|---|---|---|
| `APP_MTLS_SERVER_URL` | `https://java-mtls-server:8443` | address of the server; the host name must be in the server certificate |
| `APP_MTLS_CERTIFICATE`, `APP_MTLS_PRIVATE_KEY`, `APP_MTLS_CA_CERTIFICATE` | `./certificates/java-mtls/client-fullchain.crt`, `client.key`, `ca.crt` | PEM files (default) |
| `APP_MTLS_KEYSTORE`, `APP_MTLS_KEYSTORE_PASSWORD`, `APP_MTLS_TRUSTSTORE`, `APP_MTLS_TRUSTSTORE_PASSWORD` | - | PKCS12 stores, with the profile `pkcs12` |
| `APP_MTLS_CONNECT_TIMEOUT`, `APP_MTLS_READ_TIMEOUT` | `3s`, `5s` | timeouts |
| `SPRING_PROFILES_ACTIVE` | `local` | `local`, `kind`, `aks`, `generic`, `production`, `test`; add `pkcs12` for PKCS12 stores |

The client reads its certificate when a call is made. After replacing the
Secret restart the pod (`restart-java-application --name java-mtls-client`).

## Build, test, deploy, try

```bash
scripts/23-mtls/configure-java-mtls.sh --namespace demo
scripts/29-java-build/test-java-project.sh --name java-mtls-client
scripts/29-java-build/build-java-docker-image.sh --name java-mtls-client --tag 1.0.0
scripts/30-java-deploy/deploy-java-mtls-client.sh --namespace demo --tag 1.0.0 --profile kind
scripts/30-java-deploy/test-java-mtls.sh --namespace demo
```

## Security notes

* The private key stays in the Kubernetes Secret and is mounted read-only.
* The endpoints only start fixed demonstrations against the configured
  server; a caller cannot choose another address.
* Do not route this application from the gateway.

## Test status

The unit tests cover how outcomes are judged. Real handshakes need a running
server and are exercised by `test-java-mtls`. Neither could be run where this
toolkit was produced (no JDK 25, no Maven Central, no cluster with a kubelet);
see `TEST-RESULTS.md` at the root of the toolkit.
