#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# scale-keycloak.sh - Change the number of Keycloak pods.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : CHANGE (modifies resources)
# Help      : ./scale-keycloak.sh --help
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='scale-keycloak'
TK_PURPOSE='Change the number of Keycloak pods.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  scale-keycloak  (version 1.0.0, category 24-keycloak)

PURPOSE
  Change the number of Keycloak pods.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script changes
  how many copies are running.

WHEN TO USE
  - Load went up or down.

USAGE
  Linux/macOS   ./scale-keycloak.sh --replicas VALUE [OPTIONS]
  Windows       scale-keycloak.bat --replicas VALUE [OPTIONS]
  PowerShell    .\scale-keycloak.ps1 --replicas VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --replicas VALUE      Number of Keycloak pods

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./scale-keycloak.sh --replicas 2 --dry-run
    ./scale-keycloak.sh --replicas 2
  Windows
    scale-keycloak.bat --replicas 2 --dry-run
    scale-keycloak.bat --replicas 2

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl scale statefulset/<sts> --replicas=<replicas> (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Replicas find each other through the headless Service (JGroups, port 7800)
  and share sessions in a distributed cache. Check the log for 'ISPN000094:
  Received new cluster view' with the expected number of members.
  Each replica holds database connections: make sure PostgreSQL allows
  enough (get-postgresql-connections).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list statefulsets
  patch statefulset/scale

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
  get-keycloak-pods, get-keycloak-status, get-postgresql-connections,
  restart-keycloak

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
tk_arg replicas value '' 'int' 1 'Number of Keycloak pods'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  OPT_STS="$(tk_get tpl '{{range $i, $e := .items}}{{if eq $i 0}}{{$e.metadata.name}}{{end}}{{end}}' statefulsets --selector=app.kubernetes.io/name=keycloak)" || exit $?
  if [ -z "${OPT_STS}" ]; then
    tk_fail 6 "No Keycloak StatefulSet in namespace $(tk_value 'NS')."
  fi
  if [ "${OPT_REPLICAS}" = 0 ]; then
    tk_confirm 'Scaling Keycloak to 0 stops every sign-in and token refresh until it is scaled up again.'
  fi
  tk_mutate "Scale statefulset/${OPT_STS} to ${OPT_REPLICAS} replica(s)" scale "statefulset/${OPT_STS}" "--replicas=${OPT_REPLICAS}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'The Helm release still records the old number: pass --replicas to install-keycloak (or set replicaCount in your values file) to make it permanent.'
  fi
}

tk_run main
