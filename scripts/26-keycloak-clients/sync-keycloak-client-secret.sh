#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# sync-keycloak-client-secret.sh - Tell Keycloak the client secret that is stored in the Kubernetes Secret (repair a mismatch without creating a new value).
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : ./sync-keycloak-client-secret.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='sync-keycloak-client-secret'
TK_PURPOSE='Tell Keycloak the client secret that is stored in the Kubernetes Secret (repair a mismatch without creating a new value).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  sync-keycloak-client-secret  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Tell Keycloak the client secret that is stored in the Kubernetes Secret
  (repair a mismatch without creating a new value).

SIMPLE EXPLANATION
  A Keycloak client is like a department that has registered with the
  identification office so it may ask 'who is this person?'. This script
  works with Keycloak clients.

WHEN TO USE
  - You need to work with Keycloak clients.

USAGE
  Linux/macOS   ./sync-keycloak-client-secret.sh --client VALUE [OPTIONS]
  Windows       sync-keycloak-client-secret.bat --client VALUE [OPTIONS]
  PowerShell    .\sync-keycloak-client-secret.ps1 --client VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --name VALUE          Name of the Secret (default: CLIENT-oidc)
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./sync-keycloak-client-secret.sh --client java-web-client --dry-run
    ./sync-keycloak-client-secret.sh --client java-web-client
  Windows
    sync-keycloak-client-secret.bat --client java-web-client --dry-run
    sync-keycloak-client-secret.bat --client java-web-client

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <name> -o name

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  The client secret is read from the Kubernetes Secret and sent to the pod
  on standard input. It never appears in output, in logs or on a command
  line.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  Use it when sign-in fails with 'invalid_client' or 'unauthorized_client:
  Invalid client or Invalid client credentials' after a restore or a manual
  change.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret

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
  rotate-keycloak-client-secret, create-keycloak-client-secret,
  test-client-credentials, diagnose-keycloak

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
  docs/20-Keycloak-Realm-Configuration.md
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers
  https://datatracker.ietf.org/doc/html/rfc7636
  https://datatracker.ietf.org/doc/html/rfc9700
============================================================
TK_HELP_EOF

tk_begin
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg client value '' 'name' 1 'Client ID'
tk_arg name value '' 'k8sname' 0 'Name of the Secret (default: CLIENT-oidc)'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  [ -z "${OPT_NAME}" ] && OPT_NAME="${OPT_CLIENT}-oidc"
  if ! tk_ok kn get secret "${OPT_NAME}" -o name; then
    tk_fail 6 "Secret ${OPT_NAME} was not found in namespace $(tk_value 'NS'). Create it with create-keycloak-client-secret."
  fi
  tk_kc_secret "$(tk_value 'NS')" '' "$(tk_value 'NS')/${OPT_NAME}" client-secret set-client-secret "${OPT_REALM}" "${OPT_CLIENT}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Keycloak now uses the secret from secret/${OPT_NAME}. Applications already holding the same value need no restart."
  fi
}

tk_run main
