#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# build-java-docker-image.sh - Build the container image of one application (multi-stage Dockerfile, non-root runtime user).
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : ./build-java-docker-image.sh --help
#
# Generated from registry/29-java-build.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='build-java-docker-image'
TK_PURPOSE='Build the container image of one application (multi-stage Dockerfile, non-root runtime user).'
TK_DEPS='docker'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  build-java-docker-image  (version 1.0.0, category 29-java-build)

PURPOSE
  Build the container image of one application (multi-stage Dockerfile,
  non-root runtime user).

SIMPLE EXPLANATION
  The image is the sealed shipping box with the meal inside. A multi-stage
  build is a kitchen with two rooms: the first room has all the knives and
  pots (JDK, Maven) and cooks; only the finished meal is carried into the
  second, clean room (a small Java runtime). The knives never leave the
  kitchen, so the box is smaller and safer.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-java-docker-image.sh --name VALUE --tag VALUE [OPTIONS]
  Windows       build-java-docker-image.bat --name VALUE --tag VALUE [OPTIONS]
  PowerShell    .\build-java-docker-image.ps1 --name VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --image VALUE         Image repository (default: REGISTRY_HOST/NAME from
                        the configuration, or just NAME)
  --build-mode VALUE    docker: compile inside the Docker build. host: use
                        the jar already built on this computer [default:
                        docker]
  --target-platform VALUE
                        Target platform, for example linux/amd64
  --build-image VALUE   JDK image for the build stage (default: the pinned
                        image in the Dockerfile)
  --runtime-image VALUE JRE image for the final stage (default: the pinned
                        image in the Dockerfile)
  --maven-settings VALUE
                        Your own Maven settings file, handed to the build as
                        a secret (docker mode)
  --no-cache            Rebuild every layer
  --pull                Always fetch newer base images
  --dry-run             Preview the change without applying it
  --output VALUE        Output format: text (default: profile value, else
                        text)
  --output-file VALUE   Save the result to this file
  --help, -h, /?        Show this help and exit
  --version             Show the script version and exit
  --examples            Show usage examples and exit
  --explain             Explain what the script does and exit
  --profile VALUE       Configuration profile (kind, aks, generic, ...)
  --verbose             Show additional details
  --debug               Show diagnostic information (commands that run)
  --no-color            Disable terminal colors
  --non-interactive     Never prompt; fail instead of asking

EXAMPLES
  Linux/macOS
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0 --build-mode host
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0 --image myregistry.azurecr.io/java-api-server --target-platform linux/amd64
    ./build-java-docker-image.sh --name java-api-server --tag 1.0.0 --dry-run
  Windows
    build-java-docker-image.bat --name java-api-server --tag 1.0.0
    build-java-docker-image.bat --name java-api-server --tag 1.0.0 --build-mode host
    build-java-docker-image.bat --name java-api-server --tag 1.0.0 --image myregistry.azurecr.io/java-api-server --target-platform linux/amd64
    build-java-docker-image.bat --name java-api-server --tag 1.0.0 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile.prebuilt
  [--build-arg=RUNTIME_IMAGE=<runtime-image>] [--platform=<target-platform>] [--no-cache] [--pull]
  <dir>
  docker build --tag=<repo>:<tag> --file=<dir>/Dockerfile [--build-arg=BUILD_IMAGE=<build-image>]
  [--build-arg=RUNTIME_IMAGE=<runtime-image>]
  [--build-arg=MAVEN_MIRROR_URL=<internal_maven_repo_url>]
  [--secret=id=maven_settings,src=<maven-settings>] [--platform=<target-platform>] [--no-cache]
  [--pull] <dir>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  docker mode needs only Docker. host mode needs
  applications/NAME/target/NAME.jar (build-java-application).
  The image runs as the unprivileged user 10001; the Helm chart adds a
  read-only file system.
  Base images are pinned in the Dockerfile. Air-gapped: point --build-image
  and --runtime-image at your internal registry and set
  INTERNAL_MAVEN_REPO_URL.
  A Maven settings file with a password is passed as a BuildKit secret; it
  is not stored in any image layer. Never pass passwords as build arguments.
  On an ARM computer (Apple Silicon) the image is built for ARM. A cluster
  with x86 nodes needs --target-platform linux/amd64.
  --dry-run prints the Docker command without running it.

REQUIRED DEPENDENCIES
  docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-java-application, load-java-image-kind, push-java-docker-image,
  build-docker-image, build-multiarch-image, inspect-docker-image

EXIT CODES
  0   Success
  1   General error
  2   Invalid arguments
  3   Missing prerequisite
  4   Cluster unavailable
  5   Permission denied
  6   Resource missing
  7   Timeout
  8   Validation failure
  9   Deployment failure
  10  Authentication failure
  11  Network failure
  12  TLS or certificate failure
  13  Helm failure
  14  Configuration failure
  15  Health check failure
  16  Unsupported operation
  17  Resource conflict
  18  User cancellation
  19  Partial success
  20  Warning promoted to failure
  130 Interrupted with Ctrl+C

DOCUMENTATION
  docs/23-Java25-Spring-Boot.md
  https://docs.spring.io/spring-boot/index.html
  https://maven.apache.org/wrapper/
  https://docs.docker.com/build/building/multi-stage/
  https://adoptium.net/temurin/releases/?version=25
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (a folder in applications/)'
tk_arg tag value '' 'name' 1 'Container image tag (never '\''latest'\'' for real deployments)'
tk_arg image value '' 'str' 0 'Image repository (default: REGISTRY_HOST/NAME from the configuration, or just NAME)'
tk_arg build-mode value 'docker' 'enum:docker,host' 0 'docker: compile inside the Docker build. host: use the jar already built on this computer'
tk_arg target-platform value '' 'str' 0 'Target platform, for example linux/amd64'
tk_arg build-image value '' 'str' 0 'JDK image for the build stage (default: the pinned image in the Dockerfile)'
tk_arg runtime-image value '' 'str' 0 'JRE image for the final stage (default: the pinned image in the Dockerfile)'
tk_arg maven-settings value '' 'file' 0 'Your own Maven settings file, handed to the build as a secret (docker mode)'
tk_arg no-cache flag '' '' 0 'Rebuild every layer'
tk_arg pull flag '' '' 0 'Always fetch newer base images'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a _i _k _v
  if [ "${OPT_TAG}" = latest ]; then
    tk_fail 2 'The tag '\''latest'\'' is not a version. Give a fixed tag such as 1.0.0 (or a Git commit id).'
  fi
  OPT_DIR="$(tk_get fn tk_java_app_dir "${OPT_NAME}")" || exit $?
  OPT_REPO="$(tk_get fn tk_java_image "${OPT_NAME}" "${OPT_IMAGE}")" || exit $?
  if [ "${OPT_BUILD_MODE}" = host ]; then
    if [ -z "${OPT_DRY_RUN}" ]; then
      OPT_JAR="$(tk_get fn tk_java_jar "${OPT_NAME}")" || exit $?
    fi
    a=(docker build "--tag=${OPT_REPO}:${OPT_TAG}" "--file=${OPT_DIR}/Dockerfile.prebuilt")
    [ -n "${OPT_RUNTIME_IMAGE}" ] && a+=("--build-arg=RUNTIME_IMAGE=${OPT_RUNTIME_IMAGE}")
    [ -n "${OPT_TARGET_PLATFORM}" ] && a+=("--platform=${OPT_TARGET_PLATFORM}")
    [ -n "${OPT_NO_CACHE}" ] && a+=(--no-cache)
    [ -n "${OPT_PULL}" ] && a+=(--pull)
    a+=("${OPT_DIR}")
    tk_exec "${a[@]}"
  else
    if [ -n "${OPT_MAVEN_SETTINGS}" ]; then
      if ! tk_ok fn tk_path_exists "${OPT_MAVEN_SETTINGS}"; then
        tk_fail 6 "Maven settings file not found: ${OPT_MAVEN_SETTINGS}"
      fi
    fi
    a=(docker build "--tag=${OPT_REPO}:${OPT_TAG}" "--file=${OPT_DIR}/Dockerfile")
    [ -n "${OPT_BUILD_IMAGE}" ] && a+=("--build-arg=BUILD_IMAGE=${OPT_BUILD_IMAGE}")
    [ -n "${OPT_RUNTIME_IMAGE}" ] && a+=("--build-arg=RUNTIME_IMAGE=${OPT_RUNTIME_IMAGE}")
    true && a+=("--build-arg=MAVEN_MIRROR_URL=$(tk_value 'CFG.INTERNAL_MAVEN_REPO_URL')")
    [ -n "${OPT_MAVEN_SETTINGS}" ] && a+=("--secret=id=maven_settings,src=${OPT_MAVEN_SETTINGS}")
    [ -n "${OPT_TARGET_PLATFORM}" ] && a+=("--platform=${OPT_TARGET_PLATFORM}")
    [ -n "${OPT_NO_CACHE}" ] && a+=(--no-cache)
    [ -n "${OPT_PULL}" ] && a+=(--pull)
    a+=("${OPT_DIR}")
    tk_exec "${a[@]}"
  fi
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Built ${OPT_REPO}:${OPT_TAG}. Next: load-java-image-kind (Kind) or push-java-docker-image (registry), then deploy-${OPT_NAME} --tag ${OPT_TAG}."
  fi
}

tk_run main
