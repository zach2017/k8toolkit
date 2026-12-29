#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# detect-istio-installation.sh - Find out whether Istio is installed, by whom (Helm or the AKS add-on) and in which mode.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : ./detect-istio-installation.sh --help
#
# Generated from registry/20-istio.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='detect-istio-installation'
TK_PURPOSE='Find out whether Istio is installed, by whom (Helm or the AKS add-on) and in which mode.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  detect-istio-installation  (version 1.0.0, category 20-istio)

PURPOSE
  Find out whether Istio is installed, by whom (Helm or the AKS add-on) and
  in which mode.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script works with Istio components.

WHEN TO USE
  - You need to work with Istio components.

USAGE
  Linux/macOS   ./detect-istio-installation.sh [OPTIONS]
  Windows       detect-istio-installation.bat [OPTIONS]
  PowerShell    .\detect-istio-installation.ps1 [OPTIONS]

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
    ./detect-istio-installation.sh
    ./detect-istio-installation.sh --output json
  Windows
    detect-istio-installation.bat
    detect-istio-installation.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace aks-istio-system -o name
  helm list --all-namespaces --filter=istio --no-headers
  kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>
  kubectl get customresourcedefinitions -o name
  kubectl get namespaces -o go-template=<fields>
  kubectl get daemonsets --all-namespaces --selector=app=ztunnel -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A namespace must use ONE data plane: sidecars or ambient. A namespace
  listed on both lines above is misconfigured.
  On AKS with the add-on, injection uses the label istio.io/rev=asm-X-Y
  instead of istio-injection=enabled.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, list deployments
  get, list namespaces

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
  get-istio-status, get-istio-revisions, check-sidecar-injection,
  get-aks-istio-status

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
  tk_lreport 'Istio installation'
  tk_show State fn tk_component_state istio
  tk_section 'Who manages it'
  tk_wcheck 'Istio is self-managed (not the AKS add-on)' fail '' 17 'AKS manages Istio here (namespace aks-istio-system). Do not install, upgrade or remove it with Helm; use az aks mesh commands.' get-aks-istio-status k get namespace aks-istio-system -o name
  tk_show 'Helm releases named istio*' h list --all-namespaces --filter=istio --no-headers
  tk_section 'Control plane'
  tk_show 'istiod deployments' ctpl '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}} revision={{with index .metadata.labels "istio.io/rev"}}{{.}}{{end}} ready={{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}' deployments --all-namespaces --selector=app=istiod
  tk_show 'Istio CRDs installed' count grep 'istio\.io' k get customresourcedefinitions -o name
  tk_section 'Data plane mode'
  tk_show 'Namespaces with sidecar injection' ctpl '{{range .items}}{{if or (eq (index .metadata.labels "istio-injection") "enabled") (index .metadata.labels "istio.io/rev")}}{{.metadata.name}} {{end}}{{end}}' namespaces
  tk_show 'Namespaces in ambient mode' ctpl '{{range .items}}{{if eq (index .metadata.labels "istio.io/dataplane-mode") "ambient"}}{{.metadata.name}} {{end}}{{end}}' namespaces
  tk_show 'ztunnel (ambient data plane) DaemonSets' count k get daemonsets --all-namespaces --selector=app=ztunnel -o name
  tk_endreport
}

tk_run main
