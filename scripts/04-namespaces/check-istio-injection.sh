#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-istio-injection.sh - Check whether a namespace is labelled for Istio injection and which pods really have a sidecar.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : read-only
# Help      : ./check-istio-injection.sh --help
#
# Generated from registry/04-namespaces.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-istio-injection'
TK_PURPOSE='Check whether a namespace is labelled for Istio injection and which pods really have a sidecar.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-istio-injection  (version 1.0.0, category 04-namespaces)

PURPOSE
  Check whether a namespace is labelled for Istio injection and which pods
  really have a sidecar.

SIMPLE EXPLANATION
  A sidecar is like a personal assistant standing next to each employee:
  every message goes through the assistant, who checks badges and keeps
  notes. This script inspects the sidecar proxies and tells you PASS or FAIL
  for each thing it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-istio-injection.sh [OPTIONS]
  Windows       check-istio-injection.bat [OPTIONS]
  PowerShell    .\check-istio-injection.ps1 [OPTIONS]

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
    ./check-istio-injection.sh --namespace demo
    ./check-istio-injection.sh --namespace demo --output json
  Windows
    check-istio-injection.bat --namespace demo
    check-istio-injection.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get pods --field-selector=status.phase=Running -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespace
  get, list pods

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
  enable-istio-injection, verify-sidecars, check-sidecar-injection,
  get-istio-proxies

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/
  https://kubernetes.io/docs/concepts/policy/resource-quotas/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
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

IFS= read -r -d '' TPL_inj_pods <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{$has := "no sidecar"}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = "sidecar"}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = "sidecar (native)"}}{{end}}{{end}}{{$n}}: {{$has}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_inj_pods="${TPL_inj_pods%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Istio injection check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_show 'istio-injection label' ctpl '{{with .metadata.labels}}{{or (index . "istio-injection") "(not set)"}}{{end}}' namespace "$(tk_value 'NS')"
  tk_show 'istio.io/rev label' ctpl '{{with .metadata.labels}}{{or (index . "istio.io/rev") "(not set)"}}{{end}}' namespace "$(tk_value 'NS')"
  tk_wcheck 'The namespace is labelled for injection' nonempty '' 15 'Neither istio-injection=enabled nor istio.io/rev is set, so new pods get no sidecar (unless a pod-level label asks for it).' enable-istio-injection ctpl '{{with .metadata.labels}}{{if eq (printf "%v" (index . "istio-injection")) "enabled"}}enabled{{end}}{{with index . "istio.io/rev"}}{{.}}{{end}}{{end}}' namespace "$(tk_value 'NS')"
  tk_show Istio fn tk_component_state istio
  tk_evidence 'Pods and whether they have a sidecar' tpl "${TPL_inj_pods}" pods
  tk_wcheck 'Every running pod has a sidecar' nomatch 'no sidecar' 15 'Pods started before the label was set (or opted out) have no sidecar. Restart them to inject it.' 'restart-injected-deployment verify-sidecars' tpl "${TPL_inj_pods}" pods --field-selector=status.phase=Running
  tk_endreport
}

tk_run main
