#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# set-image-version.sh - Write a version into the image list without rolling anything out (for example after a deployment made in another way).
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : local (no cluster change)
# Help      : ./set-image-version.sh --help
#
# Generated from registry/49-image-upgrades.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='set-image-version'
TK_PURPOSE='Write a version into the image list without rolling anything out (for example after a deployment made in another way).'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  set-image-version  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Write a version into the image list without rolling anything out (for
  example after a deployment made in another way).

SIMPLE EXPLANATION
  Correcting one line in the stock book by hand. Nothing on the shelves
  moves: this script only writes down which version counts as the current
  one.

WHEN TO USE
  - compare-images says DIFFERENT because a version was deployed in another
    way, and the list must follow.
  - You want upgrade-image to roll out a version later: write it into the
    list now, then run upgrade-image --name SERVICE without --tag.

USAGE
  Linux/macOS   ./set-image-version.sh --name VALUE --tag VALUE [OPTIONS]
  Windows       set-image-version.bat --name VALUE --tag VALUE [OPTIONS]
  PowerShell    .\set-image-version.ps1 --name VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)
  --tag VALUE           Version (image tag) that is the current one from now
                        on

OPTIONAL ARGUMENTS
  --previous-version VALUE
                        Record this version as the previous one (default:
                        the version the list had until now)
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
  --dry-run             Preview the change without applying it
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
    ./set-image-version.sh --name java-api-server --tag 1.0.1 --dry-run
    ./set-image-version.sh --name java-api-server --tag 1.0.1
    ./set-image-version.sh --name java-api-server --tag 1.0.1 --previous-version 1.0.0
  Windows
    set-image-version.bat --name java-api-server --tag 1.0.1 --dry-run
    set-image-version.bat --name java-api-server --tag 1.0.1
    set-image-version.bat --name java-api-server --tag 1.0.1 --previous-version 1.0.0

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  No tool is started. The script rewrites one entry of config/images.yaml (or --image-list); every
  other line stays as it is.

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the lines of this entry change; comments and all other entries stay
  exactly as they are.
  --dry-run shows what would be written. It is a preview: nothing is sent to
  a cluster, because this script never talks to one.
  upgrade-image and promote-image-upgrade update the list by themselves. You
  only need this script for corrections.
  Keep the list in version control (Git): then every version change has an
  author, a date and a way back.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster. Changes one entry in config/images.yaml (or the file
  given with --image-list).

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  list-images, compare-images, upgrade-image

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
  docs/46-Image-List-and-Upgrades.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
tk_arg tag value '' 'name' 1 'Version (image tag) that is the current one from now on'
tk_arg previous-version value '' 'name' 0 'Record this version as the previous one (default: the version the list had until now)'
tk_arg image-list value '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_parse "$@"

main() {
  local _i _k _v
  if [ "${OPT_TAG}" = latest ]; then
    tk_fail 2 'The tag '\''latest'\'' is not a version. Give a fixed tag such as 1.0.1, so that the list always says which build is meant.'
  fi
  if ! tk_ok fn tk_images_has "${OPT_NAME}"; then
    tk_fail 6 "The image list has no entry '${OPT_NAME}'. Run list-images to see the entries. To add a service, copy an entry in config/images.yaml."
  fi
  OPT_OLD="$(tk_get_try fn tk_images_get "${OPT_NAME}" current)"
  if [ -n "${OPT_PREVIOUS_VERSION}" ]; then
    tk_images_set "${OPT_NAME}" previous "${OPT_PREVIOUS_VERSION}"
  elif [ -n "${OPT_OLD}" ] && [ "${OPT_OLD}" != "${OPT_TAG}" ]; then
    tk_images_set "${OPT_NAME}" previous "${OPT_OLD}"
  fi
  tk_images_set "${OPT_NAME}" current "${OPT_TAG}"
}

tk_run main
