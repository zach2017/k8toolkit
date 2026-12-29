#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# configure-sso.sh - Prepare single sign-on for the demonstration applications (Option A) - client secrets, user passwords, realm, and a check.
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : ./configure-sso.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='configure-sso'
TK_PURPOSE='Prepare single sign-on for the demonstration applications (Option A) - client secrets, user passwords, realm, and a check.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  configure-sso  (version 1.0.0, category 31-sso)

PURPOSE
  Prepare single sign-on for the demonstration applications (Option A) -
  client secrets, user passwords, realm, and a check.

SIMPLE EXPLANATION
  Before a school year starts the front office prints the hall passes,
  writes the class lists and tells every teacher which pass to accept. This
  script is that preparation: it creates the secrets the applications share
  with Keycloak, the passwords of the demonstration users, and the realm
  with its roles, groups, clients and users.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-sso.sh [OPTIONS]
  Windows       configure-sso.bat [OPTIONS]
  PowerShell    .\configure-sso.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --start-at VALUE      Begin at this step id
  --stop-after VALUE    Stop after this step id
  --skip VALUE          Comma-separated step ids to skip
  --resume              Skip steps that already completed
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./configure-sso.sh --namespace demo --dry-run
    ./configure-sso.sh --namespace demo
    ./configure-sso.sh --namespace demo --resume
  Windows
    configure-sso.bat --namespace demo --dry-run
    configure-sso.bat --namespace demo
    configure-sso.bat --namespace demo --resume

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  step secret-web: create-keycloak-client-secret --client java-web-client --app-namespace <ns>
  step secret-admin: create-keycloak-client-secret --client java-admin --app-namespace <ns>
  step secret-service: create-keycloak-client-secret --client java-service-client --app-namespace
  <ns>
  step user-passwords: create-keycloak-demo-users-secret
  step realm: install-keycloak-realm --realm <realm>
  step discovery: check-oidc-discovery --namespace <ns> --realm <realm>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Keycloak must be installed and running first (install-postgresql,
  install-keycloak).
  Safe to repeat: existing client secrets and passwords are kept, existing
  realm objects are not overwritten.
  The generated values are stored in Kubernetes Secrets only. Nothing secret
  is printed.
  --resume continues after the last step that worked; --start-at,
  --stop-after and --skip choose steps.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-keycloak, install-keycloak-realm, create-keycloak-client-secret,
  configure-oidc-client, test-sso-login, generate-sso-report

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
  docs/22-Single-Sign-On.md
  https://www.keycloak.org/securing-apps/oidc-layers
  https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html
  https://istio.io/latest/docs/tasks/security/authorization/authz-custom/
  https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview
============================================================
TK_HELP_EOF

tk_begin
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg start-at value '' 'name' 0 'Begin at this step id'
tk_arg stop-after value '' 'name' 0 'Stop after this step id'
tk_arg skip value '' 'str' 0 'Comma-separated step ids to skip'
tk_arg resume flag '' '' 0 'Skip steps that already completed'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_steps_begin configure-sso
  tk_step secret-web 'Client secret for java-web-client' create-keycloak-client-secret --client java-web-client --app-namespace "$(tk_value 'NS')"
  tk_step secret-admin 'Client secret for java-admin' create-keycloak-client-secret --client java-admin --app-namespace "$(tk_value 'NS')"
  tk_step secret-service 'Client secret for java-service-client' create-keycloak-client-secret --client java-service-client --app-namespace "$(tk_value 'NS')"
  tk_step user-passwords 'Passwords of the demonstration users' create-keycloak-demo-users-secret
  tk_step realm 'Realm with roles, groups, clients and users' install-keycloak-realm --realm "${OPT_REALM}"
  tk_step discovery 'Check the addresses Keycloak publishes' check-oidc-discovery --namespace "$(tk_value 'NS')" --realm "${OPT_REALM}"
  tk_steps_end
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Next: deploy the applications (deploy-java-api-server, deploy-java-web-client, deploy-java-admin, deploy-java-service-client), then test-sso-login --namespace $(tk_value 'NS')."
  fi
}

tk_run main
