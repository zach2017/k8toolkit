#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-access-token.sh - Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in).
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : ./get-access-token.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-access-token'
TK_PURPOSE='Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-access-token  (version 1.0.0, category 31-sso)

PURPOSE
  Fetch a token from Keycloak into a private file - for a program (client
  credentials) or for a demonstration user (browser-style sign-in).

SIMPLE EXPLANATION
  This script goes to the front office for you and brings back a hall pass
  in a sealed envelope. It never reads the pass aloud. A program gets its
  pass by showing its own delivery card; a person gets one by signing in.

WHEN TO USE
  - You want to see the current sign-on flows.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-access-token.sh --token-file VALUE [OPTIONS]
  Windows       get-access-token.bat --token-file VALUE [OPTIONS]
  PowerShell    .\get-access-token.ps1 --token-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --token-file VALUE    File to write the token to (created with private
                        permissions)

OPTIONAL ARGUMENTS
  --client VALUE        Client (default: java-service-client; with --user:
                        java-web-client)
  --user VALUE          Demonstration user to sign in (admin, developer,
                        user1, viewer). Without it the client signs in for
                        itself
  --token VALUE         Which token to save (id and refresh only with
                        --user) [default: access]
  --force               Overwrite the file if it exists
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./get-access-token.sh --namespace demo --token-file ./output/service.token
    ./get-access-token.sh --namespace demo --user user1 --token-file ./output/user1.token
    ./get-access-token.sh --namespace demo --user admin --client java-admin --token-file ./output/admin.token --force
  Windows
    get-access-token.bat --namespace demo --token-file .\output/service.token
    get-access-token.bat --namespace demo --user user1 --token-file .\output/user1.token
    get-access-token.bat --namespace demo --user admin --client java-admin --token-file .\output/admin.token --force

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get pod <from-pod> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Passwords and client secrets are read from Kubernetes Secrets and sent on
  standard input; they never appear on a command line, in a log or in the
  output.
  Users are signed in with the Authorization Code flow with PKCE, exactly
  like a browser does. The password grant ('direct access grants') stays
  switched off.
  The token is never printed. Treat the file like a password: whoever has it
  can call the API until it expires (a few minutes).
  The client secret comes from the Secret CLIENT-oidc in the namespace, the
  user password from keycloak-demo-users in Keycloak's namespace.
  The request runs in the test pod (deploy-curl-test-pod); jq (and for
  --user openssl) is needed on this computer for the Bash version.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pod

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
  decode-jwt, test-java-api, test-client-credentials, test-oidc-login,
  deploy-curl-test-pod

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
tk_arg client value '' 'name' 0 'Client (default: java-service-client; with --user: java-web-client)'
tk_arg user value '' 'name' 0 'Demonstration user to sign in (admin, developer, user1, viewer). Without it the client signs in for itself'
tk_arg token value 'access' 'enum:access,id,refresh' 0 'Which token to save (id and refresh only with --user)'
tk_arg token-file value '' 'path' 1 'File to write the token to (created with private permissions)'
tk_arg force flag '' '' 0 'Overwrite the file if it exists'
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  if ! tk_ok kn get pod "${OPT_FROM_POD}" -o name; then
    tk_fail 6 "Test pod ${OPT_FROM_POD} was not found in namespace $(tk_value 'NS'). Create it with deploy-curl-test-pod."
  fi
  if [ -n "${OPT_USER}" ]; then
    [ -z "${OPT_CLIENT}" ] && OPT_CLIENT=java-web-client
    tk_save_to "${OPT_TOKEN_FILE}" fn tk_token_user "${OPT_REALM}" "${OPT_CLIENT}" "$(tk_value 'NS')" "${OPT_USER}" "$(tk_value 'NS')" "${OPT_FROM_POD}" "${OPT_TOKEN}"
  else
    if [ "${OPT_TOKEN}" != access ]; then
      tk_fail 2 'A client that signs in for itself only receives an access token. Use --user for an id or refresh token.'
    fi
    [ -z "${OPT_CLIENT}" ] && OPT_CLIENT=java-service-client
    tk_save_to "${OPT_TOKEN_FILE}" fn tk_token_client "${OPT_REALM}" "${OPT_CLIENT}" "$(tk_value 'NS')" "$(tk_value 'NS')" "${OPT_FROM_POD}"
  fi
  if [ "${OPT_TOKEN}" != refresh ]; then
    tk_show 'Seconds until the token expires' fn tk_jwt_seconds_left "${OPT_TOKEN_FILE}"
  fi
  tk_note "The token is in ${OPT_TOKEN_FILE} (readable only by you). Look inside with decode-jwt --token-file ${OPT_TOKEN_FILE}; use it with test-java-api --token-file ${OPT_TOKEN_FILE}. Delete the file when you are done."
}

tk_run main
