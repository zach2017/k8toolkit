#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-ingress.sh - Diagnose Kubernetes Ingress objects of a namespace - class, backends, address and TLS Secrets.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-ingress.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-ingress'
TK_PURPOSE='Diagnose Kubernetes Ingress objects of a namespace - class, backends, address and TLS Secrets.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-ingress  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose Kubernetes Ingress objects of a namespace - class, backends,
  address and TLS Secrets.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-ingress.sh [OPTIONS]
  Windows       diagnose-ingress.bat [OPTIONS]
  PowerShell    .\diagnose-ingress.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./diagnose-ingress.sh --namespace demo
  Windows
    diagnose-ingress.bat --namespace demo

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get ingresses -o name
  kubectl get ingresses -o go-template=<fields>
  kubectl get services -o go-template=<fields>
  kubectl get secrets -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Compare the evidence lists: every backend service and every TLS Secret an
  Ingress names must appear in the lists below it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list ingresses
  get, list services
  get, list secrets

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
  get-ingress, diagnose-istio-gateway, diagnose-service,
  diagnose-certificate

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

main() {
  tk_report 'Ingress diagnostic report'
  tk_field Namespace "$(tk_value 'NS')"
  tk_check 'The namespace has Ingress objects' nonempty '' 6 'No Ingress in this namespace. This toolkit routes through the Istio gateway instead: see diagnose-istio-gateway.' 'get-ingress diagnose-istio-gateway' kn get ingresses -o name
  tk_stat 'IngressClasses in the cluster' ingressClasses count k get ingressclasses -o name
  tk_check 'Every Ingress names an existing way in (class)' empty '' 8 'Ingress objects without ingressClassName. Unless the cluster has a default IngressClass, no controller picks them up.' get-ingress tpl '{{range .items}}{{if not .spec.ingressClassName}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' ingresses
  tk_wcheck 'Every Ingress got an address' empty '' 20 'No controller has published an address for these: the ingress controller is missing, not ready, or ignores the class.' 'get-ingress get-pods' tpl '{{range .items}}{{if not .status.loadBalancer.ingress}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' ingresses
  tk_evidence 'Backends (ingress: host path -> service:port)' tpl '{{range .items}}{{$n := .metadata.name}}{{range .spec.rules}}{{$h := .host}}{{range .http.paths}}{{$n}}: {{$h}} {{.path}} -> {{.backend.service.name}}:{{with .backend.service.port}}{{with .number}}{{.}}{{end}}{{with .name}}{{.}}{{end}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}' ingresses
  tk_evidence 'Services in the namespace' tpl "${TPL_names}" services
  tk_evidence 'TLS Secrets the Ingresses refer to (ingress: secret)' tpl '{{range .items}}{{$n := .metadata.name}}{{range .spec.tls}}{{$n}}: {{.secretName}}{{"\n"}}{{end}}{{end}}' ingresses
  tk_evidence 'TLS Secrets that exist' tpl '{{range .items}}{{if eq .type "kubernetes.io/tls"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' secrets
  tk_endreport
}

tk_run main
