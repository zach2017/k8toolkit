#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# load-image-into-kind.sh - Copy a local Docker image straight into the nodes of a Kind cluster (no registry needed).
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : ./load-image-into-kind.sh --help
#
# Generated from registry/18-kind.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='load-image-into-kind'
TK_PURPOSE='Copy a local Docker image straight into the nodes of a Kind cluster (no registry needed).'
TK_DEPS='kind docker'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  load-image-into-kind  (version 1.0.0, category 18-kind)

PURPOSE
  Copy a local Docker image straight into the nodes of a Kind cluster (no
  registry needed).

SIMPLE EXPLANATION
  A Kind node is a computer inside your computer, with its own shelf of
  images. Building an image puts it on YOUR shelf, not on the node's. This
  script carries the image over to the node's shelf, so a pod can start from
  it without any registry.

WHEN TO USE
  - A locally built image must run in a local cluster.

USAGE
  Linux/macOS   ./load-image-into-kind.sh --image VALUE [OPTIONS]
  Windows       load-image-into-kind.bat --image VALUE [OPTIONS]
  PowerShell    .\load-image-into-kind.ps1 --image VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Local image, as NAME:TAG

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --nodes VALUE         Comma-separated node names (default: every node)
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
    ./load-image-into-kind.sh --image java-api-server:1.0.0 --cluster-name demo-cluster
    ./load-image-into-kind.sh --image localhost:5001/java-api-server:1.0.0 --cluster-name demo-cluster --dry-run
  Windows
    load-image-into-kind.bat --image java-api-server:1.0.0 --cluster-name demo-cluster
    load-image-into-kind.bat --image localhost:5001/java-api-server:1.0.0 --cluster-name demo-cluster --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kind load docker-image <image> --name=<cluster-name> [--nodes=<nodes>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This is the simplest way to run your own image on Kind. The alternative is
  a local registry (create-local-registry, connect-kind-registry).
  ImagePullBackOff after loading usually means the image name or tag in the
  Deployment differs from what was loaded, or imagePullPolicy is Always.
  The image must match the node architecture.

REQUIRED DEPENDENCIES
  kind, docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kind, docker not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  load-image-archive-into-kind, build-docker-image, load-java-image-kind,
  diagnose-image-pull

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
  https://kind.sigs.k8s.io/docs/user/quick-start/
  https://kind.sigs.k8s.io/docs/user/local-registry/
  https://kind.sigs.k8s.io/docs/user/loadbalancer/
============================================================
TK_HELP_EOF

tk_begin
tk_arg image value '' 'image' 1 'Local image, as NAME:TAG'
tk_arg cluster-name value '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
tk_arg nodes value '' 'str' 0 'Comma-separated node names (default: every node)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a _i _k _v
  tk_require cluster-name
  if ! tk_ok fn tk_image_pinned "${OPT_IMAGE}"; then
    tk_fail 2 "'${OPT_IMAGE}' has no fixed tag. With the tag 'latest' Kubernetes tries to pull the image from a registry instead of using the loaded copy."
  fi
  a=(kind load docker-image "${OPT_IMAGE}" "--name=${OPT_CLUSTER_NAME}")
  [ -n "${OPT_NODES}" ] && a+=("--nodes=${OPT_NODES}")
  tk_exec "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Loaded. Deploy with imagePullPolicy IfNotPresent (the toolkit default for Kind) so the node uses its local copy.'
  fi
}

tk_run main
