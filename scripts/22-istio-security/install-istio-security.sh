#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-istio-security.sh - Install the demonstration's security policies with the toolkit's Helm chart, one stage at a time.
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : ./install-istio-security.sh --help
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-istio-security'
TK_PURPOSE='Install the demonstration'\''s security policies with the toolkit'\''s Helm chart, one stage at a time.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  install-istio-security  (version 1.0.0, category 22-istio-security)

PURPOSE
  Install the demonstration's security policies with the toolkit's Helm
  chart, one stage at a time.

SIMPLE EXPLANATION
  Security is switched on like the locks of a new store: first the staff
  entrance checks badges (mutual TLS), then hall passes are checked
  (tokens), then each door gets its own list of who may enter
  (authorization), and only at the very end is every unlisted door locked
  (default deny).

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-istio-security.sh [OPTIONS]
  Windows       install-istio-security.bat [OPTIONS]
  PowerShell    .\install-istio-security.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --stage VALUE         How far to go: each stage includes the ones before
                        it [default: mtls]
  --release VALUE       Helm release name [default: istio-security]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./install-istio-security.sh --namespace demo --dry-run
    ./install-istio-security.sh --namespace demo
    ./install-istio-security.sh --namespace demo --stage jwt
    ./install-istio-security.sh --namespace demo --stage authorization
    ./install-istio-security.sh --namespace demo --stage default-deny --yes
  Windows
    install-istio-security.bat --namespace demo --dry-run
    install-istio-security.bat --namespace demo
    install-istio-security.bat --namespace demo --stage jwt
    install-istio-security.bat --namespace demo --stage authorization
    install-istio-security.bat --namespace demo --stage default-deny --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm upgrade --install <release> <root>/helm/istio-security --namespace <ns> [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stages: mtls (PeerAuthentication STRICT), jwt (+ RequestAuthentication for
  java-api-server), authorization (+ ALLOW rules for the demonstration
  applications), default-deny (+ refuse everything else).
  The issuer and the Keycloak key address come from your profile. The
  chart's default rules name the service accounts of the namespace 'demo';
  for another namespace pass your own values file.
  Running a LOWER stage again switches the later stages off again - that is
  the way to roll back.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  verify-mtls, test-jwt-authentication, test-authorization-policy,
  check-authorization-policies, allow-keycloak-jwks,
  uninstall-istio-security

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
tk_arg stage value 'mtls' 'enum:mtls,jwt,authorization,default-deny' 0 'How far to go: each stage includes the ones before it'
tk_arg release value 'istio-security' 'k8sname' 0 'Helm release name'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_security_values <<'TK_BLOCK_EOF' || true
mtls:
  mode: %{CFG.MTLS_MODE}
jwt:
  issuer: https://%{CFG.KEYCLOAK_HOST}/realms/%{CFG.KEYCLOAK_REALM}
  jwksUri: http://keycloak.%{CFG.KEYCLOAK_NAMESPACE}.svc.%{DOMAIN}:8080/realms/%{CFG.KEYCLOAK_REALM}/protocol/openid-connect/certs
TK_BLOCK_EOF
TPL_security_values="${TPL_security_values%$'\n'}"

main() {
  local _i _k _v
  OPT_S_JWT=false
  OPT_S_AUTHZ=false
  OPT_S_DENY=false
  if [ "${OPT_STAGE}" = jwt ]; then
    OPT_S_JWT=true
  fi
  if [ "${OPT_STAGE}" = authorization ]; then
    OPT_S_JWT=true
    OPT_S_AUTHZ=true
  fi
  if [ "${OPT_STAGE}" = default-deny ]; then
    OPT_S_JWT=true
    OPT_S_AUTHZ=true
    OPT_S_DENY=true
    tk_confirm "Stage default-deny refuses EVERY request in namespace $(tk_value 'NS') that no ALLOW policy permits. Run test-authorization-policy for each application first."
  fi
  tk_render_to "$(tk_value 'TMP')/security.yaml" "${TPL_security_values}"
  tk_helm_install "${OPT_RELEASE}" "$(tk_value 'ROOT')/helm/istio-security" "$(tk_value 'NS')" '' "--values=$(tk_value 'TMP')/security.yaml" --set=stages.mtls=true "--set=stages.jwt=${OPT_S_JWT}" "--set=stages.authorization=${OPT_S_AUTHZ}" "--set=stages.defaultDeny=${OPT_S_DENY}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Stage '${OPT_STAGE}' is installed. Verify it before the next stage:"
    tk_note "  mtls          -> verify-mtls --namespace $(tk_value 'NS')"
    tk_note "  jwt           -> test-jwt-authentication --namespace $(tk_value 'NS') --service java-api-server"
    tk_note '  authorization -> test-authorization-policy, check-authorization-policies'
  fi
}

tk_run main
