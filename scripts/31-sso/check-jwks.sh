#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-jwks.sh - Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : ./check-jwks.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-jwks'
TK_PURPOSE='Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-jwks  (version 1.0.0, category 31-sso)

PURPOSE
  Check that Keycloak publishes its signing keys and that the applications
  and the mesh fetch them from an address they can reach.

SIMPLE EXPLANATION
  Every pass carries a stamp. To check a stamp you need a picture of the
  real one. The JWKS address is where Keycloak hangs up pictures of its
  stamps (public keys). If an application cannot get there, it cannot tell
  real passes from forged ones and refuses all.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-jwks.sh [OPTIONS]
  Windows       check-jwks.bat [OPTIONS]
  PowerShell    .\check-jwks.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --max-time VALUE      Seconds to wait for an answer [default: 10]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./check-jwks.sh --namespace demo
    ./check-jwks.sh --namespace demo --from-pod tk-mesh-test --output json
  Windows
    check-jwks.bat --namespace demo
    check-jwks.bat --namespace demo --from-pod tk-mesh-test --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get customresourcedefinition requestauthentications.security.istio.io -o name
  kubectl get requestauthentications.security.istio.io -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io --namespace=<kns> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Requests are sent with curl from a test pod inside the cluster
  (deploy-curl-test-pod). With STRICT mutual TLS use a pod with a sidecar:
  deploy-mesh-test-pod and --from-pod tk-mesh-test.
  Public keys are not secret. Keycloak rotates them from time to time;
  applications fetch the new ones by themselves.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod
  get, list customresourcedefinition
  get, list requestauthentications
  get, list peerauthentications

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
  allow-keycloak-jwks, check-keycloak-jwks, check-oidc-discovery,
  diagnose-jwt, diagnose-401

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
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
tk_arg max-time value '10' 'posint' 0 'Seconds to wait for an answer'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  OPT_KNS="$(tk_value 'CFG.KEYCLOAK_NAMESPACE')"
  OPT_KEYS="http://keycloak.${OPT_KNS}.svc.$(tk_value 'DOMAIN'):8080/realms/${OPT_REALM}/protocol/openid-connect/certs"
  tk_report 'Signing key (JWKS) check'
  tk_field 'Key address' "${OPT_KEYS}"
  tk_check 'The realm publishes signing keys' nonempty '' 15 'No keys were returned: nobody can verify tokens.' 'get-keycloak-status check-keycloak-jwks' fn tk_kc "${OPT_KNS}" jwks "${OPT_REALM}"
  tk_evidence 'Key ids' fn tk_kc "${OPT_KNS}" jwks "${OPT_REALM}"
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).' 'deploy-curl-test-pod deploy-mesh-test-pod' tpl '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}' pod "${OPT_FROM_POD}"
  tk_check 'The keys can be downloaded from the application namespace (200)' eq 200 11 "Pods in namespace $(tk_value 'NS') cannot fetch the keys, so the API refuses every token (401). 000 = no connection: a NetworkPolicy, or STRICT mutual TLS on Keycloak while the caller has no sidecar." 'allow-keycloak-jwks check-network-policy diagnose-401' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_KEYS}" '' "${OPT_MAX_TIME}"
  if tk_ok k get customresourcedefinition requestauthentications.security.istio.io -o name; then
    tk_evidence 'Key addresses the mesh uses (RequestAuthentication: jwksUri)' tpl '{{range .items}}{{$n := .metadata.name}}{{range .spec.jwtRules}}{{$n}}: {{or .jwksUri "(discovered from the issuer)"}}{{"\n"}}{{end}}{{end}}' requestauthentications.security.istio.io
    tk_wcheck 'istiod may reach Keycloak'\''s key port (a port-level mutual TLS exception exists)' nonempty '' 20 'istiod has no sidecar. Under STRICT mutual TLS it cannot download the keys from Keycloak, and the sidecars then refuse every token.' 'allow-keycloak-jwks get-peer-authentication' ctpl '{{range .items}}{{if .spec.portLevelMtls}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' peerauthentications.security.istio.io "--namespace=${OPT_KNS}"
  else
    tk_skip Mesh 'Istio is not installed'
  fi
  tk_endreport
}

tk_run main
