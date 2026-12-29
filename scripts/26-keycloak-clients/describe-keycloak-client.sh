#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# describe-keycloak-client.sh - Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret).
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : read-only
# Help      : ./describe-keycloak-client.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='describe-keycloak-client'
TK_PURPOSE='Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  describe-keycloak-client  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Show one client in detail - flows, redirect URIs, web origins and mappers
  (never the secret).

SIMPLE EXPLANATION
  A Keycloak client is like a department that has registered with the
  identification office so it may ask 'who is this person?'. This script
  prints the full details of one Keycloak client, including recent events,
  so you can read its whole story.

WHEN TO USE
  - A Keycloak client misbehaves and the short list is not enough.
  - You want to see settings and recent events together.

USAGE
  Linux/macOS   ./describe-keycloak-client.sh --client VALUE [OPTIONS]
  Windows       describe-keycloak-client.bat --client VALUE [OPTIONS]
  PowerShell    .\describe-keycloak-client.ps1 --client VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./describe-keycloak-client.sh --client java-web-client
    ./describe-keycloak-client.sh --realm demorealm --client java-api-server
  Windows
    describe-keycloak-client.bat --client java-web-client
    describe-keycloak-client.bat --realm demorealm --client java-api-server

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  The secret field is not requested. To check that Keycloak and the
  application agree on the secret, run test-client-credentials (for service
  clients) or sign in.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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

RELATED SCRIPTS
  list-keycloak-clients, update-keycloak-client,
  configure-keycloak-redirect-uri, create-keycloak-protocol-mapper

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
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  OPT_CID="$(tk_get fn tk_kc "$(tk_value 'NS')" id clients "${OPT_REALM}" "${OPT_CLIENT}")" || exit $?
  tk_print fn tk_kc "$(tk_value 'NS')" get "clients/${OPT_CID}" -r "${OPT_REALM}" --fields 'clientId,name,enabled,publicClient,bearerOnly,standardFlowEnabled,implicitFlowEnabled,directAccessGrantsEnabled,serviceAccountsEnabled,rootUrl,redirectUris,webOrigins,attributes,defaultClientScopes,optionalClientScopes'
  tk_note ''
  tk_note 'Protocol mappers:'
  tk_print fn tk_kc_table "$(tk_value 'NS')" 'name,protocolMapper' "clients/${OPT_CID}/protocol-mappers/models" -r "${OPT_REALM}"
}

tk_run main
