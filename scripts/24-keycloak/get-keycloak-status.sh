#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-keycloak-status.sh - Show a one-page status of Keycloak - workload, pods, version, addresses and health.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : ./get-keycloak-status.sh --help
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-keycloak-status'
TK_PURPOSE='Show a one-page status of Keycloak - workload, pods, version, addresses and health.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-keycloak-status  (version 1.0.0, category 24-keycloak)

PURPOSE
  Show a one-page status of Keycloak - workload, pods, version, addresses
  and health.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script reads
  the current Keycloak servers and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current Keycloak servers.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keycloak-status.sh [OPTIONS]
  Windows       get-keycloak-status.bat [OPTIONS]
  PowerShell    .\get-keycloak-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./get-keycloak-status.sh --namespace demo
    ./get-keycloak-status.sh --namespace demo --output json
  Windows
    get-keycloak-status.bat --namespace demo
    get-keycloak-status.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o name
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get pods --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get endpointslices.discovery.k8s.io --selector=kubernetes.io/service-name=keycloak -o
  go-template=<fields>
  kubectl get events -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list statefulsets
  get, list pods
  get, list endpointslices
  get, list events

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
  get-keycloak-pods, get-keycloak-health, get-keycloak-errors,
  check-keycloak-discovery, check-keycloak-database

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_pod_states <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}: {{.status.phase}}{{range .status.containerStatuses}} [{{.name}} ready={{.ready}} restarts={{.restartCount}}{{if .state.waiting}} waiting={{.state.waiting.reason}}{{end}}{{if .state.terminated}} terminated={{.state.terminated.reason}}{{end}}]{{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_pod_states="${TPL_pod_states%$'\n'}"

IFS= read -r -d '' TPL_warn_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_warn_events="${TPL_warn_events%$'\n'}"

main() {
  tk_report 'Keycloak status'
  tk_field Namespace "$(tk_value 'NS')"
  tk_check 'The Keycloak StatefulSet exists' nonempty '' 6 'No StatefulSet with the label app.kubernetes.io/name=keycloak.' install-keycloak kn get statefulsets --selector=app.kubernetes.io/name=keycloak -o name
  tk_check 'Every replica is ready' empty '' 15 'Some Keycloak pods are not ready.' 'get-keycloak-pods get-keycloak-logs get-keycloak-errors' tpl '{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}' statefulsets --selector=app.kubernetes.io/name=keycloak
  tk_show Image tpl '{{range .items}}{{range .spec.template.spec.containers}}{{if eq .name "keycloak"}}{{.image}}{{end}}{{end}}{{end}}' statefulsets --selector=app.kubernetes.io/name=keycloak
  tk_show 'Start mode' tpl '{{range .items}}{{range .spec.template.spec.containers}}{{if eq .name "keycloak"}}{{range .args}}{{.}} {{end}}{{end}}{{end}}{{end}}' statefulsets --selector=app.kubernetes.io/name=keycloak
  tk_show 'Public hostname (KC_HOSTNAME)' tpl '{{range .items}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "KC_HOSTNAME"}}{{.value}}{{end}}{{end}}{{end}}{{end}}' statefulsets --selector=app.kubernetes.io/name=keycloak
  tk_show Pods tpl "${TPL_pod_states}" pods --selector=app.kubernetes.io/name=keycloak
  tk_check 'The Service has ready endpoints' nonempty '' 15 'No ready pod behind the Keycloak Service: every sign-in fails.' 'get-keycloak-service get-keycloak-pods' tpl '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}} {{end}}{{end}}{{end}}{{end}}' endpointslices.discovery.k8s.io --selector=kubernetes.io/service-name=keycloak
  tk_check 'Keycloak reports itself ready (health check inside the pod)' match '"status": *"UP"' 15 'The readiness check did not answer UP. The usual cause is the database connection.' 'get-keycloak-readiness check-keycloak-database get-keycloak-logs' fn tk_kc "$(tk_value 'NS')" health ready
  tk_wcheck 'No warning events' empty '' 20 'There are warning events in the namespace.' get-namespace-events tpl "${TPL_warn_events}" events
  tk_endreport
}

tk_run main
