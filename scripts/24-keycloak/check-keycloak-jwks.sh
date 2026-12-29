#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-keycloak-jwks.sh - Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : ./check-keycloak-jwks.sh --help
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-keycloak-jwks'
TK_PURPOSE='Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-keycloak-jwks  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check that a realm publishes its token-signing keys and that workloads
  inside the cluster can download them.

SIMPLE EXPLANATION
  Keycloak signs every token with a private key and publishes the matching
  public key. Anyone who checks tokens - an API, an Istio sidecar -
  downloads that public key first. If the download fails, every token looks
  forged.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-jwks.sh [OPTIONS]
  Windows       check-keycloak-jwks.bat [OPTIONS]
  PowerShell    .\check-keycloak-jwks.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod for the in-cluster download
                        (deploy-curl-test-pod); skipped when it does not
                        exist [default: profile TEST_POD_NAME]
  --from-namespace VALUE
                        Namespace of that test pod [default: profile
                        DEMO_NAMESPACE]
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
    ./check-keycloak-jwks.sh
    ./check-keycloak-jwks.sh --realm demorealm --from-pod tk-mesh-test
  Windows
    check-keycloak-jwks.bat
    check-keycloak-jwks.bat --realm demorealm --from-pod tk-mesh-test

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> --namespace=<from-namespace> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  istiod downloads the keys for RequestAuthentication and is NOT in the
  mesh: with STRICT mutual TLS on Keycloak it needs the exception that
  allow-keycloak-jwks creates.
  Keys rotate. Validators cache them and fetch again when they meet an
  unknown key id (kid).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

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
  check-keycloak-discovery, allow-keycloak-jwks, check-jwks,
  create-request-authentication, diagnose-jwt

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
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod for the in-cluster download (deploy-curl-test-pod); skipped when it does not exist'
tk_arg from-namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of that test pod'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  OPT_URL="http://keycloak.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):8080/realms/${OPT_REALM}/protocol/openid-connect/certs"
  tk_report 'Keycloak signing keys (JWKS)'
  tk_field Realm "${OPT_REALM}"
  tk_field 'In-cluster key address' "${OPT_URL}"
  tk_check 'The realm publishes at least one key' nonempty '' 15 'No signing key: Keycloak cannot issue tokens for this realm.' 'list-keycloak-realms get-keycloak-logs' fn tk_kc "$(tk_value 'NS')" jwks "${OPT_REALM}"
  tk_stat 'Published keys' jwksKeys count fn tk_kc "$(tk_value 'NS')" jwks "${OPT_REALM}"
  if tk_ok k get pod "${OPT_FROM_POD}" "--namespace=${OPT_FROM_NAMESPACE}" -o name; then
    tk_check "A workload in namespace ${OPT_FROM_NAMESPACE} can download the keys" eq 200 11 'The download failed from inside the cluster. 000: mutual TLS or a NetworkPolicy blocks the call; 404: wrong realm; 503: Keycloak has no ready pod.' 'allow-keycloak-jwks get-mtls-status get-network-policies' fn tk_pod_http "${OPT_FROM_NAMESPACE}" "${OPT_FROM_POD}" GET "${OPT_URL}" '' 10
  else
    tk_skip "A workload in namespace ${OPT_FROM_NAMESPACE} can download the keys" "test pod ${OPT_FROM_POD} not found (deploy-curl-test-pod --namespace ${OPT_FROM_NAMESPACE})"
  fi
  tk_endreport
}

tk_run main
