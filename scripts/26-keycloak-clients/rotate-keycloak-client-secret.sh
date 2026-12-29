#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# rotate-keycloak-client-secret.sh - Replace a client's secret with a new random value - in the Kubernetes Secrets and in Keycloak together.
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : ./rotate-keycloak-client-secret.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='rotate-keycloak-client-secret'
TK_PURPOSE='Replace a client'\''s secret with a new random value - in the Kubernetes Secrets and in Keycloak together.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  rotate-keycloak-client-secret  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Replace a client's secret with a new random value - in the Kubernetes
  Secrets and in Keycloak together.

SIMPLE EXPLANATION
  Rotating is changing the lock while people are inside: the old key stops
  working at once. Do it in a quiet moment, hand the new key to the
  application (restart) straight away.

WHEN TO USE
  - On a schedule, or after a suspected leak.

USAGE
  Linux/macOS   ./rotate-keycloak-client-secret.sh --client VALUE [OPTIONS]
  Windows       rotate-keycloak-client-secret.bat --client VALUE [OPTIONS]
  PowerShell    .\rotate-keycloak-client-secret.ps1 --client VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --name VALUE          Name of the Secret (default: CLIENT-oidc)
  --app-namespace VALUE Namespace of the application that uses the client
                        [default: profile DEMO_NAMESPACE]
  --generate VALUE      Length of the new secret [default: 48]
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
    ./rotate-keycloak-client-secret.sh --client java-web-client --dry-run
    ./rotate-keycloak-client-secret.sh --client java-web-client --yes
  Windows
    rotate-keycloak-client-secret.bat --client java-web-client --dry-run
    rotate-keycloak-client-secret.bat --client java-web-client --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <name> -o name
  kubectl patch secret <name> --type=merge --patch-file=<tmp>/client-secret.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: From the rotation until the application has restarted,
  the application's sign-ins and token requests fail (invalid_client). Users
  who are already signed in are not affected until their session needs the
  client secret again..
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  The client secret is read from the Kubernetes Secret and sent to the pod
  on standard input. It never appears in output, in logs or on a command
  line.
  Order: Kubernetes Secret first, then Keycloak, then the copy in the
  application namespace. The Kubernetes Secret is the source of truth;
  sync-keycloak-client-secret repairs a half-finished rotation.
  Rotate after a suspected leak, when someone with access leaves, and on a
  schedule.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  patch secret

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
  sync-keycloak-client-secret, create-keycloak-client-secret,
  restart-java-application, test-client-credentials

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
tk_arg app-namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the application that uses the client'
tk_arg generate value '48' 'posint' 0 'Length of the new secret'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  [ -z "${OPT_NAME}" ] && OPT_NAME="${OPT_CLIENT}-oidc"
  OPT_VALUE_FILE=''
  OPT_KEEP_NEWLINE=''
  if ! tk_ok kn get secret "${OPT_NAME}" -o name; then
    tk_fail 6 "Secret ${OPT_NAME} was not found in namespace $(tk_value 'NS'). Create it with create-keycloak-client-secret."
  fi
  if ! tk_ok fn tk_kc "$(tk_value 'NS')" id clients "${OPT_REALM}" "${OPT_CLIENT}"; then
    tk_fail 6 "Client ${OPT_CLIENT} was not found in realm ${OPT_REALM}."
  fi
  tk_confirm "Rotating the secret of client ${OPT_CLIENT}: the application must be restarted afterwards, and until then its sign-ins fail."
  tk_secret_patch_file "$(tk_value 'TMP')/client-secret.json" client-secret
  tk_mutate "Store the NEW client secret in secret/${OPT_NAME} (value hidden)" patch secret "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/client-secret.json"
  tk_kc_secret "$(tk_value 'NS')" '' "$(tk_value 'NS')/${OPT_NAME}" client-secret set-client-secret "${OPT_REALM}" "${OPT_CLIENT}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_secret_copy "${OPT_NAME}" "$(tk_value 'NS')" "${OPT_APP_NAMESPACE}"
    tk_note "Rotated. Restart the application so that it reads the new secret: restart-java-application --namespace ${OPT_APP_NAMESPACE} --name ${OPT_CLIENT}"
    tk_note "If a step above failed halfway, run sync-keycloak-client-secret --client ${OPT_CLIENT}: the Kubernetes Secret is the source of truth."
  fi
}

tk_run main
