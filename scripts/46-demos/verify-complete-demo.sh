#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# verify-complete-demo.sh - Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.
#
# Category  : 46-demos (Demonstrations)
# Operation : read-only
# Help      : ./verify-complete-demo.sh --help
#
# Generated from registry/46-demos.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='verify-complete-demo'
TK_PURPOSE='Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  verify-complete-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Check the complete demonstration again without changing anything -
  applications, sign-in, roles, mesh security and scaling.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script proves that the
  demonstration steps really work as intended, using evidence instead of
  assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-complete-demo.sh [OPTIONS]
  Windows       verify-complete-demo.bat [OPTIONS]
  PowerShell    .\verify-complete-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --from-pod VALUE      Test pod that sends the requests (tk-curl-test when
                        there is no mesh) [default: tk-mesh-test]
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
    ./verify-complete-demo.sh --namespace demo
    ./verify-complete-demo.sh --namespace demo --from-pod tk-curl-test
  Windows
    verify-complete-demo.bat --namespace demo
    verify-complete-demo.bat --namespace demo --from-pod tk-curl-test

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: check-java-readiness --namespace <ns> --name <_>
  toolkit script: test-java-api --namespace <ns> --from-pod <from-pod>
  toolkit script: test-client-credentials --namespace <ns> --from-pod <from-pod>
  toolkit script: test-sso-login --namespace <ns> --from-pod <from-pod>
  toolkit script: test-role-access --namespace <ns> --from-pod <from-pod>
  kubectl get customresourcedefinition peerauthentications.security.istio.io -o name
  toolkit script: get-mtls-status --namespace <ns>
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  toolkit script: get-scaled-objects --namespace <ns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing is installed, restarted or deleted. The sign-in tests
  create sessions in Keycloak that end by themselves.
  Checks that do not apply (no Istio, no KEDA) are left out.
  Exit code 15 when any check found a problem.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition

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
  run-complete-demo, generate-full-platform-report, generate-sso-report,
  diagnose-namespace, get-deployment-inventory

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
TK_HELP_EOF

tk_begin
tk_arg from-pod value 'tk-mesh-test' 'k8sname' 0 'Test pod that sends the requests (tk-curl-test when there is no mesh)'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  OPT_FAILED=''
  OPT_APPS='java-home java-api-server java-web-client java-admin java-service-client'
  OPT_APPS="$(printf '%s' "$OPT_APPS" | tr ' ' '\n')"
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    tk_say "=== ${_i} ==="
    tk_trycall check-java-readiness --namespace "$(tk_value 'NS')" --name "${_i}"
    if [ "${TK_RC}" != 0 ]; then
      OPT_FAILED="${OPT_FAILED} readiness:$_i"
    fi
  done < <(tk_items "${OPT_APPS}")
  tk_say '=== API ==='
  tk_trycall test-java-api --namespace "$(tk_value 'NS')" --from-pod "${OPT_FROM_POD}"
  if [ "${TK_RC}" != 0 ]; then
    OPT_FAILED="${OPT_FAILED} api"
  fi
  tk_say '=== Sign-in of a program ==='
  tk_trycall test-client-credentials --namespace "$(tk_value 'NS')" --from-pod "${OPT_FROM_POD}"
  if [ "${TK_RC}" != 0 ]; then
    OPT_FAILED="${OPT_FAILED} client-credentials"
  fi
  tk_say '=== Sign-in of a user ==='
  tk_trycall test-sso-login --namespace "$(tk_value 'NS')" --from-pod "${OPT_FROM_POD}"
  if [ "${TK_RC}" != 0 ]; then
    OPT_FAILED="${OPT_FAILED} sign-in"
  fi
  tk_say '=== Role table ==='
  tk_trycall test-role-access --namespace "$(tk_value 'NS')" --from-pod "${OPT_FROM_POD}"
  if [ "${TK_RC}" != 0 ]; then
    OPT_FAILED="${OPT_FAILED} roles"
  fi
  if tk_ok k get customresourcedefinition peerauthentications.security.istio.io -o name; then
    tk_say '=== Mutual TLS ==='
    tk_trycall get-mtls-status --namespace "$(tk_value 'NS')"
    if [ "${TK_RC}" != 0 ]; then
      OPT_FAILED="${OPT_FAILED} mtls"
    fi
  fi
  if tk_ok k get customresourcedefinition scaledobjects.keda.sh -o name; then
    tk_say '=== Autoscaling ==='
    tk_trycall get-scaled-objects --namespace "$(tk_value 'NS')"
    if [ "${TK_RC}" != 0 ]; then
      OPT_FAILED="${OPT_FAILED} keda"
    fi
  fi
  if [ -n "${OPT_FAILED}" ]; then
    tk_fail 15 "Problems were found in:${OPT_FAILED}. Scroll up to the matching section; every failed check names the scripts to look further."
  fi
  tk_note 'Everything that was checked is in order. No resources were changed.'
}

tk_run main
