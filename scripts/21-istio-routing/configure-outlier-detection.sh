#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# configure-outlier-detection.sh - Set outlier detection: stop sending requests to pods that keep failing (in the DestinationRule of that Service).
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : ./configure-outlier-detection.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='configure-outlier-detection'
TK_PURPOSE='Set outlier detection: stop sending requests to pods that keep failing (in the DestinationRule of that Service).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  configure-outlier-detection  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Set outlier detection: stop sending requests to pods that keep failing (in
  the DestinationRule of that Service).

SIMPLE EXPLANATION
  Outlier detection is a supervisor who notices that one cashier keeps
  getting orders wrong and sends that cashier on a short break, so customers
  go to the others.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-outlier-detection.sh --name VALUE [OPTIONS]
  Windows       configure-outlier-detection.bat --name VALUE [OPTIONS]
  PowerShell    .\configure-outlier-detection.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the DestinationRule (usually the Service
                        name)

OPTIONAL ARGUMENTS
  --host VALUE          Service the rule applies to (default: the same as
                        --name; only used when the rule does not exist yet)
  --consecutive-errors VALUE
                        Remove a pod after this many 5xx answers in a row
                        [default: 5]
  --interval VALUE      How often pods are judged [default: 10s]
  --ejection-time VALUE How long a removed pod stays out (grows with
                        repeats) [default: 30s]
  --max-ejection-percent VALUE
                        Never remove more than this share of the pods
                        [default: 50]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./configure-outlier-detection.sh --namespace demo --name java-api-server --dry-run
    ./configure-outlier-detection.sh --namespace demo --name java-api-server
  Windows
    configure-outlier-detection.bat --namespace demo --name java-api-server --dry-run
    configure-outlier-detection.bat --namespace demo --name java-api-server

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get destinationrules.networking.istio.io <name> -o name
  kubectl apply -f <generated manifest: DestinationRule>
  kubectl patch destinationrules.networking.istio.io <name> --type=merge
  --patch-file=<tmp>/patch.json (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The settings apply to every sidecar that CALLS the Service, each on its
  own: 10 connections per calling pod, not 10 in total.
  Requests refused by the limit get HTTP 503 with the flag UO in the
  caller's access log; removed pods show as ejected in get-istio-endpoints.
  Other settings of the DestinationRule (subsets, TLS mode) are kept: the
  change is merged in.
  A DestinationRule installed by Helm is reset by the next 'helm upgrade':
  put lasting settings into the values file.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list destinationrules
  get, create, patch destinationrule
  patch destinationrules

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-destination-rules, create-destination-rule, configure-retries,
  get-istio-clusters, diagnose-503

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Name of the DestinationRule (usually the Service name)'
tk_arg host value '' 'host' 0 'Service the rule applies to (default: the same as --name; only used when the rule does not exist yet)'
tk_arg consecutive-errors value '5' 'posint' 0 'Remove a pod after this many 5xx answers in a row'
tk_arg interval value '10s' 'duration' 0 'How often pods are judged'
tk_arg ejection-time value '30s' 'duration' 0 'How long a removed pod stays out (grows with repeats)'
tk_arg max-ejection-percent value '50' 'posint' 0 'Never remove more than this share of the pods'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_dr_min <<'TK_BLOCK_EOF' || true
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  host: %{host}
TK_BLOCK_EOF
TPL_dr_min="${TPL_dr_min%$'\n'}"

IFS= read -r -d '' TPL_patch_outlier <<'TK_BLOCK_EOF' || true
{"spec": {"trafficPolicy": {"outlierDetection": {"consecutive5xxErrors": %{consecutive-errors|int}, "interval": "%{interval}", "baseEjectionTime": "%{ejection-time}", "maxEjectionPercent": %{max-ejection-percent|int}}}}}
TK_BLOCK_EOF
TPL_patch_outlier="${TPL_patch_outlier%$'\n'}"

main() {
  [ -z "${OPT_HOST}" ] && OPT_HOST="${OPT_NAME}"
  OPT_FRESH=''
  if ! tk_ok kn get destinationrules.networking.istio.io "${OPT_NAME}" -o name; then
    tk_note "DestinationRule ${OPT_NAME} does not exist yet; creating it for host ${OPT_HOST}."
    tk_apply "${TPL_dr_min}"
    OPT_FRESH=true
  fi
  tk_render_to "$(tk_value 'TMP')/patch.json" "${TPL_patch_outlier}"
  if [ -n "${OPT_DRY_RUN}" ] && [ -n "${OPT_FRESH}" ]; then
    tk_note 'PREVIEW: the policy would then be merged into the new rule. The API server cannot check that step now, because the rule does not exist yet.'
  else
    tk_mutate "Set outlier detection of DestinationRule ${OPT_NAME}: eject after ${OPT_CONSECUTIVE_ERRORS} errors for ${OPT_EJECTION_TIME}" patch destinationrules.networking.istio.io "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/patch.json"
  fi
}

tk_run main
