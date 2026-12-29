#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-default-deny-policy.sh - Last stage: refuse every request in the namespace that no ALLOW policy permits.
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : ./create-default-deny-policy.sh --help
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-default-deny-policy'
TK_PURPOSE='Last stage: refuse every request in the namespace that no ALLOW policy permits.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-default-deny-policy  (version 1.0.0, category 22-istio-security)

PURPOSE
  Last stage: refuse every request in the namespace that no ALLOW policy
  permits.

SIMPLE EXPLANATION
  Default deny turns 'everyone may enter unless a rule says no' into 'nobody
  may enter unless a rule says yes'. It is the last lock you close, after
  you have checked that every person who needs a key has one.

WHEN TO USE
  - You need a new authorization policy.

USAGE
  Linux/macOS   ./create-default-deny-policy.sh [OPTIONS]
  Windows       create-default-deny-policy.bat [OPTIONS]
  PowerShell    .\create-default-deny-policy.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the policy [default: default-deny]
  --force               Create it even though the namespace has no ALLOW
                        policy yet (everything will be refused)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./create-default-deny-policy.sh --namespace demo --dry-run
    ./create-default-deny-policy.sh --namespace demo --yes
  Windows
    create-default-deny-policy.bat --namespace demo --dry-run
    create-default-deny-policy.bat --namespace demo --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>
  kubectl apply -f <generated manifest: AuthorizationPolicy>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The policy is an ALLOW policy with no rules (spec: {}): it matches
  nothing, so nothing is allowed by it, and with at least one ALLOW policy
  in force everything unmatched is refused.
  The script refuses to run when the namespace has no ALLOW rule yet (staged
  roll-out). Kubelet health probes are not affected: Istio rewrites them to
  bypass the policy check.
  Remember Prometheus: metrics scraping through port 15020 is not subject to
  these policies; direct scrapes of application ports are.
  Test before and after: test-authorization-policy sends a request and
  compares the status code with what you expect.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list authorizationpolicies
  get, create, patch authorizationpolicy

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
  check-authorization-policies, test-authorization-policy,
  allow-service-account, allow-namespace, delete-authorization-policy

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
tk_arg name value 'default-deny' 'k8sname' 0 'Name of the policy'
tk_arg force flag '' '' 0 'Create it even though the namespace has no ALLOW policy yet (everything will be refused)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_ap_deny_all <<'TK_BLOCK_EOF' || true
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec: {}
TK_BLOCK_EOF
TPL_ap_deny_all="${TPL_ap_deny_all%$'\n'}"

main() {
  tk_guard_namespace "$(tk_value 'NS')"
  OPT_ALLOWS="$(tk_get_try tpl '{{range .items}}{{if and .spec.rules (ne (or .spec.action "ALLOW") "DENY")}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' authorizationpolicies.security.istio.io)"
  if [ -z "${OPT_ALLOWS}" ]; then
    if [ -z "${OPT_FORCE}" ]; then
      tk_fail 17 "Namespace $(tk_value 'NS') has no ALLOW policy. A default deny now would refuse EVERY request, including the ingress gateway's and health checks from other workloads. Create and test ALLOW rules first (allow-service-account, allow-namespace, ...), or pass --force."
    fi
    tk_warn "No ALLOW policy exists: every request to workloads in $(tk_value 'NS') will be refused."
  fi
  tk_confirm "About to refuse every request in namespace $(tk_value 'NS') that no ALLOW policy permits (HTTP 403 'RBAC: access denied')."
  tk_apply "${TPL_ap_deny_all}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Default deny is active. Verify at once: test-authorization-policy for each application, check-authorization-policies --namespace $(tk_value 'NS')."
    tk_note "To undo: delete-authorization-policy --namespace $(tk_value 'NS') --name ${OPT_NAME}"
  fi
}

tk_run main
