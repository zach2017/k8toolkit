#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# import-image-archives.sh - Load image archives (.tar files) into this computer's Docker - the first step inside the restricted network.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : ./import-image-archives.sh --help
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='import-image-archives'
TK_PURPOSE='Load image archives (.tar files) into this computer'\''s Docker - the first step inside the restricted network.'
TK_DEPS='docker'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  import-image-archives  (version 1.0.0, category 47-airgap)

PURPOSE
  Load image archives (.tar files) into this computer's Docker - the first
  step inside the restricted network.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script loads
  saved offline artifacts into the target system.

WHEN TO USE
  - Moving configuration between environments.

USAGE
  Linux/macOS   ./import-image-archives.sh [OPTIONS]
  Windows       import-image-archives.bat [OPTIONS]
  PowerShell    .\import-image-archives.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --input-dir VALUE     Folder with the image archives [default:
                        ./offline-bundle/images]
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
    ./import-image-archives.sh --dry-run
    ./import-image-archives.sh
    ./import-image-archives.sh --input-dir /media/usb/images
  Windows
    import-image-archives.bat --dry-run
    import-image-archives.bat
    import-image-archives.bat --input-dir /media/usb/images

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
  The checksums are verified before anything is loaded.
  --dry-run prints every command without running it.
  A failing item does not stop the others; the script ends with exit code 19
  and lists what failed. Run it again after fixing the cause.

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
  export-image-archives, validate-offline-bundle, mirror-container-images,
  load-image-archive-into-kind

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
tk_arg input-dir value './offline-bundle/images' 'dir' 0 'Folder with the image archives'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  if tk_ok fn tk_path_exists "${OPT_INPUT_DIR}/SHA256SUMS"; then
    OPT_PROBLEMS="$(tk_get fn tk_airgap_problems "${OPT_INPUT_DIR}")" || exit $?
    if [ -n "${OPT_PROBLEMS}" ]; then
      tk_say "${OPT_PROBLEMS}"
      tk_fail 8 "The archives in ${OPT_INPUT_DIR} do not match SHA256SUMS. They were changed or damaged on the way; nothing was loaded."
    fi
    tk_note 'Checksums verified.'
  else
    tk_warn "No SHA256SUMS file in ${OPT_INPUT_DIR}: the archives cannot be verified."
  fi
  tk_airgap_images load "${OPT_INPUT_DIR}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Next: mirror-container-images --registry REGISTRY (push to the internal registry), or for Kind: load-image-archive-into-kind.'
  fi
}

tk_run main
