#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-internal-repositories.sh - Check that charts and Java libraries come from internal sources - settings, files on disk and reachability.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : ./check-internal-repositories.sh --help
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-internal-repositories'
TK_PURPOSE='Check that charts and Java libraries come from internal sources - settings, files on disk and reachability.'
TK_DEPS='curl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-internal-repositories  (version 1.0.0, category 47-airgap)

PURPOSE
  Check that charts and Java libraries come from internal sources -
  settings, files on disk and reachability.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  inspects the offline artifacts and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-internal-repositories.sh [OPTIONS]
  Windows       check-internal-repositories.bat [OPTIONS]
  PowerShell    .\check-internal-repositories.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./check-internal-repositories.sh --profile airgap
    ./check-internal-repositories.sh --profile airgap --output json
  Windows
    check-internal-repositories.bat --profile airgap
    check-internal-repositories.bat --profile airgap --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl --silent --output <devnull> --max-time 15 --write-out %{http_code} <maven>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Order used by the install scripts: AIRGAP_CHART_DIR (files on disk), then
  INTERNAL_HELM_OCI, then INTERNAL_HELM_REPO_URL, and only when none is set
  the public repositories.
  Passwords for repositories are not settings of the toolkit: use helm
  registry login and your Maven settings file.
  Behind a proxy list the cluster-internal names in NO_PROXY_LIST (.svc,
  .cluster.local, the API server), or kubectl and helm calls are sent to the
  proxy.

REQUIRED DEPENDENCIES
  curl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): curl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  check-internal-registry, mirror-helm-charts, download-required-charts,
  display-config, install-offline-components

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
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  tk_lreport 'Internal repository check'
  tk_infoline "Chart folder (AIRGAP_CHART_DIR): $(tk_value 'CFG.AIRGAP_CHART_DIR')"
  tk_infoline "Internal OCI chart registry (INTERNAL_HELM_OCI): $(tk_value 'CFG.INTERNAL_HELM_OCI')"
  tk_infoline "Internal chart repository (INTERNAL_HELM_REPO_URL): $(tk_value 'CFG.INTERNAL_HELM_REPO_URL')"
  tk_infoline "Internal Maven repository (INTERNAL_MAVEN_REPO_URL): $(tk_value 'CFG.INTERNAL_MAVEN_REPO_URL')"
  tk_check 'Charts have an internal source' nonempty '' 14 'None of AIRGAP_CHART_DIR, INTERNAL_HELM_OCI and INTERNAL_HELM_REPO_URL is set: the install scripts would try the public chart repositories.' 'display-config mirror-helm-charts' fn tk_first_set "$(tk_value 'CFG.AIRGAP_CHART_DIR')" "$(tk_value 'CFG.INTERNAL_HELM_OCI')" "$(tk_value 'CFG.INTERNAL_HELM_REPO_URL')"
  OPT_DIR="$(tk_value 'CFG.AIRGAP_CHART_DIR')"
  if [ -n "${OPT_DIR}" ]; then
    tk_check 'The chart folder contains chart archives' nonempty '' 6 "No *.tgz files in ${OPT_DIR}." download-required-charts fn tk_dir_files "${OPT_DIR}" '*.tgz'
    tk_show 'Chart archives in the folder' count fn tk_dir_files "${OPT_DIR}" '*.tgz'
    tk_show 'Charts pinned by this toolkit' count fn tk_versions_table charts
  fi
  OPT_MAVEN="$(tk_value 'CFG.INTERNAL_MAVEN_REPO_URL')"
  if [ -n "${OPT_MAVEN}" ]; then
    if tk_ok has curl; then
      tk_wcheck 'The internal Maven repository answers' match '^(200|301|302|401|403)$' 11 "No HTTP answer from ${OPT_MAVEN}. 401 or 403 would be fine here: the repository is reachable and wants a sign-in (your Maven settings file)." build-java-application x curl --silent --output "$(tk_value 'DEVNULL')" --max-time 15 --write-out '%{http_code}' "${OPT_MAVEN}"
    fi
  else
    tk_skip 'Internal Maven repository' 'INTERNAL_MAVEN_REPO_URL is not set: only needed to build the Java applications inside the restricted network'
  fi
  tk_infoline "HTTP proxy (HTTP_PROXY_URL): $(tk_value 'CFG.HTTP_PROXY_URL')"
  tk_infoline "No-proxy list (NO_PROXY_LIST): $(tk_value 'CFG.NO_PROXY_LIST')"
  tk_endreport
}

tk_run main
