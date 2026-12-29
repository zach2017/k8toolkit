# Common Errors

> The error messages you will meet most often, in plain words: what they mean, what may cause them, how to confirm it.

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

Kubernetes has a small set of famous error states - CrashLoopBackOff, ImagePullBackOff, OOMKilled, Pending - and the tools around it add some more. This guide explains each one.

## 2. Why it matters

The message tells you what Kubernetes sees, not why. "CrashLoopBackOff" means "it keeps crashing"; the reason is somewhere else. Knowing where to look for each message saves most of the time.

## 3. How it works

The toolkit keeps an error catalog (`lib/common/error-catalog.tsv`). The error scripts match what they find in events and logs against it and print the explanation, the possible causes and the scripts that confirm them.

## 4. Grocery store analogy

Errors are the incident reports of the store: something went wrong and somebody wrote down what they saw.

## 5. School analogy

Errors are the incident slips sent to the school office: something went wrong and it was written down.

## 6. Architecture diagram

**Troubleshooting flow**

```mermaid
flowchart TB
  S["Something does not work"] --> A{"Does the cluster answer?"}
  A -->|"no"| A1["check-cluster-connectivity"]
  A -->|"yes"| B{"Are the pods ready?"}
  B -->|"no"| B1["diagnose-pod, diagnose-deployment"]
  B -->|"yes"| C{"Does the Service have endpoints?"}
  C -->|"no"| C1["diagnose-service"]
  C -->|"yes"| D{"Does the request reach the gateway?"}
  D -->|"no"| D1["diagnose-ingress-gateway"]
  D -->|"yes"| E{"Which status code?"}
  E -->|"401 or 403"| E1["diagnose-401, diagnose-403"]
  E -->|"404"| E2["diagnose-404"]
  E -->|"502, 503, 504"| E3["diagnose-502, diagnose-503, diagnose-504"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` with read access to the namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. See what is failing now: `get-recent-errors`.
2. Group it: `summarize-errors`.
3. Look at the reasons containers ended: `get-termination-reasons` and `get-restart-history`.
4. Take the script named in the catalog entry below.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts) | `./scripts/09-errors/get-recent-errors.sh --namespace demo` | `scripts\09-errors\get-recent-errors.bat --namespace demo` |
| Count the well-known problems found in events and container states, or list every problem the toolkit can recognise | `./scripts/09-errors/summarize-errors.sh --namespace demo` | `scripts\09-errors\summarize-errors.bat --namespace demo` |
| List Warning events, newest last, optionally only those of the last minutes or hours | `./scripts/09-errors/get-warning-events.sh --namespace demo` | `scripts\09-errors\get-warning-events.bat --namespace demo` |
| List events that report a failure (Failed..., BackOff, Unhealthy, Evicted and similar) | `./scripts/09-errors/get-failed-events.sh --namespace demo` | `scripts\09-errors\get-failed-events.bat --namespace demo` |
| List why containers stopped (reason, exit code, signal and message), for current and previous terminations | `./scripts/09-errors/get-termination-reasons.sh --namespace demo` | `scripts\09-errors\get-termination-reasons.bat --namespace demo` |
| List containers that restarted, with the reason, exit code and time of the last termination | `./scripts/09-errors/get-restart-history.sh --namespace demo` | `scripts\09-errors\get-restart-history.bat --namespace demo` |
| Print the error lines from the logs of an application's pods | `./scripts/09-errors/get-application-errors.sh --namespace demo --name grocery-api` | `scripts\09-errors\get-application-errors.bat --namespace demo --name grocery-api` |
| Produce a report that explains every well-known problem found in a namespace (evidence, causes, checks and fixes) | `./scripts/09-errors/generate-error-report.sh --namespace demo` | `scripts\09-errors\generate-error-report.bat --namespace demo` |

### The error catalog

The same catalog is used by `summarize-errors` and by the diagnose scripts. "Possible causes" are possibilities, not findings: confirm them with the scripts in the last line. "You see" shows the text the scripts search for; `.*` stands for "any text" and `.` for "any one character".

#### Container keeps crashing (CrashLoopBackOff)

The container starts, stops with an error, and Kubernetes starts it again - over and over, waiting longer each time. Think of an employee who walks in, trips over the same cable and has to be sent back to the door.

- **You see:** `CrashLoopBackOff`
- **Possible causes:** the application exits because of a configuration error or missing environment variable; a dependency (database, Keycloak) is not reachable at start-up; the command or entrypoint of the image is wrong; the liveness or startup probe kills a slow starter; the container runs out of memory (see OOMKilled)
- **How to confirm:** get-previous-logs --pod POD; describe-pod --pod POD; get-termination-reasons; get-pod-events --pod POD
- **What to do:** read the last lines of the previous logs: the real error is there; fix the configuration or the dependency; add or relax a startup probe for slow applications
- **Scripts:** `diagnose-crashloop`, `get-previous-logs`, `get-termination-reasons`, `get-pod-events`

#### Image cannot be pulled (ImagePullBackOff / ErrImagePull)

The node cannot download the container image. Think of a delivery van that cannot find the warehouse, is not allowed in, or asks for a box that does not exist.

- **You see:** `ImagePullBackOff` or `ErrImagePull` or `ErrImageNeverPull` or `InvalidImageName` or `pull access denied` or `manifest unknown` or `repository does not exist`
- **Possible causes:** the image name or tag is misspelled; the tag does not exist in the registry; the registry needs a login and no imagePullSecret is set; the node cannot reach the registry (firewall, proxy, air gap); on Kind the image was built locally but never loaded into the cluster
- **How to confirm:** get-image-pull-errors; describe-pod --pod POD; check-registry-access --registry-host HOST; get-deployment-images
- **What to do:** correct the image reference; create a registry secret and reference it; on Kind run load-image-into-kind; in air-gapped clusters mirror the image first
- **Scripts:** `diagnose-image-pull`, `create-registry-secret`, `load-image-into-kind`, `check-aks-acr-integration`

#### Container was killed for using too much memory (OOMKilled)

The container used more memory than its limit, so the kernel stopped it at once. Think of a shelf that collapses because more was stacked on it than it can carry.

- **You see:** `OOMKilled` or `Out of memory: Kill` or `exit code 137` or `java.lang.OutOfMemoryError`
- **Possible causes:** the memory limit is lower than what the application needs; a memory leak; the JVM heap is sized larger than the container limit; a sudden burst of work
- **How to confirm:** get-oom-killed-pods; get-pod-memory; check-deployment-resources --name NAME; get-termination-reasons
- **What to do:** raise the memory limit after measuring real use; for Java keep the heap below the limit (MaxRAMPercentage); look for leaks if use grows without end
- **Scripts:** `diagnose-oom`, `get-pod-memory`, `check-deployment-resources`

#### Container cannot be created from its configuration (CreateContainerConfigError)

Kubernetes cannot build the container because something its configuration points at is missing - usually a ConfigMap, a Secret or a key inside one.

- **You see:** `CreateContainerConfigError` or `CreateContainerError` or `configmap .* not found` or `secret .* not found` or `couldn.t find key`
- **Possible causes:** a ConfigMap or Secret named in env or envFrom does not exist in this namespace; a key is misspelled; the object exists in another namespace
- **How to confirm:** describe-pod --pod POD; get-configmaps; get-secrets; check-secret-exists --secret NAME
- **What to do:** create the missing ConfigMap or Secret; correct the name or key; remember that they must be in the same namespace as the pod
- **Scripts:** `get-configmaps`, `get-secret-keys`, `check-secret-exists`

#### Pod cannot be scheduled (FailedScheduling)

No node can take the pod, so it stays Pending. Think of a new employee for whom no free desk matches what the job needs.

- **You see:** `FailedScheduling` or `nodes are available` or `Insufficient cpu` or `Insufficient memory` or `didn.t match Pod.s node affinity` or `had untolerated taint` or `unbound immediate PersistentVolumeClaims`
- **Possible causes:** not enough free CPU or memory on any node; a nodeSelector or affinity rule matches no node; every node has a taint the pod does not tolerate; the pod waits for a PersistentVolumeClaim that is not bound; the pod count limit of the nodes is reached
- **How to confirm:** get-pending-pods; get-pod-events --pod POD; get-cluster-capacity; get-node-taints; get-persistent-volume-claims
- **What to do:** lower the requests or add nodes; fix the selector or add the label to a node; add a toleration or remove the taint; fix the storage class or claim
- **Scripts:** `diagnose-pending-pod`, `get-cluster-capacity`, `get-node-taints`, `get-unbound-volumes`

#### Volume cannot be mounted (FailedMount)

The pod has a node, but a volume it needs could not be mounted. Think of an employee who arrives at the desk and finds the filing cabinet locked.

- **You see:** `FailedMount` or `MountVolume.SetUp failed` or `Unable to attach or mount volumes` or `timed out waiting for the condition.*volume`
- **Possible causes:** the Secret or ConfigMap behind the volume does not exist; the PersistentVolumeClaim is not bound; the disk is still attached to another node; the CSI driver is not installed or not healthy
- **How to confirm:** describe-pod --pod POD; get-pod-volume-mounts --pod POD; get-persistent-volume-claims; check-volume-mounts
- **What to do:** create the missing object; wait for or fix the claim; make sure only one pod uses a ReadWriteOnce disk; check the CSI driver
- **Scripts:** `diagnose-storage`, `check-volume-mounts`, `get-persistent-volume-claims`

#### Disk cannot be attached to the node (FailedAttachVolume)

The storage system could not connect the disk to the node where the pod runs.

- **You see:** `FailedAttachVolume` or `Multi-Attach error` or `AttachVolume.Attach failed`
- **Possible causes:** a ReadWriteOnce disk is still attached to another node (Multi-Attach); the node and the disk are in different zones; the cloud limit of disks per node is reached; the cloud identity lacks permission
- **How to confirm:** get-pod-events --pod POD; get-persistent-volumes; get-node-details --node NODE; check-aks-disk-csi
- **What to do:** wait for the old pod to stop fully; keep stateful pods in the zone of their disk; use fewer disks per node or a larger node size
- **Scripts:** `diagnose-storage`, `get-persistent-volumes`, `check-aks-disk-csi`

#### Readiness probe is failing

Kubernetes asks the container "are you ready for customers?" and gets no good answer, so it sends no traffic to this pod. The container keeps running.

- **You see:** `Readiness probe failed`
- **Possible causes:** the probe path or port is wrong; the application is still starting; a dependency the readiness check includes is down; the probe timeout is too short
- **How to confirm:** get-pod-probes --pod POD; get-pod-events --pod POD; check-deployment-readiness --name NAME; check-java-readiness
- **What to do:** correct the path (Spring Boot: /actuator/health/readiness) and port; add a startup probe for slow starts; fix the dependency
- **Scripts:** `diagnose-probe-failure`, `check-deployment-readiness`, `check-java-readiness`

#### Liveness probe is failing (container gets restarted)

Kubernetes asks the container "are you still alive?" and gets no good answer, so it restarts the container.

- **You see:** `Liveness probe failed` or `failed liveness probe, will be restarted`
- **Possible causes:** the application is hung or overloaded; the probe is stricter than the application can meet; the probe checks a dependency (it should not); the path or port is wrong
- **How to confirm:** get-pod-probes --pod POD; get-pod-restarts; get-previous-logs --pod POD; check-deployment-liveness --name NAME
- **What to do:** point the probe at a cheap endpoint (Spring Boot: /actuator/health/liveness); raise timeout and failureThreshold; use a startup probe instead of a long initial delay
- **Scripts:** `diagnose-probe-failure`, `check-deployment-liveness`, `get-restart-history`

#### Startup probe is failing

The container did not finish starting within the time the startup probe allows, so Kubernetes restarts it.

- **You see:** `Startup probe failed`
- **Possible causes:** the application needs more time than failureThreshold x periodSeconds; the probe path or port is wrong; the application fails during start (see its logs)
- **How to confirm:** get-pod-probes --pod POD; get-previous-logs --pod POD; get-pod-events --pod POD
- **What to do:** allow more time (raise failureThreshold); fix the path or port; fix the start-up error shown in the logs
- **Scripts:** `diagnose-probe-failure`, `diagnose-java-startup`, `get-previous-logs`

#### Connection refused

The address answered, but nothing is listening on that port. Think of calling a phone number that exists while nobody is at the desk.

- **You see:** `Connection refused` or `connect: connection refused` or `ECONNREFUSED`
- **Possible causes:** the target container is not running or not listening yet; the Service points at the wrong targetPort; the application listens on 127.0.0.1 only; a sidecar is not ready yet
- **How to confirm:** get-service-endpoints --service NAME; get-service-ports; get-pod-ports; check-service-connectivity
- **What to do:** fix the port mapping; make the application listen on 0.0.0.0; wait for or fix the target pods
- **Scripts:** `diagnose-service`, `check-service-connectivity`, `get-service-endpoints`

#### Connection timed out

No answer came back at all. Think of a letter sent to an address from which nobody ever replies - usually something on the way drops it.

- **You see:** `Connection timed out` or `i/o timeout` or `context deadline exceeded` or `connect timed out` or `Read timed out` or `SocketTimeoutException`
- **Possible causes:** a NetworkPolicy or firewall blocks the traffic; the target IP no longer exists; the target is overloaded; an egress proxy is required but not configured
- **How to confirm:** check-network-policy; get-network-policies; check-pod-connectivity; check-tcp-port
- **What to do:** allow the traffic in the NetworkPolicy; fix firewall or proxy settings; scale or fix the overloaded target
- **Scripts:** `diagnose-network`, `check-network-isolation`, `check-pod-connectivity`

#### DNS name cannot be resolved

The name could not be turned into an address. Think of looking up a department in the store directory and not finding it.

- **You see:** `no such host` or `Name or service not known` or `could not resolve host` or `Temporary failure in name resolution` or `UnknownHostException` or `NXDOMAIN` or `server misbehaving`
- **Possible causes:** the Service name or namespace is misspelled; the Service does not exist; CoreDNS is down; the cluster DNS domain is not cluster.local; an external name needs a proxy or is blocked
- **How to confirm:** check-dns-resolution --host NAME; get-service-dns --service NAME; check-core-dns; get-cluster-dns-status
- **What to do:** use service.namespace.svc.DOMAIN; create the Service; restore CoreDNS; set CLUSTER_DNS_DOMAIN in the profile
- **Scripts:** `diagnose-dns`, `check-dns-resolution`, `check-core-dns`

#### TLS handshake failed

The two sides could not agree on a secure connection. Think of two people who cannot agree on a secret code, or one of whom shows a badge the other does not accept.

- **You see:** `TLS handshake` or `SSLHandshakeException` or `handshake failure` or `ssl routines` or `tlsv1 alert` or `remote error: tls` or `wrong version number` or `CERTIFICATE_VERIFY_FAILED`
- **Possible causes:** one side speaks plain HTTP and the other HTTPS; the certificate is not trusted, expired or for another name; a client certificate is required and missing; with Istio STRICT mTLS a client without a sidecar is refused
- **How to confirm:** validate-tls-endpoint --host HOST; check-certificate-chain; get-mtls-status; verify-mtls
- **What to do:** use the right scheme and port; install the correct CA; provide the client certificate; add the client to the mesh or use PERMISSIVE during migration
- **Scripts:** `diagnose-certificate`, `diagnose-mtls`, `validate-tls-endpoint`

#### Certificate is not trusted (unknown certificate authority)

The certificate was signed by an authority the caller does not know. Think of a staff badge printed by an office the guard has never heard of.

- **You see:** `unknown certificate authority` or `certificate signed by unknown authority` or `unable to find valid certification path` or `PKIX path building failed` or `self.signed certificate` or `unable to get local issuer certificate` or `x509: certificate signed`
- **Possible causes:** a self-signed or internal CA is used and the client does not have its certificate; the server does not send the intermediate certificate; the wrong CA bundle is mounted
- **How to confirm:** check-certificate-chain --file CERT --ca CA; validate-tls-endpoint --host HOST --cacert CA; get-certificates
- **What to do:** add the CA certificate to the client trust store; send the full chain from the server; never disable verification outside a throw-away test
- **Scripts:** `diagnose-certificate`, `create-java-truststore`, `validate-certificate-chain`

#### Certificate has expired or is not valid yet

Every certificate has a start and an end date, like a staff badge. Outside those dates it is refused.

- **You see:** `certificate has expired` or `certificate is not yet valid` or `CertificateExpiredException` or `NotAfter` or `expired certificate`
- **Possible causes:** the certificate was not renewed in time; the clock of a machine is wrong; cert-manager could not renew it
- **How to confirm:** check-certificate-expiration; get-certificate-expiration; get-certificates; describe-certificate --name NAME
- **What to do:** renew or rotate the certificate; fix the system clock; fix the cert-manager issuer
- **Scripts:** `diagnose-certificate`, `renew-certificate`, `rotate-certificate`

#### HTTP 400 Bad Request

The server understood the connection but not the request. Think of a form handed in with fields filled in wrongly.

- **You see:** `HTTP/[0-9.]+ 400` or `status 400` or `400 Bad Request`
- **Possible causes:** malformed JSON or missing fields; a header that is too large (cookies, tokens); an invalid redirect_uri or parameter in an OAuth request; HTTP sent to an HTTPS port
- **How to confirm:** check-http-endpoint --url URL; get-pod-logs --pod POD; get-keycloak-events
- **What to do:** correct the request body or parameters; check the OAuth client settings; use the right scheme
- **Scripts:** `diagnose-oidc`, `test-java-api`, `get-keycloak-events`

#### HTTP 401 Unauthorized (not signed in)

The server does not know who you are. Think of walking up to a staff door without showing a badge - or with a badge that has expired.

- **You see:** `HTTP/[0-9.]+ 401` or `status 401` or `401 Unauthorized` or `Jwt is missing` or `Jwt verification fails` or `invalid_token` or `Bearer error`
- **Possible causes:** no token was sent; the token has expired; the token was issued by another issuer than the server expects; the signature cannot be checked (JWKS not reachable); the audience does not match
- **How to confirm:** diagnose-401; check-oidc-issuer; check-jwks; test-api-authentication
- **What to do:** send a valid Bearer token; refresh the token; align issuer and audience on both sides
- **Scripts:** `diagnose-401`, `diagnose-jwt`, `check-oidc-issuer`, `check-oidc-audience`

#### HTTP 403 Forbidden (signed in, but not allowed)

The server knows who you are and says no. Think of showing a valid cashier badge at the door of the manager office.

- **You see:** `HTTP/[0-9.]+ 403` or `status 403` or `403 Forbidden` or `RBAC: access denied` or `Access Denied` or `insufficient_scope`
- **Possible causes:** the user or service lacks the required role; an Istio AuthorizationPolicy denies the request; the role claim is not mapped the way the application expects; CSRF protection rejected a browser request
- **How to confirm:** diagnose-403; test-role-access; check-authorization-policies; get-authorization-policies
- **What to do:** grant the role in Keycloak; adjust the AuthorizationPolicy; fix the role claim mapping
- **Scripts:** `diagnose-403`, `test-authorization-policy`, `assign-keycloak-user-role`

#### Istio authorization denial (RBAC: access denied)

The Istio sidecar of the target refused the request because no ALLOW rule matched or a DENY rule matched.

- **You see:** `RBAC: access denied` or `rbac_access_denied` or `rbac_access_denied_matched_policy`
- **Possible causes:** a default-deny policy is in place and no rule allows this caller; the caller service account or namespace is not in the policy; the JWT lacks the required claim; the path or method is not allowed
- **How to confirm:** get-authorization-policies; check-authorization-policies; get-istio-proxy-logs --pod POD; test-authorization-policy
- **What to do:** add an ALLOW rule for the caller; check the principal spelling (cluster.local/ns/NS/sa/NAME); apply restrictive policies in stages
- **Scripts:** `diagnose-403`, `test-authorization-policy`, `allow-service-account`

#### HTTP 404 Not Found

The server was reached but has nothing at that path. Think of asking for an aisle that does not exist in this store.

- **You see:** `HTTP/[0-9.]+ 404` or `status 404` or `404 Not Found` or `route_not_found` or ` 404 NR `
- **Possible causes:** the path is wrong or the context path differs; the gateway has no route for this host or path; the probe points at a path the application does not serve; the Host header does not match the VirtualService
- **How to confirm:** diagnose-404; check-gateway-routes; get-virtual-services; check-http-endpoint --url URL
- **What to do:** fix the path; add or correct the route; send the right Host header
- **Scripts:** `diagnose-404`, `check-route-conflicts`, `test-gateway-route`

#### HTTP 429 Too Many Requests

The server asks the caller to slow down.

- **You see:** `HTTP/[0-9.]+ 429` or `status 429` or `429 Too Many Requests` or `rate limit`
- **Possible causes:** a rate limit at the gateway or application; a registry or API quota (image pulls); a retry storm
- **How to confirm:** get-ingress-logs; get-istio-proxy-logs --pod POD; generate-http-traffic
- **What to do:** lower the request rate; add backoff to retries; raise the limit if it is too low
- **Scripts:** `configure-retries`, `configure-circuit-breaker`, `generate-http-traffic`

#### HTTP 500 Internal Server Error

The application itself failed while handling the request. The answer is in the application logs.

- **You see:** `HTTP/[0-9.]+ 500` or `status 500` or `500 Internal Server Error`
- **Possible causes:** an unhandled exception; a failing dependency such as the database; bad data
- **How to confirm:** get-application-errors; get-java-logs; get-pod-logs --pod POD --search Exception
- **What to do:** read the stack trace next to the request time; fix the code, data or dependency
- **Scripts:** `get-application-errors`, `diagnose-java-startup`, `get-java-logs`

#### HTTP 502 Bad Gateway

The gateway reached the backend, but the backend answered with something broken or closed the connection.

- **You see:** `HTTP/[0-9.]+ 502` or `status 502` or `502 Bad Gateway` or `upstream_reset` or `upstream connect error or disconnect`
- **Possible causes:** the backend crashed or restarted during the request; the gateway speaks HTTP to an HTTPS port or the reverse; the port name or protocol of the Service is wrong for Istio
- **How to confirm:** diagnose-502; get-service-ports; check-gateway-backends; get-istio-proxy-logs --pod POD
- **What to do:** fix the protocol (port name http, https, grpc); make the backend stable; check DestinationRule TLS settings
- **Scripts:** `diagnose-502`, `check-gateway-backends`, `get-destination-rule-tls`

#### HTTP 503 Service Unavailable

The gateway or sidecar found no healthy backend to send the request to. Think of calling a department whose phone nobody can answer right now.

- **You see:** `HTTP/[0-9.]+ 503` or `status 503` or `503 Service Unavailable` or `no healthy upstream` or `upstream connect error` or ` 503 U[HF] ` or `cluster_not_found`
- **Possible causes:** no pod is Ready behind the Service; the Service selector matches no pod; an mTLS mismatch between client and server; a DestinationRule points at a subset that does not exist; the workload was scaled to zero
- **How to confirm:** diagnose-503; get-service-endpoints --service NAME; get-mtls-status; get-destination-rules
- **What to do:** get the pods Ready; fix the selector; align PeerAuthentication and DestinationRule; fix subsets
- **Scripts:** `diagnose-503`, `get-service-endpoints`, `diagnose-mtls`, `verify-scale-to-zero`

#### HTTP 504 Gateway Timeout

The backend did not answer within the time the gateway allows.

- **You see:** `HTTP/[0-9.]+ 504` or `status 504` or `504 Gateway Timeout` or `upstream request timeout` or ` 504 UT `
- **Possible causes:** the backend is slow or overloaded; the route timeout is shorter than the work takes; a downstream dependency hangs
- **How to confirm:** diagnose-504; get-pod-cpu; get-java-logs; get-virtual-services
- **What to do:** make the backend faster or scale it; raise the route timeout deliberately; add timeouts to calls the backend makes
- **Scripts:** `diagnose-504`, `configure-request-timeout`, `get-pod-resource-usage`

#### Envoy could not connect to the upstream service

The Istio sidecar tried to open a connection to the destination and failed. The text after "reset reason" says why.

- **You see:** `upstream connect error or disconnect/reset before headers` or `delayed connect error` or `upstream_reset_before_response_started` or `connection termination` or `TLS error: .*CERTIFICATE`
- **Possible causes:** the destination pod is not ready or was just removed; mTLS settings of the two sides do not match; the destination port is wrong; a NetworkPolicy blocks the sidecar
- **How to confirm:** get-istio-proxy-logs --pod POD; get-istio-endpoints --pod POD; get-mtls-status; analyze-istio
- **What to do:** check that endpoints exist and are healthy; align mTLS modes; fix ports and policies
- **Scripts:** `diagnose-istio`, `diagnose-sidecar`, `diagnose-mtls`

#### JWT issuer mismatch

The token says who issued it (the iss claim). The receiver expects a different issuer text, so it refuses the token. The two must match character for character.

- **You see:** `issuer.*(not` or `does not` or `mismatch` or `invalid)` or `iss claim` or `Jwt issuer is not configured` or `The iss claim is not valid` or `invalid issuer`
- **Possible causes:** the application uses the internal Keycloak URL while tokens carry the public URL; http versus https or a trailing slash differs; the realm name differs; Keycloak hostname settings changed
- **How to confirm:** check-oidc-issuer; check-keycloak-issuer; check-keycloak-hostname; diagnose-jwt
- **What to do:** set the issuer in the application and in RequestAuthentication to exactly the iss value; fix the Keycloak hostname configuration
- **Scripts:** `diagnose-jwt`, `check-oidc-issuer`, `check-keycloak-hostname`

#### JWT audience mismatch

The token says who it is meant for (the aud claim). The receiver is not on that list, so it refuses the token.

- **You see:** `audience.*(not` or `invalid` or `mismatch)` or `aud claim` or `Audiences in Jwt are not allowed` or `The required audience is missing`
- **Possible causes:** the Keycloak client has no audience mapper for the API; the API expects another audience name; the wrong client requested the token
- **How to confirm:** check-oidc-audience; describe-keycloak-client --client NAME; diagnose-jwt
- **What to do:** add an audience protocol mapper (configure-keycloak-audience); align the expected audience in the API and in RequestAuthentication
- **Scripts:** `configure-keycloak-audience`, `check-oidc-audience`, `diagnose-jwt`

#### Invalid client credentials

Keycloak did not accept the client ID and secret the application sent.

- **You see:** `invalid_client` or `Invalid client credentials` or `unauthorized_client` or `Invalid client or Invalid client credentials` or `Client secret not provided`
- **Possible causes:** the client secret in the Kubernetes Secret is outdated (it was rotated); the client ID is misspelled; the client is public but a secret is sent, or the reverse; the client is disabled
- **How to confirm:** describe-keycloak-client --client NAME; get-keycloak-events; check-secret-exists --secret NAME
- **What to do:** copy the current secret into the Kubernetes Secret (rotate-keycloak-client-secret does both); restart the application
- **Scripts:** `rotate-keycloak-client-secret`, `describe-keycloak-client`, `diagnose-oidc`

#### Invalid redirect URI

After login Keycloak sends the browser back to the application, but only to addresses on the client allow-list. The address the application asked for is not on it.

- **You see:** `Invalid redirect_uri` or `invalid_redirect_uri` or `Invalid parameter: redirect_uri` or `redirect_uri_mismatch`
- **Possible causes:** the host name or scheme differs (http instead of https behind a proxy); the path differs from /login/oauth2/code/keycloak; the application does not see the forwarded headers; a wildcard was removed for safety and the exact URI was not added
- **How to confirm:** check-oidc-redirect; describe-keycloak-client --client NAME; get-keycloak-events
- **What to do:** add the exact redirect URI to the client (configure-keycloak-redirect-uri); enable forwarded-header handling in the application
- **Scripts:** `configure-keycloak-redirect-uri`, `check-oidc-redirect`, `diagnose-sso`

#### OAuth token or session has expired

Tokens are short-lived on purpose, like a day pass. After the time printed on it the pass is refused.

- **You see:** `token.*expired` or `Jwt is expired` or `ExpiredJwtException` or `invalid_grant` or `Session not active` or `Token is not active` or `JWT expired`
- **Possible causes:** the access token lifetime passed and it was not refreshed; the refresh token or SSO session expired; clocks of the machines differ; the user logged out elsewhere
- **How to confirm:** test-session-expiration; get-keycloak-sessions; diagnose-jwt
- **What to do:** refresh the token (the Spring client does this automatically); log in again; keep clocks in sync
- **Scripts:** `diagnose-jwt`, `test-session-expiration`, `get-keycloak-sessions`

#### PostgreSQL authentication failure

The database refused the login.

- **You see:** `password authentication failed` or `FATAL: .*authentication failed` or `no pg_hba.conf entry` or `role .* does not exist` or `database .* does not exist`
- **Possible causes:** the password in the Secret differs from the one stored in the database (the database keeps its first password in its volume); the user or database was never created; the client connects from an address pg_hba.conf does not allow
- **How to confirm:** check-keycloak-database; check-postgresql-connectivity; get-postgresql-logs; list-postgresql-databases
- **What to do:** use the password the database was initialised with, or change it inside the database; create the user and database; do not delete the Secret while keeping the volume
- **Scripts:** `diagnose-postgresql`, `check-keycloak-database`, `create-postgresql-user`

#### KEDA scaler failure

KEDA could not read the number it scales on (queue length, Prometheus query, ...), so it cannot decide how many pods are needed.

- **You see:** `ScaledObjectCheckFailed` or `KEDAScalerFailed` or `error getting scale decision` or `error establishing .* connection` or `scaler error` or `no scaler found` or `ScaledObject doesn.t have correct`
- **Possible causes:** the event source (RabbitMQ, Prometheus, Service Bus) is not reachable from the KEDA namespace; the TriggerAuthentication points at a missing Secret or key; the trigger metadata is wrong; a NetworkPolicy blocks KEDA
- **How to confirm:** check-keda-scaler --name NAME; describe-scaled-object --name NAME; get-keda-logs; get-trigger-authentication
- **What to do:** fix the connection details or credentials; allow traffic from the KEDA namespace; configure a fallback so scaling has a safe default
- **Scripts:** `diagnose-keda`, `check-keda-scaler`, `get-keda-errors`

#### Helm installation or upgrade failure

Helm could not finish installing or upgrading the release. The first error line names the object that failed.

- **You see:** `UPGRADE FAILED` or `INSTALLATION FAILED` or `another operation .* is in progress` or `has no deployed releases` or `cannot re-use a name that is still in use` or `rendered manifests contain a resource that already exists` or `invalid ownership metadata`
- **Possible causes:** a resource already exists and is not owned by this release; a previous operation was interrupted and left the release pending; values fail the chart schema; pods never became ready before the timeout; CRDs the chart needs are missing
- **How to confirm:** check-helm-errors; get-helm-release-status --release NAME; get-helm-release-history --release NAME; template-helm-chart
- **What to do:** read the first error; roll back or uninstall a pending release; adopt or remove the conflicting resource; fix the values
- **Scripts:** `check-helm-errors`, `diagnose-helm`, `rollback-helm-release`

#### Pod was evicted from its node

The node ran short of memory or disk and removed pods to protect itself.

- **You see:** `Evicted` or `The node was low on resource` or `Pod ephemeral local storage usage exceeds`
- **Possible causes:** node memory or disk pressure; the pod wrote too much to its local (ephemeral) storage; pods without requests are evicted first
- **How to confirm:** get-node-pressure; get-failed-pods; describe-pod --pod POD; check-node-storage --node NODE
- **What to do:** set realistic requests and limits; clean up or enlarge node disks; move large data to a volume
- **Scripts:** `diagnose-node`, `get-node-pressure`, `check-node-storage`

#### Kubernetes RBAC denied the request

Your account, or the service account of a pod, is not allowed to do this in Kubernetes. This is Kubernetes RBAC, not Keycloak and not Istio.

- **You see:** `is forbidden: User` or `cannot (get` or `list` or `watch` or `create` or `update` or `patch` or `delete) resource` or `Forbidden.*RBAC`
- **Possible causes:** no Role or ClusterRole grants the verb on the resource; the RoleBinding is in another namespace; the pod uses the default service account
- **How to confirm:** check-user-permission; check-service-account-permission; get-role-bindings; get-effective-permissions
- **What to do:** bind a least-privilege Role to the user or service account; use the right namespace
- **Scripts:** `check-user-permission`, `create-role`, `create-role-binding`

#### Pod Security Admission rejected the pod

The namespace enforces a Pod Security level and this pod asks for more than the level allows (for example running as root or privileged).

- **You see:** `violates PodSecurity` or `forbidden: violates` or `PodSecurity "(baseline` or `restricted)`
- **Possible causes:** the pod template lacks runAsNonRoot, a seccomp profile or dropped capabilities; the container asks for privileged mode or host access
- **How to confirm:** check-pod-security-standards; get-pod-security-context --pod POD; describe-namespace --namespace NS
- **What to do:** fix the securityContext (the toolkit charts show a restricted-compliant template); lower the level only for namespaces that truly need it
- **Scripts:** `check-pod-security-standards`, `check-namespace-security`, `get-root-containers`

#### ResourceQuota or LimitRange blocked the pod

The namespace has a budget and this pod would go over it, or the pod did not say how much it needs.

- **You see:** `exceeded quota` or `must specify (limits` or `requests)` or `is forbidden: maximum` or `LimitRange`
- **Possible causes:** the quota for pods, CPU or memory is used up; a quota exists and the pod declares no requests or limits; a LimitRange maximum is exceeded
- **How to confirm:** get-namespace-quota; get-cluster-limit-ranges; get-deployment-events --name NAME
- **What to do:** free up or raise the quota; declare requests and limits; add a LimitRange with defaults
- **Scripts:** `get-namespace-quota`, `set-namespace-limit-range`, `check-deployment-resources`

#### Istio sidecar is not ready

The Istio sidecar has not received its configuration from istiod yet, so the pod is not Ready.

- **You see:** `Envoy proxy is NOT ready` or `config not received from XDS` or `connection error: desc = "transport: Error while dialing.*istiod`
- **Possible causes:** istiod is down or unreachable; the sidecar version does not match the control plane revision; a NetworkPolicy blocks port 15012; the pod started before istiod was ready
- **How to confirm:** get-istio-status; get-istio-proxy-status; get-istio-proxy-logs --pod POD; analyze-istio
- **What to do:** restore istiod; restart the workload so it picks up the current sidecar; allow traffic to istiod
- **Scripts:** `diagnose-sidecar`, `diagnose-istio`, `verify-sidecars`

## 11. Explanation of every command

### `get-recent-errors`

Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts).

Errors are the incident reports of the store: something went wrong and somebody wrote down what they saw. This script reads the current errors and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
- **Another example:** `./scripts/09-errors/get-recent-errors.sh --namespace demo --since 2h --output json`

### `summarize-errors`

Count the well-known problems found in events and container states, or list every problem the toolkit can recognise.

Many different-looking error messages come from a small number of well-known problems. This script reads the warning events and container states and counts how often each known problem shows up - like a store manager tallying complaints by type instead of reading every note one by one.

- **Kind of operation:** reads only
- **Another example:** `./scripts/09-errors/summarize-errors.sh --all-namespaces --output json`

### `get-warning-events`

List Warning events, newest last, optionally only those of the last minutes or hours.

Events are the announcements over the store loudspeaker: short notices about what just happened. This script reads the current events and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<columns>`
- **Another example:** `./scripts/09-errors/get-warning-events.sh --all-namespaces --since 30m`

### `get-failed-events`

List events that report a failure (Failed..., BackOff, Unhealthy, Evicted and similar).

Events are the announcements over the store loudspeaker: short notices about what just happened. This script reads the current events and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get events --sort-by=.lastTimestamp -o go-template=<columns>`
- **Another example:** `./scripts/09-errors/get-failed-events.sh --all-namespaces --since 1h --output csv`

### `get-termination-reasons`

List why containers stopped (reason, exit code, signal and message), for current and previous terminations.

When a container stops, Kubernetes writes down why, like a note left on a closed counter: 'out of stock', 'sent home', 'finished for the day'. This script reads those notes. 'Completed' with exit code 0 is a normal end; anything else is worth a look.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] [--field-selector=metadata.name=<pod>] -o go-template=<columns>`
- **Another example:** `./scripts/09-errors/get-termination-reasons.sh --namespace demo --output json`

### `get-restart-history`

List containers that restarted, with the reason, exit code and time of the last termination.

A pod is like one employee at a workstation: the place where the work actually happens. This script reads the current pods and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] [--field-selector=metadata.name=<pod>] -o go-template=<columns>`
- **Another example:** `./scripts/09-errors/get-restart-history.sh --namespace demo --output json`

### `get-application-errors`

Print the error lines from the logs of an application's pods.

Logs are the notebook an employee keeps during the shift: every line says what happened and when. This script reads the current logs and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <name> -o go-template=<fields>`
  - `kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]`
  - `kubectl logs <each pod> [--since --tail --previous --timestamps -c <container>]`
- **Another example:** `./scripts/09-errors/get-application-errors.sh --namespace demo --selector app=grocery-api --since 15m --exclude health`

### `generate-error-report`

Produce a report that explains every well-known problem found in a namespace (evidence, causes, checks and fixes).

Errors are the incident reports of the store: something went wrong and somebody wrote down what they saw. This script collects information about the errors and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods -o go-template=<fields>`
- **Another example:** `./scripts/09-errors/generate-error-report.sh --namespace demo --include-logs --since 30m`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-recent-errors` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `summarize-errors` | A table with one row per recognised problem: how many lines matched, the catalog ID and one example line. An empty table means no known problem pattern was found - it does not prove the namespace is healthy. |
| `get-warning-events` | A table with one row per item. Columns: LAST-SEEN, NAMESPACE, TYPE, REASON, OBJECT, COUNT, MESSAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-failed-events` | A table with one row per item. Columns: LAST-SEEN, NAMESPACE, TYPE, REASON, OBJECT, COUNT, MESSAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-termination-reasons` | A table with one row per item. Columns: NAMESPACE, POD, CONTAINER, WHICH, REASON, EXIT-CODE, SIGNAL, FINISHED, MESSAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-restart-history` | One row per container that has restarted at least once. 'No resources found' means nothing restarted. |
| `get-application-errors` | The requested information on standard output. Progress and hints go to standard error. |
| `generate-error-report` | For every recognised problem: 1) observed evidence, 2) plain-language explanation, 3) likely causes, 4) verification commands, 5) recommended actions, 6) related scripts, 7) documentation links. Confirmed observations and possible causes are labelled separately. No change is made. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/09-errors/get-recent-errors.sh --namespace demo` - Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts).
- `./scripts/07-pods/get-unhealthy-pods.sh --namespace demo` - List pods that are not healthy (not Running or Succeeded, or Running but not Ready).

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Reading only the last line of an error. | The first error is usually the cause; later ones are consequences. |
| Ignoring warnings because the pod is Running. | Failed probes and throttling show up as warnings long before an outage. |
| Raising the memory limit at every OOMKilled. | Find out whether it is a leak or a limit that is simply too small: `diagnose-oom`. |
| Searching the internet for the message before reading the events. | The events of your own object are more specific: `get-pod-events`. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| CrashLoopBackOff. | `diagnose-crashloop` |
| ImagePullBackOff. | `diagnose-image-pull` |
| OOMKilled. | `diagnose-oom` |
| Pending. | `diagnose-pending-pod` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Error reports mask values that look like secrets, but log lines can still hold private data. Treat reports as internal.
- The error scripts only read.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Nothing is created by the error scripts.

## 18. Official links

- <https://kubernetes.io/docs/concepts/containers/images/#imagepullbackoff>
- <https://kubernetes.io/docs/tasks/debug/debug-application/>
- <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_events/>
- <https://kubernetes.io/docs/concepts/workloads/pods/>
- <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/>

---

Next: [Air-Gapped Installation](35-Air-Gapped-Installation.md) - Back to the [list of guides](README.md).
