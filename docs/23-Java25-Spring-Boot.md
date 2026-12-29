# Java 25 Spring Boot

> The seven demonstration applications: what each one shows, how to build, run, deploy and check them.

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

The folder `applications/` holds seven small Spring Boot applications written for Java 25. Each shows one idea: a public page, a browser login, a protected API, a service calling an API, an administration page, and a pair that speaks mutual TLS.

## 2. Why it matters

Reading about tokens and certificates only goes so far. These applications are small enough to read in an afternoon and real enough to deploy, break and repair.

## 3. How it works

`java-home` is the public page. `java-web-client` logs users in and calls the API for them. `java-api-server` checks tokens and roles. `java-service-client` signs in as a program. `java-admin` needs the admin role. `java-mtls-server` and `java-mtls-client` use their own certificates.

Each has a Maven Wrapper (no Maven needed), a multi-stage Dockerfile, health endpoints on a separate management port, and profiles for `local`, `kind`, `aks`, `generic`, `test` and `production`. One Helm chart, `helm/java-application`, deploys all of them.

## 4. Grocery store analogy

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job.

## 5. School analogy

The Java applications are like the school's own software for attendance and grades: small programs that each do one job.

## 6. Architecture diagram

**Spring Security in the demonstration applications**

```mermaid
flowchart LR
  REQ["HTTP request"] --> FC["Security filter chain"]
  FC --> PUB{"Public path?"}
  PUB -->|"yes"| CTRL["Controller"]
  PUB -->|"no"| KIND{"Which application?"}
  KIND -->|"web client, admin"| LOGIN["oauth2Login: session or redirect to Keycloak"]
  KIND -->|"API"| RS["oauth2ResourceServer: validate JWT"]
  KIND -->|"mTLS server"| X["x509: client certificate"]
  LOGIN --> AUTHZ["Authorization rules"]
  RS --> AUTHZ
  X --> AUTHZ
  AUTHZ -->|"allowed"| CTRL
  AUTHZ -->|"denied"| DENY["401 or 403"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- To build on your computer: a JDK 25. To build inside Docker: only Docker.
- A Maven repository: Maven Central, or your internal one (INTERNAL_MAVEN_REPO_URL).
- To deploy: `kubectl`, `helm` and a namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Check Java: `check-java-version`.
2. Build and test one application: `build-java-application` with `--name java-api-server`.
3. Build its image: `build-java-docker-image`.
4. Bring the image to the cluster: `load-java-image-kind` or `push-java-docker-image`.
5. Deploy: `deploy-java-api-server`.
6. Check: `get-java-application-status`, `check-java-health`, `check-java-readiness`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `DEMO_NAMESPACE` | `demo` | Namespace of the applications. |
| `REGISTRY_HOST` | `(empty)` | Registry for the images. |
| `INTERNAL_MAVEN_REPO_URL` | `(empty)` | Internal Maven repository, used instead of Maven Central. |
| `KEYCLOAK_REALM` | `demorealm` | Realm the applications trust. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check that this computer has the Java version (a JDK 25) the demonstration applications are built with | `./scripts/29-java-build/check-java-version.sh` | `scripts\29-java-build\check-java-version.bat` |
| Build one application - test and package it, and with --tag also build its container image | `./scripts/29-java-build/build-java-application.sh --name java-api-server` | `scripts\29-java-build\build-java-application.bat --name java-api-server` |
| Run the automated tests (JUnit) of one application | `./scripts/29-java-build/test-java-project.sh --name java-api-server` | `scripts\29-java-build\test-java-project.bat --name java-api-server` |
| Start one application on this computer from its built jar (stop it with Ctrl+C) | `./scripts/29-java-build/run-java-application.sh --name java-home` | `scripts\29-java-build\run-java-application.bat --name java-home` |
| Build the container image of one application (multi-stage Dockerfile, non-root runtime user) | `./scripts/29-java-build/build-java-docker-image.sh --name java-api-server --tag 1.0.0` | `scripts\29-java-build\build-java-docker-image.bat --name java-api-server --tag 1.0.0` |
| Push the container image of one application to its registry | `./scripts/29-java-build/push-java-docker-image.sh --name java-api-server --tag 1.0.0 --profile aks` | `scripts\29-java-build\push-java-docker-image.bat --name java-api-server --tag 1.0.0 --profile aks` |
| Copy the container image of one application into the nodes of a Kind cluster (no registry needed) | `./scripts/29-java-build/load-java-image-kind.sh --name java-api-server --tag 1.0.0` | `scripts\29-java-build\load-java-image-kind.bat --name java-api-server --tag 1.0.0` |
| Deploy java-home (the public landing page) with the toolkit's Helm chart, or upgrade it to another image tag | `./scripts/30-java-deploy/deploy-java-home.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` | `scripts\30-java-deploy\deploy-java-home.bat --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| Deploy java-api-server (the grocery store API) with the toolkit's Helm chart, or upgrade it to another image tag | `./scripts/30-java-deploy/deploy-java-api-server.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` | `scripts\30-java-deploy\deploy-java-api-server.bat --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| Show whether one application is deployed and healthy - release, image, pods, restarts and recent problems | `./scripts/30-java-deploy/get-java-application-status.sh --namespace demo --name java-api-server` | `scripts\30-java-deploy\get-java-application-status.bat --namespace demo --name java-api-server` |
| Show the logs of one application (all its pods), with passwords and tokens masked | `./scripts/30-java-deploy/get-java-application-logs.sh --namespace demo --name java-api-server` | `scripts\30-java-deploy\get-java-application-logs.bat --namespace demo --name java-api-server` |
| Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port) | `./scripts/30-java-deploy/check-java-health.sh --namespace demo --name java-api-server` | `scripts\30-java-deploy\check-java-health.bat --namespace demo --name java-api-server` |

## 11. Explanation of every command

### `check-java-version`

Check that this computer has the Java version (a JDK 25) the demonstration applications are built with.

A recipe written for a new oven does not work in an old one. The applications are written for Java 25; this script checks that your computer has that 'oven'. If it does not, you can still bake in the bakery next door: a Docker build brings its own Java.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/29-java-build/check-java-version.sh --output json`

### `build-java-application`

Build one application - test and package it, and with --tag also build its container image.

Building an application is like preparing a ready meal in a factory: check the ingredients (compile), taste it (test), seal it in a tray (the jar) and put the tray into a shipping box with everything needed to heat it (the container image). The box is what Kubernetes receives.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `toolkit script: build-java-docker-image --name <name> --tag <tag> --build-mode docker [--image=<image>] [--maven-settings=<maven-settings>]`
  - `toolkit script: build-java-docker-image --name <name> --tag <tag> --build-mode host [--image=<image>]`
  - `toolkit script: load-java-image-kind --name <name> --tag <tag> [--image=<image>]`
- **Another example:** `./scripts/29-java-build/build-java-application.sh --name java-api-server --tag 1.0.0 --profile kind --load-kind`

### `test-java-project`

Run the automated tests (JUnit) of one application.

Before a new recipe goes on the menu the cook tastes it. The tests are that tasting: they sign in fake users with different roles and check that every door opens or stays shut as intended. They need no Keycloak, no API and no cluster.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/29-java-build/test-java-project.sh --name java-api-server --test TokenValidationTests`

### `run-java-application`

Start one application on this computer from its built jar (stop it with Ctrl+C).

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script runs a sequence of steps.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `java -jar <jar> --spring.profiles.active=<spring-profile>`
- **Another example:** `./scripts/29-java-build/run-java-application.sh --name java-api-server`

### `build-java-docker-image`

Build the container image of one application (multi-stage Dockerfile, non-root runtime user).

The image is the sealed shipping box with the meal inside. A multi-stage build is a kitchen with two rooms: the first room has all the knives and pots (JDK, Maven) and cooks; only the finished meal is carried into the second, clean room (a small Java runtime). The knives never leave the kitchen, so the box is smaller and safer.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile.prebuilt [--build-arg=RUNTIME_IMAGE=<runtime-image>] [--platform=<target-platform>] [--no-cache] [--pull] <dir>`
  - `docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile [--build-arg=BUILD_IMAGE=<build-image>] [--build-arg=RUNTIME_IMAGE=<runtime-image>] [--build-arg=MAVEN_MIRROR_URL=<internal_maven_repo_url>] [--secret=id=maven_settings,src=<maven-settings>] [--platform=<target-platform>] [--no-cache] [--pull] <dir>`
- **Another example:** `./scripts/29-java-build/build-java-docker-image.sh --name java-api-server --tag 1.0.0 --build-mode host`

### `push-java-docker-image`

Push the container image of one application to its registry.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script uploads the Java applications to a registry.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `toolkit script: push-docker-image --image <repo> --tag <tag>`
- **Another example:** `./scripts/29-java-build/push-java-docker-image.sh --name java-api-server --tag 1.0.0 --image myregistry.azurecr.io/java-api-server`

### `load-java-image-kind`

Copy the container image of one application into the nodes of a Kind cluster (no registry needed).

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script copies the Java applications into the place where the cluster can use them.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `toolkit script: load-image-into-kind --image <repo>:<tag> [--cluster-name=<cluster-name>]`
- **Another example:** `./scripts/29-java-build/load-java-image-kind.sh --name java-api-server --tag 1.0.0 --cluster-name demo-cluster`

### `deploy-java-home`

Deploy java-home (the public landing page) with the toolkit's Helm chart, or upgrade it to another image tag.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script installs or updates the application with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install java-home <root>/helm/java-application --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/30-java-deploy/deploy-java-home.sh --namespace demo --tag 1.0.0 --profile kind`

### `deploy-java-api-server`

Deploy java-api-server (the grocery store API) with the toolkit's Helm chart, or upgrade it to another image tag.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script installs or updates the application with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install java-api-server <root>/helm/java-application --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/30-java-deploy/deploy-java-api-server.sh --namespace demo --tag 1.0.0 --profile kind`

### `get-java-application-status`

Show whether one application is deployed and healthy - release, image, pods, restarts and recent problems.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script reads the current Java applications and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `helm status <name> --namespace=<ns> -o json`
  - `kubectl get deployment <name> -o name`
  - `kubectl get deployment <name> -o go-template=<fields>`
  - `kubectl get pods --selector=app.kubernetes.io/name=<name> -o go-template=<fields>`
  - `kubectl get events --field-selector=type=Warning,involvedObject.kind=Pod -o go-template=<fields>`
  - `kubectl get service <name> -o go-template=<fields>`
- **Another example:** `./scripts/30-java-deploy/get-java-application-status.sh --namespace demo --name java-api-server --output json`

### `get-java-application-logs`

Show the logs of one application (all its pods), with passwords and tokens masked.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script reads the current Java applications and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `toolkit script: get-java-logs --app <name> --namespace <ns> [--since=<since>] [--tail=<tail>] [--previous] [--follow] [--search=<search>]`
- **Another example:** `./scripts/30-java-deploy/get-java-application-logs.sh --namespace demo --name java-web-client --since 15m --search ERROR`

### `check-java-health`

Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port).

A shop assistant can be at work (alive) and still not ready to serve because the till is starting up. Kubernetes asks both questions again and again: a pod that is not alive is restarted, a pod that is not ready simply gets no customers for a while.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl exec <from-pod> -- curl --silent --max-time <max-time> <base>`
- **Another example:** `./scripts/30-java-deploy/check-java-health.sh --namespace demo --name java-web-client --from-pod tk-mesh-test`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-java-version` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `build-java-application` | The requested information on standard output. Progress and hints go to standard error. |
| `test-java-project` | The requested information on standard output. Progress and hints go to standard error. |
| `run-java-application` | The requested information on standard output. Progress and hints go to standard error. |
| `build-java-docker-image` | The requested information on standard output. Progress and hints go to standard error. |
| `push-java-docker-image` | The requested information on standard output. Progress and hints go to standard error. |
| `load-java-image-kind` | The requested information on standard output. Progress and hints go to standard error. |
| `deploy-java-home` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `deploy-java-api-server` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-java-application-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-java-application-logs` | The requested information on standard output. Progress and hints go to standard error. |
| `check-java-health` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/30-java-deploy/check-java-readiness.sh --namespace demo --name java-api-server` - Check that every pod of one application is Ready and that its Service has endpoints.
- `./scripts/30-java-deploy/check-java-health.sh --namespace demo --name java-api-server` - Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port).
- `./scripts/30-java-deploy/test-java-api.sh --namespace demo` - Test java-api-server from inside the cluster - public greeting, refusal without a token and (optionally) calls with a real token.
- `./scripts/34-prometheus/check-java-metrics.sh --namespace demo` - Check that the metrics of the Java (Spring Boot) applications in a namespace arrive in Prometheus.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Hard-coding a password or client secret in `application.yaml`. | Secrets come from Kubernetes Secrets as environment variables. The applications refuse to start without them and say which one is missing. |
| Using the application port for health checks. | Health and metrics are on the management port 8081, which is not published through the gateway. |
| Too little memory for the JVM. | The chart sets the heap as a share of the container limit. Raise the limit, not a fixed heap size. |
| Building with another Java version. | The build checks for Java 25 and stops with a clear message. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The pod starts and stops again. | `diagnose-java-startup` |
| Readiness never becomes true. | `check-java-readiness` |
| Errors in the log. | `get-java-application-errors` |
| Out of memory. | `diagnose-oom` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Containers run as user 10001 with a read-only root file system and no extra capabilities.
- Tokens, passwords and client secrets are never written to the log.
- Certificate validation and host name verification are never switched off.
- Actuator shows only health, info and metrics - and only on the management port.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/30-java-deploy/delete-java-application.sh --namespace demo --name java-mtls-client --dry-run` - Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount).

## 18. Official links

- <https://openjdk.org/projects/jdk/25/>
- <https://docs.spring.io/spring-security/reference/index.html>
- <https://docs.spring.io/spring-boot/index.html>
- <https://maven.apache.org/wrapper/>
- <https://docs.docker.com/build/building/multi-stage/>
- <https://adoptium.net/temurin/releases/?version=25>
- <https://helm.sh/docs/helm/helm_upgrade/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- <https://docs.spring.io/spring-boot/reference/actuator/endpoints.html>
- <https://prometheus.io/docs/prometheus/latest/querying/basics/>

---

Next: [Java Service-to-Service](24-Java-Service-to-Service.md) - Back to the [list of guides](README.md).
