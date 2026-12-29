#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# configure-oidc-client.sh - Make one sign-in client ready - its secret in Kubernetes and its redirect address in Keycloak.
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : ./configure-oidc-client.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='configure-oidc-client'
TK_PURPOSE='Make one sign-in client ready - its secret in Kubernetes and its redirect address in Keycloak.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  configure-oidc-client  (version 1.0.0, category 31-sso)

PURPOSE
  Make one sign-in client ready - its secret in Kubernetes and its redirect
  address in Keycloak.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  sets up the sign-on flows so the parts of the platform work together.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-oidc-client.sh [OPTIONS]
  Windows       configure-oidc-client.bat [OPTIONS]
  PowerShell    .\configure-oidc-client.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Client to prepare [default: java-web-client]
  --host VALUE          Public host name of the application (default:
                        APPLICATION_HOST, for java-admin ADMIN_HOST)
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./configure-oidc-client.sh --namespace demo --client java-web-client --dry-run
    ./configure-oidc-client.sh --namespace demo --client java-web-client
    ./configure-oidc-client.sh --namespace demo --client java-admin --host admin.example.com
  Windows
    configure-oidc-client.bat --namespace demo --client java-web-client --dry-run
    configure-oidc-client.bat --namespace demo --client java-web-client
    configure-oidc-client.bat --namespace demo --client java-admin --host admin.example.com

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: create-keycloak-client-secret --client <client> --app-namespace <ns>
  toolkit script: configure-keycloak-redirect-uri --realm <realm> --client <client> --redirect-uri
  https://<host>/login/oauth2/code/keycloak --web-origin https://<host> --root-url https://<host>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The redirect address is exact: no wildcards. Keycloak sends the browser
  only to this address after sign-in.
  An existing client secret is kept. To replace it use
  rotate-keycloak-client-secret.
  Use it when an application moves to another host name.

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
  configure-sso, configure-keycloak-redirect-uri,
  create-keycloak-client-secret, check-oidc-redirect, deploy-java-web-client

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
tk_arg client value 'java-web-client' 'enum:java-web-client,java-admin' 0 'Client to prepare'
tk_arg host value '' 'host' 0 'Public host name of the application (default: APPLICATION_HOST, for java-admin ADMIN_HOST)'
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  if [ -z "${OPT_HOST}" ]; then
    if [ "${OPT_CLIENT}" = java-admin ]; then
      OPT_HOST="$(tk_value 'CFG.ADMIN_HOST')"
    else
      OPT_HOST="$(tk_value 'CFG.APPLICATION_HOST')"
    fi
  fi
  tk_call create-keycloak-client-secret --client "${OPT_CLIENT}" --app-namespace "$(tk_value 'NS')"
  tk_call configure-keycloak-redirect-uri --realm "${OPT_REALM}" --client "${OPT_CLIENT}" --redirect-uri "https://${OPT_HOST}/login/oauth2/code/keycloak" --web-origin "https://${OPT_HOST}" --root-url "https://${OPT_HOST}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Client ${OPT_CLIENT}: redirect address https://${OPT_HOST}/login/oauth2/code/keycloak. Check it with check-oidc-redirect --namespace $(tk_value 'NS') --client ${OPT_CLIENT}."
  fi
}

tk_run main
