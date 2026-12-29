#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# save-docker-image.sh - Write one or more local images to a tar archive (for transfer to a computer without internet).
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : ./save-docker-image.sh --help
#
# Generated from registry/17-docker.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='save-docker-image'
TK_PURPOSE='Write one or more local images to a tar archive (for transfer to a computer without internet).'
TK_DEPS='docker'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  save-docker-image  (version 1.0.0, category 17-docker)

PURPOSE
  Write one or more local images to a tar archive (for transfer to a
  computer without internet).

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script writes the container images to an archive file.

WHEN TO USE
  - Images must travel to a machine without Internet access.

USAGE
  Linux/macOS   ./save-docker-image.sh --image VALUE --archive VALUE [OPTIONS]
  Windows       save-docker-image.bat --image VALUE --archive VALUE [OPTIONS]
  PowerShell    .\save-docker-image.ps1 --image VALUE --archive VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Image to save, as NAME:TAG (repeatable)
  --archive VALUE       Archive file to write

OPTIONAL ARGUMENTS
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
    ./save-docker-image.sh --image localhost:5001/java-api-server:1.0.0 --archive ./output/images.tar
    ./save-docker-image.sh --image curlimages/curl:8.24.0 --image busybox:1.37.0 --archive ./output/tools.tar --dry-run
  Windows
    save-docker-image.bat --image localhost:5001/java-api-server:1.0.0 --archive .\output/images.tar
    save-docker-image.bat --image curlimages/curl:8.24.0 --image busybox:1.37.0 --archive .\output/tools.tar --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker save --output=<archive> [<_>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The archive holds the image for the architecture stored locally (usually
  your computer's). Check that it matches the target cluster.
  Create a checksum afterwards (generate-offline-bundle) so the copy can be
  verified.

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
  load-docker-image, load-image-archive-into-kind, generate-offline-bundle,
  generate-offline-bundle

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
tk_arg image multi '' 'image' 1 'Image to save, as NAME:TAG (repeatable)'
tk_arg archive value '' 'path' 1 'Archive file to write'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a _i _k _v
  a=(docker save "--output=${OPT_ARCHIVE}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("${_i}"); done < <(tk_items "${OPT_IMAGE}")
  tk_exec "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Saved to ${OPT_ARCHIVE}. Load it elsewhere with load-docker-image or load-image-archive-into-kind."
  fi
}

tk_run main
