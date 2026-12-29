#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-authorization-policies.sh - Check a namespace's authorization set-up for the usual mistakes (rules that can never match, missing token validation, no default deny).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : read-only
# Help      : ./check-authorization-policies.sh --help
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-authorization-policies'
TK_PURPOSE='Check a namespace'\''s authorization set-up for the usual mistakes (rules that can never match, missing token validation, no default deny).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-authorization-policies  (version 1.0.0, category 22-istio-security)

PURPOSE
  Check a namespace's authorization set-up for the usual mistakes (rules
  that can never match, missing token validation, no default deny).

SIMPLE EXPLANATION
  An AuthorizationPolicy is like the rule sheet at a staff door: which badge
  may do what in this department. This script inspects the authorization
  policies and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-authorization-policies.sh [OPTIONS]
  Windows       check-authorization-policies.bat [OPTIONS]
  PowerShell    .\check-authorization-policies.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-authorization-policies.sh --namespace demo
    ./check-authorization-policies.sh --namespace demo --output json
  Windows
    check-authorization-policies.bat --namespace demo
    check-authorization-policies.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>
  kubectl get requestauthentications.security.istio.io -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This check reads configuration only. test-authorization-policy sends real
  requests.
  Order of evaluation in Istio: CUSTOM, then DENY, then ALLOW. One matching
  DENY refuses the request whatever ALLOW rules say.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list authorizationpolicies
  get, list requestauthentications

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
  get-authorization-policies, test-authorization-policy, get-mtls-status,
  diagnose-403, generate-authorization-report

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
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_report 'Authorization policy check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_show 'Mutual TLS mode' fn tk_mtls_effective "$(tk_value 'NS')"
  tk_stat 'ALLOW policies' allowPolicies count tpl '{{range .items}}{{if and .spec.rules (eq (or .spec.action "ALLOW") "ALLOW")}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' authorizationpolicies.security.istio.io
  tk_stat 'DENY policies' denyPolicies count tpl '{{range .items}}{{if eq (or .spec.action "ALLOW") "DENY"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' authorizationpolicies.security.istio.io
  tk_stat RequestAuthentications requestAuthentications count kn get requestauthentications.security.istio.io -o name
  tk_wcheck 'A default deny exists (an ALLOW policy without rules)' nonempty '' 20 'Without a default deny, workloads that no ALLOW policy selects accept every request.' create-default-deny-policy tpl '{{range .items}}{{if and (not .spec.rules) (not .spec.selector) (eq (or .spec.action "ALLOW") "ALLOW")}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' authorizationpolicies.security.istio.io
  OPT_USESID="$(tk_get_try tpl '{{range .items}}{{range .spec.rules}}{{range .from}}{{if or .source.principals .source.namespaces}}x{{end}}{{end}}{{end}}{{end}}' authorizationpolicies.security.istio.io)"
  if [ -n "${OPT_USESID}" ]; then
    tk_check 'Mutual TLS is STRICT (rules use workload identities)' match '^STRICT' 8 'Rules name service accounts or namespaces, but the namespace also accepts plain text. A plain-text caller has no identity: it never matches an ALLOW rule, and it slips past DENY rules that are written on identities.' 'enable-mtls-strict get-mtls-status' fn tk_mtls_effective "$(tk_value 'NS')"
  else
    tk_skip 'Mutual TLS is STRICT (rules use workload identities)' 'no rule uses a workload identity'
  fi
  OPT_USESJWT="$(tk_get_try tpl '{{range .items}}{{range .spec.rules}}{{range .from}}{{if .source.requestPrincipals}}x{{end}}{{end}}{{range .when}}x{{end}}{{end}}{{end}}' authorizationpolicies.security.istio.io)"
  if [ -n "${OPT_USESJWT}" ]; then
    tk_check 'Tokens are validated (rules use token identities or claims)' nonempty '' 8 'Rules need a token identity, but no RequestAuthentication exists in this namespace. No request ever has a token identity, so those rules never match and callers get HTTP 403.' create-request-authentication kn get requestauthentications.security.istio.io -o name
  else
    tk_skip 'Tokens are validated (rules use token identities or claims)' 'no rule uses a token'
  fi
  tk_wcheck 'No policy allows everyone (an ALLOW rule without any condition)' empty '' 20 'These ALLOW policies contain an empty rule, which matches every request.' describe-authorization-policy tpl '{{range .items}}{{$n := .metadata.name}}{{if eq (or .spec.action "ALLOW") "ALLOW"}}{{range .spec.rules}}{{if and (not .from) (not .to) (not .when)}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' authorizationpolicies.security.istio.io
  tk_evidence Policies tpl '{{range .items}}{{.metadata.name}}  action={{or .spec.action "ALLOW"}}  workload={{with .spec.selector}}{{range $k, $v := .matchLabels}}{{$v}}{{end}}{{else}}(all){{end}}  rules={{if .spec.rules}}{{len .spec.rules}}{{else}}0{{end}}{{"\n"}}{{end}}' authorizationpolicies.security.istio.io
  tk_endreport
}

tk_run main
