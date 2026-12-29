#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-kiali-status.sh - Show the state of Kiali - pods, Service, sign-in method and the services it reads from.
#
# Category  : 36-kiali (Kiali (service mesh console))
# Operation : read-only
# Help      : ./get-kiali-status.sh --help
#
# Generated from registry/36-kiali.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-kiali-status'
TK_PURPOSE='Show the state of Kiali - pods, Service, sign-in method and the services it reads from.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-kiali-status  (version 1.0.0, category 36-kiali)

PURPOSE
  Show the state of Kiali - pods, Service, sign-in method and the services
  it reads from.

SIMPLE EXPLANATION
  Kiali is like a live floor plan of the store that shows which departments
  are talking to each other. This script reads the current Kiali views and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Kiali views.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-kiali-status.sh [OPTIONS]
  Windows       get-kiali-status.bat [OPTIONS]
  PowerShell    .\get-kiali-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        ISTIO_NAMESPACE)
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
    ./get-kiali-status.sh
    ./get-kiali-status.sh --output json
  Windows
    get-kiali-status.bat
    get-kiali-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get configmaps --selector=app.kubernetes.io/name=kiali -o go-template=<fields>
  kubectl get services --selector=app.kubernetes.io/name=kiali -o name
  kubectl get deployments --selector=app.kubernetes.io/name=kiali -o go-template=<fields>
  kubectl get services --selector=app.kubernetes.io/name=kiali -o go-template=<fields>
  kubectl get services --namespace=<monitoring_namespace> prometheus-operated -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The evidence lines come from Kiali's ConfigMap and contain addresses only,
  no credentials.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list configmaps
  get, list services
  get on the non-resource URL /version
  get, list deployments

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
  install-kiali, configure-kiali, get-kiali-logs, port-forward-kiali,
  get-kiali-login-token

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
  docs/29-Kiali-and-Tracing.md
  https://kiali.io/docs/installation/installation-guide/install-with-helm/
  https://kiali.io/docs/configuration/authentication/token/
  https://kiali.io/docs/configuration/p8s-jaeger-grafana/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:ISTIO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_not_ready <<'TK_BLOCK_EOF' || true
{{if not .items}}no Kiali Deployment found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_not_ready="${TPL_not_ready%$'\n'}"

main() {
  OPT_CFG="$(tk_get_try tpl '{{range .items}}{{with .data}}{{index . "config.yaml"}}{{end}}{{end}}' configmaps --selector=app.kubernetes.io/name=kiali)"
  OPT_SVC="$(tk_get_try kn get services --selector=app.kubernetes.io/name=kiali -o name)"
  tk_report 'Kiali status'
  tk_field Namespace "$(tk_value 'NS')"
  tk_check 'Kiali is installed and every replica is ready' empty '' 15 'Kiali is missing or not ready.' 'install-kiali get-kiali-logs describe-pod' tpl "${TPL_not_ready}" deployments --selector=app.kubernetes.io/name=kiali
  tk_show Image tpl '{{range .items}}{{range .spec.template.spec.containers}}{{.image}} {{end}}{{end}}' deployments --selector=app.kubernetes.io/name=kiali
  tk_show 'Service (name type ports)' tpl '{{range .items}}{{.metadata.name}} {{.spec.type}} {{range .spec.ports}}{{.port}} {{end}}{{end}}' services --selector=app.kubernetes.io/name=kiali
  if [ -n "${OPT_SVC}" ]; then
    tk_check 'Kiali is not exposed outside the cluster by its Service' empty '' 8 'The Kiali Service is of type NodePort or LoadBalancer: the console of your whole mesh is reachable from outside the cluster.' get-service-status tpl '{{range .items}}{{if ne .spec.type "ClusterIP"}}{{.metadata.name}} ({{.spec.type}}){{"\n"}}{{end}}{{end}}' services --selector=app.kubernetes.io/name=kiali
  else
    tk_skip 'Kiali is not exposed outside the cluster by its Service' 'No Kiali Service was found (label app.kubernetes.io/name=kiali), so there is nothing to judge.'
  fi
  if [ -n "${OPT_CFG}" ]; then
    tk_check 'Sign-in is not anonymous' nomatch 'strategy: *"?anonymous' 8 'Kiali lets everybody in without signing in (auth.strategy anonymous).' configure-kiali tpl '{{range .items}}{{with .data}}{{index . "config.yaml"}}{{end}}{{end}}' configmaps --selector=app.kubernetes.io/name=kiali
    tk_evidence 'Sign-in and data sources (from Kiali'\''s configuration)' grep '(strategy:|view_only_mode:|url:|internal_url:)' tpl '{{range .items}}{{with .data}}{{index . "config.yaml"}}{{end}}{{end}}' configmaps --selector=app.kubernetes.io/name=kiali
  else
    tk_skip 'Sign-in is not anonymous' 'Kiali'\''s configuration (ConfigMap with the label app.kubernetes.io/name=kiali, key config.yaml) was not found, so the sign-in method could not be read.'
  fi
  tk_wcheck 'Prometheus is reachable for Kiali (its Service exists)' ok '' 20 'Service prometheus-operated was not found: Kiali'\''s graph stays empty.' 'install-prometheus configure-kiali' k get services "--namespace=$(tk_value 'CFG.MONITORING_NAMESPACE')" prometheus-operated -o name
  tk_endreport
}

tk_run main
