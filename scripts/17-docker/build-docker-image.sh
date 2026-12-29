#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# build-docker-image.sh - Build a container image from a Dockerfile for the architecture of this computer.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : ./build-docker-image.sh --help
#
# Generated from registry/17-docker.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='build-docker-image'
TK_PURPOSE='Build a container image from a Dockerfile for the architecture of this computer.'
TK_DEPS='docker'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  build-docker-image  (version 1.0.0, category 17-docker)

PURPOSE
  Build a container image from a Dockerfile for the architecture of this
  computer.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script builds the container images on this computer.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-docker-image.sh --image VALUE --tag VALUE [OPTIONS]
  Windows       build-docker-image.bat --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\build-docker-image.ps1 --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --context VALUE       Build context folder (the files the Dockerfile may
                        copy) [default: .]
  --dockerfile VALUE    Dockerfile to use (default: Dockerfile in the
                        context folder)
  --build-arg VALUE     Build argument, KEY=VALUE (repeatable; never for
                        secrets)
  --target-platform VALUE
                        Target platform, for example linux/amd64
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
    ./build-docker-image.sh --image localhost:5001/java-api-server --tag 1.0.0 --context ./applications/java-api-server
    ./build-docker-image.sh --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --context ./applications/java-api-server --target-platform linux/amd64 --dry-run
  Windows
    build-docker-image.bat --image localhost:5001/java-api-server --tag 1.0.0 --context .\applications/java-api-server
    build-docker-image.bat --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --context .\applications/java-api-server --target-platform linux/amd64 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker build --tag=<image>:<tag> [--file=<dockerfile>] [--build-arg=<_>]
  [--platform=<target-platform>] [--no-cache] [--pull] <context>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Use a fixed tag (or a digest). The tag 'latest' is refused or warned
  about: it does not tell you what you are running and breaks rollbacks.
  Build arguments are stored in the image history. Never pass passwords or
  tokens as --build-arg.
  On an Apple Silicon or other ARM computer the image is built for ARM. An
  AKS cluster with x86 nodes needs --target-platform linux/amd64 or
  build-multiarch-image.
  --dry-run prints the command without running it (Docker has no dry run of
  its own).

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
  build-java-docker-image, build-multiarch-image, tag-docker-image,
  push-docker-image, load-image-into-kind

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
  docs/07-Kind-Guide.md
  https://docs.docker.com/reference/cli/docker/
  https://docs.docker.com/build/building/multi-platform/
  https://docs.docker.com/build/building/best-practices/
============================================================
TK_HELP_EOF

tk_begin
tk_arg image value '' 'image' 1 'Container image, without the tag'
tk_arg tag value '' 'name' 1 'Container image tag (never '\''latest'\'' for real deployments)'
tk_arg context value '.' 'dir' 0 'Build context folder (the files the Dockerfile may copy)'
tk_arg dockerfile value '' 'file' 0 'Dockerfile to use (default: Dockerfile in the context folder)'
tk_arg build-arg multi '' 'kv' 0 'Build argument, KEY=VALUE (repeatable; never for secrets)'
tk_arg target-platform value '' 'str' 0 'Target platform, for example linux/amd64'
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
  a=(docker build "--tag=${OPT_IMAGE}:${OPT_TAG}")
  [ -n "${OPT_DOCKERFILE}" ] && a+=("--file=${OPT_DOCKERFILE}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--build-arg=${_i}"); done < <(tk_items "${OPT_BUILD_ARG}")
  [ -n "${OPT_TARGET_PLATFORM}" ] && a+=("--platform=${OPT_TARGET_PLATFORM}")
  [ -n "${OPT_NO_CACHE}" ] && a+=(--no-cache)
  [ -n "${OPT_PULL}" ] && a+=(--pull)
  a+=("${OPT_CONTEXT}")
  tk_exec "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Built ${OPT_IMAGE}:${OPT_TAG}. Next: load-image-into-kind (local cluster) or push-docker-image (registry)."
  fi
}

tk_run main
