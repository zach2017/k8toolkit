#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# allow-keycloak-jwks.sh - Let istiod download Keycloak's token-signing keys by accepting plain HTTP on Keycloak's port 8080 (a documented exception to STRICT mutual TLS).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : ./allow-keycloak-jwks.sh --help
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='allow-keycloak-jwks'
TK_PURPOSE='Let istiod download Keycloak'\''s token-signing keys by accepting plain HTTP on Keycloak'\''s port 8080 (a documented exception to STRICT mutual TLS).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  allow-keycloak-jwks  (version 1.0.0, category 22-istio-security)

PURPOSE
  Let istiod download Keycloak's token-signing keys by accepting plain HTTP
  on Keycloak's port 8080 (a documented exception to STRICT mutual TLS).

SIMPLE EXPLANATION
  istiod is the head office that must look up Keycloak's public keys to
  check tokens. It has no sidecar, so it cannot show a mesh badge. This
  script tells Keycloak's door: on this one port, also talk to callers
  without a badge.

WHEN TO USE
  - A legitimate caller is being refused.

USAGE
  Linux/macOS   ./allow-keycloak-jwks.sh [OPTIONS]
  Windows       allow-keycloak-jwks.bat [OPTIONS]
  PowerShell    .\allow-keycloak-jwks.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the PeerAuthentication [default:
                        keycloak-jwks]
  --port VALUE          Keycloak's HTTP port [default: 8080]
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
    ./allow-keycloak-jwks.sh --dry-run
    ./allow-keycloak-jwks.sh
  Windows
    allow-keycloak-jwks.bat --dry-run
    allow-keycloak-jwks.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: PeerAuthentication>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Why it is needed: RequestAuthentication makes istiod fetch the keys from
  jwksUri. istiod is not part of the mesh, so a STRICT Keycloak port would
  refuse it and every token would fail with 'Jwks doesn't have key to match
  kid'.
  What it exposes: the key address serves PUBLIC keys only, but the whole
  port (including the login pages) accepts plain text from inside the
  cluster. Limit who can reach it with a NetworkPolicy (helm/keycloak
  networkPolicy.enabled).
  Alternative without the exception: give istiod a jwksUri that goes through
  the public HTTPS address and make istiod trust that certificate.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch peerauthentication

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
  create-request-authentication, check-jwks, get-peer-authentication,
  diagnose-jwt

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
  docs/17-Istio-Security.md
  https://istio.io/latest/docs/concepts/security/
  https://istio.io/latest/docs/reference/config/security/request_authentication/
  https://istio.io/latest/docs/reference/config/security/authorization-policy/
  https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'keycloak-jwks' 'k8sname' 0 'Name of the PeerAuthentication'
tk_arg port value '8080' 'port' 0 'Keycloak'\''s HTTP port'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_pa_jwks <<'TK_BLOCK_EOF' || true
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    matchLabels:
      app.kubernetes.io/name: keycloak
  portLevelMtls:
    %{port|q}:
      mode: PERMISSIVE
TK_BLOCK_EOF
TPL_pa_jwks="${TPL_pa_jwks%$'\n'}"

main() {
  tk_apply "${TPL_pa_jwks}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Keycloak's port ${OPT_PORT} now accepts both mutual TLS and plain text. Everything else in namespace $(tk_value 'NS') keeps its mode."
  fi
}

tk_run main
