#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-keyvault-csi-provider-errors.sh - Collect signs of trouble in the Azure Key Vault provider for the Secrets Store CSI driver - unready pods, blocked containers, restarts and warning events.
#
# Category  : 48-optional-components (Optional components)
# Operation : read-only
# Help      : ./get-keyvault-csi-provider-errors.sh --help
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-keyvault-csi-provider-errors'
TK_PURPOSE='Collect signs of trouble in the Azure Key Vault provider for the Secrets Store CSI driver - unready pods, blocked containers, restarts and warning events.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-keyvault-csi-provider-errors  (version 1.0.0, category 48-optional-components)

PURPOSE
  Collect signs of trouble in the Azure Key Vault provider for the Secrets
  Store CSI driver - unready pods, blocked containers, restarts and warning
  events.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script reads
  the current optional components and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current optional components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keyvault-csi-provider-errors.sh [OPTIONS]
  Windows       get-keyvault-csi-provider-errors.bat [OPTIONS]
  PowerShell    .\get-keyvault-csi-provider-errors.ps1 [OPTIONS]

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
    ./get-keyvault-csi-provider-errors.sh
    ./get-keyvault-csi-provider-errors.sh --output json
  Windows
    get-keyvault-csi-provider-errors.bat
    get-keyvault-csi-provider-errors.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --namespace=<namespace>
  --selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure -o go-template=<fields>
  kubectl get persistentvolumeclaims --namespace=<namespace> -o go-template=<fields>
  kubectl get events --namespace=<namespace> --field-selector=type=Warning --sort-by=.lastTimestamp
  -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Log lines are not included; read them with get-keyvault-csi-provider-logs,
  which masks passwords and tokens.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get, list persistentvolumeclaims

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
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
  get-keyvault-csi-provider-status, get-keyvault-csi-provider-logs,
  verify-keyvault-csi-provider, diagnose-pod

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
  docs/36-Production-Readiness.md
  https://www.rabbitmq.com/docs
  https://external-secrets.io/latest/
  https://strimzi.io/documentation/
  https://argo-cd.readthedocs.io/en/stable/
============================================================
TK_HELP_EOF

tk_begin
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_not_ready_pods <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_not_ready_pods="${TPL_not_ready_pods%$'\n'}"

IFS= read -r -d '' TPL_waiting <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_waiting="${TPL_waiting%$'\n'}"

IFS= read -r -d '' TPL_restarts <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_restarts="${TPL_restarts%$'\n'}"

IFS= read -r -d '' TPL_warn_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_warn_events="${TPL_warn_events%$'\n'}"

main() {
  tk_lreport 'Errors of keyvault-csi-provider'
  tk_field Namespace "$(tk_value 'VER.keyvault_csi.namespace')"
  tk_check 'Every pod is ready' empty '' 15 'Pods that are not ready.' 'describe-pod get-keyvault-csi-provider-logs' ctpl "${TPL_not_ready_pods}" pods "--namespace=$(tk_value 'VER.keyvault_csi.namespace')" --selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure
  tk_check 'No container is blocked or crashing' empty '' 15 'ImagePullBackOff, CrashLoopBackOff, CreateContainerConfigError ...' 'diagnose-pod diagnose-image-pull diagnose-crashloop' ctpl "${TPL_waiting}" pods "--namespace=$(tk_value 'VER.keyvault_csi.namespace')" --selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure
  tk_wcheck 'No container restarted often' empty '' 20 'More than three restarts.' 'get-previous-logs diagnose-oom' ctpl "${TPL_restarts}" pods "--namespace=$(tk_value 'VER.keyvault_csi.namespace')" --selector=app.kubernetes.io/instance=csi-secrets-store-provider-azure
  tk_wcheck 'Every volume claim in the namespace is Bound' empty '' 20 'Claims without a volume.' diagnose-storage ctpl '{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}}{{"\n"}}{{end}}{{end}}' persistentvolumeclaims "--namespace=$(tk_value 'VER.keyvault_csi.namespace')"
  tk_wcheck 'No recent warning events in the namespace' empty '' 20 'The latest warnings.' get-namespace-events last 12 ctpl "${TPL_warn_events}" events "--namespace=$(tk_value 'VER.keyvault_csi.namespace')" --field-selector=type=Warning --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
