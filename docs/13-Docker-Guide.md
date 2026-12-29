# Docker Guide

> Build, tag, inspect and push the container images of the Java applications - with pinned base images and without `latest`.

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

A container image is a sealed box with a program and everything it needs. Docker builds such boxes and moves them to a **registry**, a warehouse from which the cluster fetches them.

## 2. Why it matters

The cluster can only run what it can fetch. A wrong tag, a missing push or a registry the nodes cannot reach are among the most common reasons why a pod does not start.

## 3. How it works

The Java applications use a Dockerfile with three stages: build with a JDK, split the application into layers, run with a small Java runtime as a user that is not root. Base images are pinned to exact versions.

`build-java-docker-image` wraps this. You can also compile on your computer first (needs a JDK 25) and only package in Docker.

## 4. Grocery store analogy

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working.

## 5. School analogy

A container image is like a sealed lesson box: open it in any classroom and the lesson can start.

## 6. Architecture diagram

**Application deployments**

```mermaid
flowchart LR
  H["Helm chart java-application"] --> D["Deployment"]
  H --> S["Service"]
  H --> SA["ServiceAccount"]
  H --> CMAP["ConfigMap"]
  H --> NP["NetworkPolicy"]
  D --> RS["ReplicaSet"]
  RS --> P1["Pod 1"]
  RS --> P2["Pod 2"]
  SEC["Secret client-oidc"] -. "mounted as environment" .-> P1
  SEC -.-> P2
  S --> P1
  S --> P2
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Docker Desktop or Docker Engine.
- For pushing: a registry and a sign-in to it (`docker login`, or `login-acr` on Azure).

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Check Docker: `check-docker`.
2. Build: `build-java-docker-image` with `--name java-home --tag 1.0.0`.
3. Look at it: `inspect-docker-image`.
4. Bring it to the cluster: `load-java-image-kind` (Kind) or `push-java-docker-image` (registry).

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `REGISTRY_HOST` | `(empty)` | Registry (and path) that images are tagged for. |
| `AZURE_CONTAINER_REGISTRY` | `(empty)` | With the aks profile: the registry name. |
| `IMAGE_PULL_POLICY` | `IfNotPresent` | When nodes download images. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check that Docker is installed and new enough | `./scripts/00-prerequisites/check-docker.sh` | `scripts\00-prerequisites\check-docker.bat` |
| Check that Docker is installed, that its engine is running and how much CPU and memory it has | `./scripts/17-docker/get-docker-status.sh` | `scripts\17-docker\get-docker-status.bat` |
| Build a container image from a Dockerfile for the architecture of this computer | `./scripts/17-docker/build-docker-image.sh --image localhost:5001/java-api-server --tag 1.0.0 --context ./applications/java-api-server` | `scripts\17-docker\build-docker-image.bat --image localhost:5001/java-api-server --tag 1.0.0 --context .\applications/java-api-server` |
| Build the container image of one application (multi-stage Dockerfile, non-root runtime user) | `./scripts/29-java-build/build-java-docker-image.sh --name java-api-server --tag 1.0.0` | `scripts\29-java-build\build-java-docker-image.bat --name java-api-server --tag 1.0.0` |
| Give an existing local image an additional name (for example the name of your registry) | `./scripts/17-docker/tag-docker-image.sh --source java-api-server:1.0.0 --target localhost:5001/java-api-server:1.0.0` | `scripts\17-docker\tag-docker-image.bat --source java-api-server:1.0.0 --target localhost:5001/java-api-server:1.0.0` |
| Show the main facts of a local image (id, digests, architecture, size, user, ports, entrypoint) | `./scripts/17-docker/inspect-docker-image.sh --image localhost:5001/java-api-server:1.0.0` | `scripts\17-docker\inspect-docker-image.bat --image localhost:5001/java-api-server:1.0.0` |
| Show the sha256 digest of an image, from the local copy or directly from the registry | `./scripts/17-docker/get-image-digest.sh --image myregistry.azurecr.io/java-api-server:1.0.0 --remote` | `scripts\17-docker\get-image-digest.bat --image myregistry.azurecr.io/java-api-server:1.0.0 --remote` |
| Upload a local image to its registry | `./scripts/17-docker/push-docker-image.sh --image localhost:5001/java-api-server --tag 1.0.0` | `scripts\17-docker\push-docker-image.bat --image localhost:5001/java-api-server --tag 1.0.0` |
| Push the container image of one application to its registry | `./scripts/29-java-build/push-java-docker-image.sh --name java-api-server --tag 1.0.0 --profile aks` | `scripts\29-java-build\push-java-docker-image.bat --name java-api-server --tag 1.0.0 --profile aks` |
| Copy the container image of one application into the nodes of a Kind cluster (no registry needed) | `./scripts/29-java-build/load-java-image-kind.sh --name java-api-server --tag 1.0.0` | `scripts\29-java-build\load-java-image-kind.bat --name java-api-server --tag 1.0.0` |
| List the container images stored on this computer | `./scripts/17-docker/get-docker-images.sh` | `scripts\17-docker\get-docker-images.bat` |
| Show how much disk space images, containers, volumes and the build cache use | `./scripts/17-docker/get-docker-disk-usage.sh` | `scripts\17-docker\get-docker-disk-usage.bat` |

## 11. Explanation of every command

### `check-docker`

Check that Docker is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: Docker is used to build, tag, push and load container images. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker info --format {{.ServerVersion}}`
- **Another example:** `./scripts/00-prerequisites/check-docker.sh --output json`

### `get-docker-status`

Check that Docker is installed, that its engine is running and how much CPU and memory it has.

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. This script reads the current container images and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker info --format {{.ServerVersion}}`
  - `docker info --format {{.OperatingSystem}} ({{.OSType}}/{{.Architecture}})`
  - `docker info --format {{.NCPU}}`
  - `docker info --format {{.MemTotal}}`
  - `docker context show`
  - `docker info --format {{.Driver}}`
- **Another example:** `./scripts/17-docker/get-docker-status.sh --output json`

### `build-docker-image`

Build a container image from a Dockerfile for the architecture of this computer.

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. This script builds the container images on this computer.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker build --tag=<image>:<tag> [--file=<dockerfile>] [--build-arg=<_>] [--platform=<target-platform>] [--no-cache] [--pull] <context>`
- **Another example:** `./scripts/17-docker/build-docker-image.sh --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --context ./applications/java-api-server --target-platform linux/amd64 --dry-run`

### `build-java-docker-image`

Build the container image of one application (multi-stage Dockerfile, non-root runtime user).

The image is the sealed shipping box with the meal inside. A multi-stage build is a kitchen with two rooms: the first room has all the knives and pots (JDK, Maven) and cooks; only the finished meal is carried into the second, clean room (a small Java runtime). The knives never leave the kitchen, so the box is smaller and safer.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile.prebuilt [--build-arg=RUNTIME_IMAGE=<runtime-image>] [--platform=<target-platform>] [--no-cache] [--pull] <dir>`
  - `docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile [--build-arg=BUILD_IMAGE=<build-image>] [--build-arg=RUNTIME_IMAGE=<runtime-image>] [--build-arg=MAVEN_MIRROR_URL=<internal_maven_repo_url>] [--secret=id=maven_settings,src=<maven-settings>] [--platform=<target-platform>] [--no-cache] [--pull] <dir>`
- **Another example:** `./scripts/29-java-build/build-java-docker-image.sh --name java-api-server --tag 1.0.0 --build-mode host`

### `tag-docker-image`

Give an existing local image an additional name (for example the name of your registry).

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. This script gives an image an additional name.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker tag <source> <target>`
- **Another example:** `./scripts/17-docker/tag-docker-image.sh --source java-api-server:1.0.0 --target myregistry.azurecr.io/java-api-server:1.0.0 --dry-run`

### `inspect-docker-image`

Show the main facts of a local image (id, digests, architecture, size, user, ports, entrypoint).

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. This script looks inside one of the container images and shows its details.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker image inspect <image> --format {{.Id}}`
  - `docker image inspect <image> --format {{range .RepoDigests}}{{println .}}{{end}}`
  - `docker image inspect <image> --format {{.Created}}`
  - `docker image inspect <image> --format {{.Os}}/{{.Architecture}}`
  - `docker image inspect <image> --format {{.Size}}`
  - `docker image inspect <image> --format {{.Config.User}}`
  - ... and 4 more (see `--help`)
- **Another example:** `./scripts/17-docker/inspect-docker-image.sh --image curlimages/curl:8.24.0 --output json`

### `get-image-digest`

Show the sha256 digest of an image, from the local copy or directly from the registry.

A tag is a sticky label that can be moved to another box. A digest is the fingerprint of the box itself. Deploying by digest (image@sha256:...) guarantees that every node runs exactly the same bytes, today and next year.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker buildx imagetools inspect <image> --format {{.Manifest.Digest}}`
  - `docker image inspect <image> --format {{range .RepoDigests}}{{println .}}{{end}}`
- **Another example:** `./scripts/17-docker/get-image-digest.sh --image curlimages/curl:8.24.0`

### `push-docker-image`

Upload a local image to its registry.

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. This script uploads the container images to a registry.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker push <image>:<tag>`
- **Another example:** `./scripts/17-docker/push-docker-image.sh --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --dry-run`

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

### `get-docker-images`

List the container images stored on this computer.

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. This script reads the current container images and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker images --format {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}\t{{.CreatedSince}} [--filter=reference=<filter>]`
- **Another example:** `./scripts/17-docker/get-docker-images.sh --filter 'localhost:5001/*'`

### `get-docker-disk-usage`

Show how much disk space images, containers, volumes and the build cache use.

A container image is like a sealed box with a uniform, tools and instructions for one job: open it anywhere and the employee can start working. This script reads the current container images and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker system df [--verbose]`
- **Another example:** `./scripts/17-docker/get-docker-disk-usage.sh --details`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-docker` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-docker-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `build-docker-image` | The requested information on standard output. Progress and hints go to standard error. |
| `build-java-docker-image` | The requested information on standard output. Progress and hints go to standard error. |
| `tag-docker-image` | The requested information on standard output. Progress and hints go to standard error. |
| `inspect-docker-image` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-image-digest` | The requested information on standard output. Progress and hints go to standard error. |
| `push-docker-image` | The requested information on standard output. Progress and hints go to standard error. |
| `push-java-docker-image` | The requested information on standard output. Progress and hints go to standard error. |
| `load-java-image-kind` | The requested information on standard output. Progress and hints go to standard error. |
| `get-docker-images` | The requested information on standard output. Progress and hints go to standard error. |
| `get-docker-disk-usage` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/17-docker/get-docker-status.sh` - Check that Docker is installed, that its engine is running and how much CPU and memory it has.
- `./scripts/17-docker/inspect-docker-image.sh --image localhost:5001/java-api-server:1.0.0` - Show the main facts of a local image (id, digests, architecture, size, user, ports, entrypoint).
- `./scripts/17-docker/get-image-digest.sh --image myregistry.azurecr.io/java-api-server:1.0.0 --remote` - Show the sha256 digest of an image, from the local copy or directly from the registry.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Using the tag `latest`. | Nobody knows which build that is. The build scripts refuse it; use a version such as 1.0.0. |
| Building for the wrong processor type. | An image built on an Apple Silicon laptop does not run on amd64 nodes. Use `build-multiarch-image`. |
| Running as root in the container. | The toolkit's images use user 10001. Keep it that way. |
| Copying secrets into the image. | Images are shared. Secrets come from Kubernetes Secrets at run time. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The build cannot download dependencies. | `check-internet-connectivity` |
| The push is refused. | `check-registry-access` |
| The pod cannot pull the image. | `diagnose-image-pull` |
| The disk is full. | `get-docker-disk-usage` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Base images are pinned; change them in `config/versions.yaml` after checking for security fixes.
- Registry passwords are handled by `docker login`, never by the toolkit.
- A build secret (for a private Maven repository) is passed as a BuildKit secret, so it does not end up in the image.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Remove images you no longer need with Docker itself (`docker image rm`). The toolkit does not delete images.

## 18. Official links

- <https://docs.spring.io/spring-boot/reference/packaging/container-images/dockerfiles.html>
- <https://docs.docker.com/reference/dockerfile/>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://docs.docker.com/reference/cli/docker/>
- <https://docs.docker.com/build/building/multi-platform/>
- <https://docs.docker.com/build/building/best-practices/>
- <https://docs.spring.io/spring-boot/index.html>
- <https://maven.apache.org/wrapper/>
- <https://docs.docker.com/build/building/multi-stage/>

---

Next: [Kubernetes Networking](14-Kubernetes-Networking.md) - Back to the [list of guides](README.md).
