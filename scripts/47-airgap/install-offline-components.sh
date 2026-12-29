#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-offline-components.sh - Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work).
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : ./install-offline-components.sh --help
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-offline-components'
TK_PURPOSE='Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work).'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  install-offline-components  (version 1.0.0, category 47-airgap)

PURPOSE
  Check that everything is ready for an offline installation, then show the
  installation commands in order (the normal install scripts do the work).

SIMPLE EXPLANATION
  Before a ship leaves the harbour the captain walks the checklist: fuel,
  water, charts. Only when every box is ticked does the ship sail. This
  script is that walk - the sailing itself is done by the normal install
  scripts.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-offline-components.sh [OPTIONS]
  Windows       install-offline-components.bat [OPTIONS]
  PowerShell    .\install-offline-components.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --bundle-dir VALUE    Offline bundle to validate first (optional)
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
    ./install-offline-components.sh --profile airgap
    ./install-offline-components.sh --profile airgap --bundle-dir ./offline-bundle
  Windows
    install-offline-components.bat --profile airgap
    install-offline-components.bat --profile airgap --bundle-dir .\offline-bundle

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: validate-offline-bundle --bundle-dir <bundle-dir>
  toolkit script: check-internal-repositories
  toolkit script: check-internal-registry

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This script changes nothing. It refuses to say 'ready' while a chart
  source or the registry is not configured, so that an installation cannot
  fall back to public sources unnoticed.
  Third-party charts take their image names from
  config/values/COMPONENT.airgap.yaml; write those with the table from
  rewrite-image-references.
  Fonts, scripts and styles of the demonstration applications are packaged
  in their images; they load nothing from the internet.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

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

RELATED SCRIPTS
  validate-offline-bundle, check-internal-registry,
  check-internal-repositories, rewrite-image-references, run-complete-demo,
  get-pod-images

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
tk_arg bundle-dir value '' 'dir' 0 'Offline bundle to validate first (optional)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  OPT_FAILED=''
  if [ -n "${OPT_BUNDLE_DIR}" ]; then
    tk_trycall validate-offline-bundle --bundle-dir "${OPT_BUNDLE_DIR}"
    if [ "${TK_RC}" != 0 ]; then
      tk_fail 8 'The bundle did not pass validation. Nothing should be installed from it.'
    fi
  fi
  tk_trycall check-internal-repositories
  if [ "${TK_RC}" != 0 ]; then
    OPT_FAILED="${OPT_FAILED} chart-or-maven-sources"
  fi
  tk_trycall check-internal-registry
  if [ "${TK_RC}" != 0 ]; then
    OPT_FAILED="${OPT_FAILED} registry"
  fi
  if [ -n "${OPT_FAILED}" ]; then
    tk_fail 14 "Not ready for an offline installation:${OPT_FAILED}. Fix the settings in your profile (config/airgap.env) first."
  fi
  tk_say ''
  tk_say 'Ready. With these settings the normal scripts install from internal sources only. Suggested order:'
  tk_say '  1. check-prerequisites --with-cluster'
  tk_say '  2. run-complete-demo --profile airgap --namespace demo --dry-run     (read the plan; search it for public registry names)'
  tk_say '  3. run-complete-demo --profile airgap --namespace demo --skip-build  (images of the applications come from your registry)'
  tk_say '     or step by step: install-postgresql, install-istio-base, install-istiod, install-istio-gateway, install-keycloak ...'
  tk_say '  4. verify-complete-demo --namespace demo'
  tk_say ''
  tk_say 'After installing, list every image the cluster really runs and look for public registries:'
  tk_say '  get-pod-images --all-namespaces'
}

tk_run main
