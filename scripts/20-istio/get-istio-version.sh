#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-istio-version.sh - Show the Istio version of the control plane, the gateways and this computer's istioctl.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : ./get-istio-version.sh --help
#
# Generated from registry/20-istio.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-istio-version'
TK_PURPOSE='Show the Istio version of the control plane, the gateways and this computer'\''s istioctl.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-istio-version  (version 1.0.0, category 20-istio)

PURPOSE
  Show the Istio version of the control plane, the gateways and this
  computer's istioctl.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script reads the current Istio components and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-istio-version.sh [OPTIONS]
  Windows       get-istio-version.bat [OPTIONS]
  PowerShell    .\get-istio-version.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./get-istio-version.sh
    ./get-istio-version.sh --output json
  Windows
    get-istio-version.bat
    get-istio-version.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>
  kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  helm list --all-namespaces --filter=istio --no-headers

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Control plane and sidecars should be on the same minor version; sidecars
  may lag one minor version behind during an upgrade.
  Sidecars keep their old version until their pods are restarted
  (restart-injected-deployment).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list pods

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-istio-proxies, get-istio-revisions, upgrade-istiod, check-istioctl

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
TK_HELP_EOF

tk_begin
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_lreport 'Istio versions'
  tk_field 'Pinned in this toolkit' "$(tk_value 'VER.istio.version')"
  tk_show 'Control plane image(s)' ctpl '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .spec.template.spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}' deployments --all-namespaces --selector=app=istiod
  tk_show 'Ingress gateway proxy image(s)' ctpl '{{range .items}}{{.metadata.name}}: {{range .spec.containers}}{{if eq .name "istio-proxy"}}{{.image}}{{end}}{{end}}{{"\n"}}{{end}}' pods "--namespace=$(tk_value 'CFG.ISTIO_GATEWAY_NAMESPACE')" "--selector=$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')"
  tk_show 'Helm releases' h list --all-namespaces --filter=istio --no-headers
  if tk_ok has istioctl; then
    tk_show 'istioctl on this computer' fn tk_tool_version istioctl
  else
    tk_skip 'istioctl on this computer' 'istioctl is not installed'
  fi
  tk_endreport
}

tk_run main
