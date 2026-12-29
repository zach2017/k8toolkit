#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# build-all-java-applications.sh - Build all seven demonstration applications, one after the other.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : ./build-all-java-applications.sh --help
#
# Generated from registry/29-java-build.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='build-all-java-applications'
TK_PURPOSE='Build all seven demonstration applications, one after the other.'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  build-all-java-applications  (version 1.0.0, category 29-java-build)

PURPOSE
  Build all seven demonstration applications, one after the other.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script builds
  the Java applications on this computer.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-all-java-applications.sh [OPTIONS]
  Windows       build-all-java-applications.bat [OPTIONS]
  PowerShell    .\build-all-java-applications.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --tag VALUE           Image tag, for example 1.0.0. With a tag the
                        container images are built too
  --build-mode VALUE    Where Maven runs: on this computer (needs a JDK 25)
                        or inside Docker [default: host]
  --load-kind           After building each image, load it into the Kind
                        cluster
  --skip-tests          Do not run the tests (host build)
  --use-system-maven    Use the installed Maven (mvn) instead of the bundled
                        Maven Wrapper
  --offline             Do not download anything (everything must be in the
                        local Maven repository already)
  --keep-going          Build the remaining applications when one fails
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
    ./build-all-java-applications.sh
    ./build-all-java-applications.sh --tag 1.0.0 --profile kind --load-kind
    ./build-all-java-applications.sh --tag 1.0.0 --build-mode docker --keep-going
  Windows
    build-all-java-applications.bat
    build-all-java-applications.bat --tag 1.0.0 --profile kind --load-kind
    build-all-java-applications.bat --tag 1.0.0 --build-mode docker --keep-going

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: build-java-application --name <_> --build-mode <build-mode> [--tag=<tag>]
  [--load-kind] [--skip-tests] [--use-system-maven] [--offline] [--dry-run]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Stops at the first failure unless --keep-going is given; then the exit
  code is 19 (partly done) and the failed applications are listed.
  The first build downloads the libraries and takes a few minutes; later
  builds are much faster.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-java-application, load-java-image-kind, run-complete-demo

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
tk_arg tag value '' 'str' 0 'Image tag, for example 1.0.0. With a tag the container images are built too'
tk_arg build-mode value 'host' 'enum:host,docker' 0 'Where Maven runs: on this computer (needs a JDK 25) or inside Docker'
tk_arg load-kind flag '' '' 0 'After building each image, load it into the Kind cluster'
tk_arg skip-tests flag '' '' 0 'Do not run the tests (host build)'
tk_arg use-system-maven flag '' '' 0 'Use the installed Maven (mvn) instead of the bundled Maven Wrapper'
tk_arg offline flag '' '' 0 'Do not download anything (everything must be in the local Maven repository already)'
tk_arg keep-going flag '' '' 0 'Build the remaining applications when one fails'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a _i _k _v
  OPT_APPS="$(tk_get fn tk_java_apps)" || exit $?
  OPT_FAILED=''
  OPT_BUILT=0
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    tk_say "=== ${_i} ==="
    a=(build-java-application --name "${_i}" --build-mode "${OPT_BUILD_MODE}")
    [ -n "${OPT_TAG}" ] && a+=("--tag=${OPT_TAG}")
    [ -n "${OPT_LOAD_KIND}" ] && a+=(--load-kind)
    [ -n "${OPT_SKIP_TESTS}" ] && a+=(--skip-tests)
    [ -n "${OPT_USE_SYSTEM_MAVEN}" ] && a+=(--use-system-maven)
    [ -n "${OPT_OFFLINE}" ] && a+=(--offline)
    [ -n "${OPT_DRY_RUN}" ] && a+=(--dry-run)
    tk_trycall "${a[@]}"
    if [ "${TK_RC}" = 0 ]; then
      OPT_BUILT=$((OPT_BUILT + 1))
    else
      OPT_FAILED="${OPT_FAILED} $_i"
      if [ -z "${OPT_KEEP_GOING}" ]; then
        tk_fail 1 "Building ${_i} failed. Fix it, or add --keep-going to build the others anyway."
      fi
    fi
  done < <(tk_items "${OPT_APPS}")
  if [ -n "${OPT_FAILED}" ]; then
    tk_fail 19 "Built ${OPT_BUILT} application(s); failed:${OPT_FAILED}"
  fi
  tk_note "Built all ${OPT_BUILT} applications."
}

tk_run main
