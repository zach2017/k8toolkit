#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# generate-offline-bundle.sh - Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable).
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : ./generate-offline-bundle.sh --help
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='generate-offline-bundle'
TK_PURPOSE='Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable).'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  generate-offline-bundle  (version 1.0.0, category 47-airgap)

PURPOSE
  Build a complete offline bundle - charts, image archives, the version list
  and checksums (run where the internet is reachable).

SIMPLE EXPLANATION
  Packing for an expedition to a place without shops: you write the list at
  home, pack everything, tick it off, and seal the boxes. At the destination
  you first check the seals - then you unpack.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-offline-bundle.sh [OPTIONS]
  Windows       generate-offline-bundle.bat [OPTIONS]
  PowerShell    .\generate-offline-bundle.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder for the bundle (created when missing)
                        [default: ./offline-bundle]
  --skip-images         Leave the image archives out (when images are
                        mirrored registry to registry)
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
    ./generate-offline-bundle.sh --dry-run
    ./generate-offline-bundle.sh
    ./generate-offline-bundle.sh --output-dir /media/usb/offline-bundle --skip-images
  Windows
    generate-offline-bundle.bat --dry-run
    generate-offline-bundle.bat
    generate-offline-bundle.bat --output-dir /media/usb/offline-bundle --skip-images

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: download-required-charts --output-dir <output-dir>/charts
  toolkit script: download-required-images
  toolkit script: export-image-archives --output-dir <output-dir>/images

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The list comes from config/versions.yaml: images the toolkit pins itself
  (applications' base images, Keycloak, PostgreSQL, helper images). Images
  INSIDE third-party charts (Istio, KEDA, monitoring) are listed with
  --chart-dir after download-required-charts.
  --dry-run prints every command without running it.
  A failing item does not stop the others; the script ends with exit code 19
  and lists what failed. Run it again after fixing the cause.
  SHA256SUMS at the top of the bundle covers every file in it.
  validate-offline-bundle checks it on the other side.
  The image archives fit the processor architecture of the computer that
  built the bundle (written into BUNDLE.txt).

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: helm, docker.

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
  validate-offline-bundle, download-required-charts, export-image-archives,
  list-required-images, install-offline-components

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
tk_arg output-dir value './offline-bundle' 'path' 0 'Folder for the bundle (created when missing)'
tk_arg skip-images flag '' '' 0 'Leave the image archives out (when images are mirrored registry to registry)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  tk_call download-required-charts --output-dir "${OPT_OUTPUT_DIR}/charts"
  if [ -z "${OPT_SKIP_IMAGES}" ]; then
    tk_call download-required-images
    tk_call export-image-archives --output-dir "${OPT_OUTPUT_DIR}/images"
  fi
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_write_to "${OPT_OUTPUT_DIR}/versions.tsv" fn tk_versions_table all
    tk_write_to "${OPT_OUTPUT_DIR}/charts.tsv" fn tk_versions_table charts
    tk_write_to "${OPT_OUTPUT_DIR}/images.tsv" fn tk_versions_table images
    { printf 'Kubernetes Platform Toolkit offline bundle\ncreated: %s\ntoolkit version: %s\narchitecture of the image archives: %s\n' "$(tk_now_iso)" "$TK_VERSION" "$(uname -m)"; } > "$OPT_OUTPUT_DIR/BUNDLE.txt"
    tk_airgap_checksums "${OPT_OUTPUT_DIR}"
    tk_note "Bundle ready in ${OPT_OUTPUT_DIR}. Copy the folder AND the toolkit itself into the restricted network, then run validate-offline-bundle there."
    tk_note "Not in the bundle: command-line tools (list-required-tools), Java libraries (INTERNAL_MAVEN_REPO_URL) and the images inside third-party charts (list-required-images --chart-dir ${OPT_OUTPUT_DIR}/charts)."
  fi
}

tk_run main
