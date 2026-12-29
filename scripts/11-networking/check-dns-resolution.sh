#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-dns-resolution.sh - Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name).
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : ./check-dns-resolution.sh --help
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-dns-resolution'
TK_PURPOSE='Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-dns-resolution  (version 1.0.0, category 11-networking)

PURPOSE
  Test from inside the cluster that DNS names resolve (all four forms of a
  Service name, or any host name).

SIMPLE EXPLANATION
  DNS is the cluster's phone book. A Service can be looked up under four
  spellings, from a short nickname to the full official name: service,
  service.namespace, service.namespace.svc and
  service.namespace.svc.cluster.local. This script tries each spelling from
  inside the cluster and shows which ones the phone book knows.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-dns-resolution.sh [OPTIONS]
  Windows       check-dns-resolution.bat [OPTIONS]
  PowerShell    .\check-dns-resolution.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Test the four DNS forms of this Service
  --service-namespace VALUE
                        Namespace of the Service (default: the namespace of
                        the test pod)
  --host VALUE          Test this host name instead (default: the API server
                        Service)
  --from-pod VALUE      Test pod to run the check from (create it with
                        deploy-curl-test-pod) [default: profile
                        TEST_POD_NAME]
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
    ./check-dns-resolution.sh --namespace demo --service grocery-api
    ./check-dns-resolution.sh --namespace demo --service keycloak --service-namespace keycloak
    ./check-dns-resolution.sh --namespace demo --host keycloak.demo.local
  Windows
    check-dns-resolution.bat --namespace demo --service grocery-api
    check-dns-resolution.bat --namespace demo --service keycloak --service-namespace keycloak
    check-dns-resolution.bat --namespace demo --host keycloak.demo.local

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>.<service-namespace>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <service>.<service-namespace>.svc
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0
  <service>.<service-namespace>.svc.<domain>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <host>
  kubectl exec <from-pod> -- cat /etc/resolv.conf

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The search line in /etc/resolv.conf shows the real cluster DNS domain. Not
  every cluster uses cluster.local; set CLUSTER_DNS_DOMAIN in your profile
  to match.
  External host names (for example keycloak.demo.local) resolve inside the
  cluster only when cluster DNS knows them.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get pods
  create pods/exec (in the namespace of the test pod)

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
  get-service-dns, check-core-dns, get-cluster-dns-status, diagnose-dns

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
TK_HELP_EOF

tk_begin
tk_arg service value '' 'k8sname' 0 'Test the four DNS forms of this Service'
tk_arg service-namespace value '' 'label' 0 'Namespace of the Service (default: the namespace of the test pod)'
tk_arg host value '' 'host' 0 'Test this host name instead (default: the API server Service)'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to run the check from (create it with deploy-curl-test-pod)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_pod_ready <<'TK_BLOCK_EOF' || true
{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pod_ready="${TPL_pod_ready%$'\n'}"

main() {
  [ -z "${OPT_SERVICE_NAMESPACE}" ] && OPT_SERVICE_NAMESPACE="$(tk_value 'NS')"
  tk_report 'DNS resolution check'
  tk_field From "pod ${OPT_FROM_POD} in namespace $(tk_value 'NS')"
  tk_field 'Cluster DNS domain (from the profile)' "$(tk_value 'DOMAIN')"
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it first with deploy-curl-test-pod (it removes itself after one hour).' 'deploy-curl-test-pod get-pod-status' tpl "${TPL_pod_ready}" pod "${OPT_FROM_POD}"
  if [ -n "${OPT_SERVICE}" ]; then
    if [ "${OPT_SERVICE_NAMESPACE}" = "$(tk_value 'NS')" ]; then
      tk_check "${OPT_SERVICE}  (short name, same namespace only)" ok '' 15 'The short name did not resolve.' 'get-services check-core-dns' px "${OPT_FROM_POD}" sh -c 'getent hosts $0 || nslookup $0' "${OPT_SERVICE}"
    else
      tk_skip "${OPT_SERVICE}  (short name)" 'short names only work inside the Service'\''s own namespace'
    fi
    tk_check "${OPT_SERVICE}.${OPT_SERVICE_NAMESPACE}" ok '' 15 'The name did not resolve.' 'get-services check-core-dns' px "${OPT_FROM_POD}" sh -c 'getent hosts $0 || nslookup $0' "${OPT_SERVICE}.${OPT_SERVICE_NAMESPACE}"
    tk_check "${OPT_SERVICE}.${OPT_SERVICE_NAMESPACE}.svc" ok '' 15 'The name did not resolve.' 'get-services check-core-dns' px "${OPT_FROM_POD}" sh -c 'getent hosts $0 || nslookup $0' "${OPT_SERVICE}.${OPT_SERVICE_NAMESPACE}.svc"
    tk_check "${OPT_SERVICE}.${OPT_SERVICE_NAMESPACE}.svc.$(tk_value 'DOMAIN')" ok '' 15 'The fully qualified name did not resolve. If the other forms work, CLUSTER_DNS_DOMAIN in your profile is probably not the domain this cluster uses.' 'get-cluster-dns-status display-config' px "${OPT_FROM_POD}" sh -c 'getent hosts $0 || nslookup $0' "${OPT_SERVICE}.${OPT_SERVICE_NAMESPACE}.svc.$(tk_value 'DOMAIN')"
  else
    [ -z "${OPT_HOST}" ] && OPT_HOST="kubernetes.default.svc.$(tk_value 'DOMAIN')"
    tk_check "${OPT_HOST}" ok '' 15 'The name did not resolve from inside the cluster.' 'check-core-dns get-cluster-dns-status' px "${OPT_FROM_POD}" sh -c 'getent hosts $0 || nslookup $0' "${OPT_HOST}"
  fi
  tk_evidence 'Resolver settings of the test pod (/etc/resolv.conf)' px "${OPT_FROM_POD}" cat /etc/resolv.conf
  tk_endreport
}

tk_run main
