#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# build-java-application.sh - Build one application - test and package it, and with --tag also build its container image.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : ./build-java-application.sh --help
#
# Generated from registry/29-java-build.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='build-java-application'
TK_PURPOSE='Build one application - test and package it, and with --tag also build its container image.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  build-java-application  (version 1.0.0, category 29-java-build)

PURPOSE
  Build one application - test and package it, and with --tag also build its
  container image.

SIMPLE EXPLANATION
  Building an application is like preparing a ready meal in a factory: check
  the ingredients (compile), taste it (test), seal it in a tray (the jar)
  and put the tray into a shipping box with everything needed to heat it
  (the container image). The box is what Kubernetes receives.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-java-application.sh --name VALUE [OPTIONS]
  Windows       build-java-application.bat --name VALUE [OPTIONS]
  PowerShell    .\build-java-application.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)

OPTIONAL ARGUMENTS
  --tag VALUE           Image tag, for example 1.0.0. With a tag the
                        container image is built too
  --image VALUE         Image repository (default: REGISTRY_HOST/NAME from
                        the configuration, or just NAME)
  --build-mode VALUE    Where Maven runs: on this computer (needs a JDK 25)
                        or inside Docker (needs only Docker) [default: host]
  --load-kind           After building the image, load it into the Kind
                        cluster
  --skip-tests          Do not run the tests (host build)
  --use-system-maven    Use the installed Maven (mvn) instead of the bundled
                        Maven Wrapper
  --maven-settings VALUE
                        Your own Maven settings file (for a repository that
                        needs a password)
  --offline             Do not download anything (everything must be in the
                        local Maven repository already)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./build-java-application.sh --name java-api-server
    ./build-java-application.sh --name java-api-server --tag 1.0.0 --profile kind --load-kind
    ./build-java-application.sh --name java-api-server --tag 1.0.0 --build-mode docker
    ./build-java-application.sh --name java-web-client --tag 1.0.0 --image myregistry.azurecr.io/java-web-client --profile aks
  Windows
    build-java-application.bat --name java-api-server
    build-java-application.bat --name java-api-server --tag 1.0.0 --profile kind --load-kind
    build-java-application.bat --name java-api-server --tag 1.0.0 --build-mode docker
    build-java-application.bat --name java-web-client --tag 1.0.0 --image myregistry.azurecr.io/java-web-client --profile aks

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: build-java-docker-image --name <name> --tag <tag> --build-mode docker
  [--image=<image>] [--maven-settings=<maven-settings>]
  toolkit script: build-java-docker-image --name <name> --tag <tag> --build-mode host
  [--image=<image>]
  toolkit script: load-java-image-kind --name <name> --tag <tag> [--image=<image>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  host: Maven Wrapper on this computer, then (with --tag) an image from the
  finished jar. docker: everything inside a Docker build; no JDK needed
  here.
  The tag 'latest' is refused: Kubernetes could not tell which build is
  running.
  --dry-run prints the Maven and Docker commands without running them.
  INTERNAL_MAVEN_REPO_URL (configuration) sends all downloads to an internal
  repository.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: java, docker.

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-all-java-applications, build-java-docker-image,
  load-java-image-kind, push-java-docker-image, test-java-project,
  deploy-java-api-server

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
tk_arg tag value '' 'str' 0 'Image tag, for example 1.0.0. With a tag the container image is built too'
tk_arg image value '' 'str' 0 'Image repository (default: REGISTRY_HOST/NAME from the configuration, or just NAME)'
tk_arg build-mode value 'host' 'enum:host,docker' 0 'Where Maven runs: on this computer (needs a JDK 25) or inside Docker (needs only Docker)'
tk_arg load-kind flag '' '' 0 'After building the image, load it into the Kind cluster'
tk_arg skip-tests flag '' '' 0 'Do not run the tests (host build)'
tk_arg use-system-maven flag '' '' 0 'Use the installed Maven (mvn) instead of the bundled Maven Wrapper'
tk_arg maven-settings value '' 'file' 0 'Your own Maven settings file (for a repository that needs a password)'
tk_arg offline flag '' '' 0 'Do not download anything (everything must be in the local Maven repository already)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  if [ "${OPT_TAG}" = latest ]; then
    tk_fail 2 'The tag '\''latest'\'' is not a version. Give a fixed tag such as 1.0.0 (or a Git commit id).'
  fi
  if [ "${OPT_BUILD_MODE}" = docker ]; then
    if [ -z "${OPT_TAG}" ]; then
      tk_fail 2 'A build inside Docker produces a container image, so it needs --tag (for example --tag 1.0.0).'
    fi
    a=(build-java-docker-image --name "${OPT_NAME}" --tag "${OPT_TAG}" --build-mode docker)
    [ -n "${OPT_IMAGE}" ] && a+=("--image=${OPT_IMAGE}")
    [ -n "${OPT_MAVEN_SETTINGS}" ] && a+=("--maven-settings=${OPT_MAVEN_SETTINGS}")
    tk_call "${a[@]}"
  else
    tk_need_jdk
    tk_maven "${OPT_NAME}" clean package
    if [ -n "${OPT_TAG}" ]; then
      a=(build-java-docker-image --name "${OPT_NAME}" --tag "${OPT_TAG}" --build-mode host)
      [ -n "${OPT_IMAGE}" ] && a+=("--image=${OPT_IMAGE}")
      tk_call "${a[@]}"
    fi
  fi
  if [ -n "${OPT_LOAD_KIND}" ]; then
    if [ -z "${OPT_TAG}" ]; then
      tk_fail 2 '--load-kind needs --tag: only an image can be loaded into Kind.'
    fi
    a=(load-java-image-kind --name "${OPT_NAME}" --tag "${OPT_TAG}")
    [ -n "${OPT_IMAGE}" ] && a+=("--image=${OPT_IMAGE}")
    tk_call "${a[@]}"
  fi
  if [ -z "${OPT_DRY_RUN}" ]; then
    if [ -n "${OPT_TAG}" ]; then
      tk_note "Done. Next: deploy-${OPT_NAME} --tag ${OPT_TAG} (Kind: load-java-image-kind first, unless --load-kind was used; a registry: push-java-docker-image)."
    else
      tk_note "Built applications/${OPT_NAME}/target/${OPT_NAME}.jar. Add --tag 1.0.0 to build the container image as well."
    fi
  fi
}

tk_run main
