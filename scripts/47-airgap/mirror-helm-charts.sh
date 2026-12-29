#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# mirror-helm-charts.sh - Push downloaded chart archives to an internal OCI registry.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : ./mirror-helm-charts.sh --help
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='mirror-helm-charts'
TK_PURPOSE='Push downloaded chart archives to an internal OCI registry.'
TK_DEPS='helm'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  mirror-helm-charts  (version 1.0.0, category 47-airgap)

PURPOSE
  Push downloaded chart archives to an internal OCI registry.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  copies the offline artifacts into your own registry or repository.

WHEN TO USE
  - The cluster cannot reach the public Internet.

USAGE
  Linux/macOS   ./mirror-helm-charts.sh [OPTIONS]
  Windows       mirror-helm-charts.bat [OPTIONS]
  PowerShell    .\mirror-helm-charts.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --chart-dir VALUE     Folder with the chart archives [default:
                        ./offline-bundle/charts]
  --target VALUE        OCI address, for example
                        oci://registry.internal.example.com/charts [default:
                        profile INTERNAL_HELM_OCI]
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
    ./mirror-helm-charts.sh --target oci://registry.internal.example.com/charts --dry-run
    ./mirror-helm-charts.sh --target oci://registry.internal.example.com/charts
  Windows
    mirror-helm-charts.bat --target oci://registry.internal.example.com/charts --dry-run
    mirror-helm-charts.bat --target oci://registry.internal.example.com/charts

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Sign in first: helm registry login REGISTRY (the script never handles the
  password).
  --dry-run prints every command without running it.
  A failing item does not stop the others; the script ends with exit code 19
  and lists what failed. Run it again after fixing the cause.
  Without an OCI registry simply copy the folder and set AIRGAP_CHART_DIR to
  it; the install scripts then read the archives from disk.

REQUIRED DEPENDENCIES
  helm

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm not found on PATH.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  download-required-charts, check-internal-repositories,
  install-offline-components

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
  docs/35-Air-Gapped-Installation.md
  https://helm.sh/docs/topics/registries/
  https://docs.docker.com/reference/cli/docker/image/save/
  https://istio.io/latest/docs/setup/install/helm/
============================================================
TK_HELP_EOF

tk_begin
tk_arg chart-dir value './offline-bundle/charts' 'dir' 0 'Folder with the chart archives'
tk_arg target value '@CFG:INTERNAL_HELM_OCI' 'str' 0 'OCI address, for example oci://registry.internal.example.com/charts'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_require target
  tk_airgap_charts_push "${OPT_CHART_DIR}" "${OPT_TARGET}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Set INTERNAL_HELM_OCI=${OPT_TARGET} in your profile: the install scripts then take every chart from there."
  fi
}

tk_run main
