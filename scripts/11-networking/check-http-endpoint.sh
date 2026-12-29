#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-http-endpoint.sh - Request an HTTP or HTTPS URL, from this computer or from a test pod, and compare the status code with what you expect.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : ./check-http-endpoint.sh --help
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-http-endpoint'
TK_PURPOSE='Request an HTTP or HTTPS URL, from this computer or from a test pod, and compare the status code with what you expect.'
TK_DEPS='curl kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-http-endpoint  (version 1.0.0, category 11-networking)

PURPOSE
  Request an HTTP or HTTPS URL, from this computer or from a test pod, and
  compare the status code with what you expect.

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script inspects the network paths
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-http-endpoint.sh --url VALUE [OPTIONS]
  Windows       check-http-endpoint.bat --url VALUE [OPTIONS]
  PowerShell    .\check-http-endpoint.ps1 --url VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --url VALUE           Full URL to call

OPTIONAL ARGUMENTS
  --expect-status VALUE Regular expression the status code must match
                        [default: ^[23]]
  --method VALUE        HTTP method [default: GET]
  --header-file VALUE   File with extra request headers, one per line (keeps
                        tokens off the command line)
  --resolve VALUE       Pretend DNS: HOST:PORT:ADDRESS, for example
                        app.demo.local:443:127.0.0.1
  --from-pod VALUE      Run the request inside this test pod instead of on
                        this computer
  --cacert VALUE        CA certificate used to verify HTTPS (PEM)
  --insecure            Skip TLS verification (demonstrations only; a
                        warning is printed)
  --max-time VALUE      Seconds to wait for an answer [default: 10]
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
    ./check-http-endpoint.sh --url https://api.demo.local/api/hello --expect-status 401
    ./check-http-endpoint.sh --url https://app.demo.local/ --resolve app.demo.local:443:127.0.0.1 --cacert ./certificates/ca.crt
    ./check-http-endpoint.sh --namespace demo --from-pod tk-curl-test --url http://grocery-api.demo.svc.cluster.local:8080/actuator/health --expect-status 200
    ./check-http-endpoint.sh --url https://api.demo.local/api/admin --header-file ./secrets/auth-header.txt --expect-status 200
  Windows
    check-http-endpoint.bat --url https://api.demo.local/api/hello --expect-status 401
    check-http-endpoint.bat --url https://app.demo.local/ --resolve app.demo.local:443:127.0.0.1 --cacert .\certificates/ca.crt
    check-http-endpoint.bat --namespace demo --from-pod tk-curl-test --url http://grocery-api.demo.svc.cluster.local:8080/actuator/health --expect-status 200
    check-http-endpoint.bat --url https://api.demo.local/api/admin --header-file .\secrets/auth-header.txt --expect-status 200

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- curl -sS -o /dev/null -m <max-time> -X <method> [--insecure]
  [--resolve] [<resolve>] -w %{http_code} <url>
  curl -sS -o <devnull> -m <max-time> -X <method> [--insecure] [--cacert] [<cacert>]
  [-H@<header-file>] [--resolve] [<resolve>] -w %{http_code} <url>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Put secrets such as 'Authorization: Bearer ...' in a file and pass it with
  --header-file; never type a token on the command line.
  By default the status must start with 2 or 3. For protected endpoints use
  --expect-status 401 or 403 to prove that protection works.
  The response body is discarded and never printed.

REQUIRED DEPENDENCIES
  curl, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): curl, kubectl not found on PATH.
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
  check-https-endpoint, check-service-connectivity, test-java-api,
  test-gateway-route, validate-tls-endpoint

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
tk_arg url value '' 'url' 1 'Full URL to call'
tk_arg expect-status value '^[23]' 'regex' 0 'Regular expression the status code must match'
tk_arg method value 'GET' 'enum:GET,POST,PUT,DELETE,OPTIONS' 0 'HTTP method'
tk_arg header-file value '' 'file' 0 'File with extra request headers, one per line (keeps tokens off the command line)'
tk_arg resolve value '' 'str' 0 'Pretend DNS: HOST:PORT:ADDRESS, for example app.demo.local:443:127.0.0.1'
tk_arg from-pod value '' 'k8sname' 0 'Run the request inside this test pod instead of on this computer'
tk_arg cacert value '' 'file' 0 'CA certificate used to verify HTTPS (PEM)'
tk_arg insecure flag '' '' 0 'Skip TLS verification (demonstrations only; a warning is printed)'
tk_arg max-time value '10' 'posint' 0 'Seconds to wait for an answer'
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
  local a
  tk_report 'HTTP endpoint check'
  tk_field URL "${OPT_URL}"
  tk_field 'Expected status (regular expression)' "${OPT_EXPECT_STATUS}"
  if [ -n "${OPT_INSECURE}" ]; then
    tk_warned 'Certificate verification is switched off (--insecure)' 12 'The server was not authenticated. Use this only for a quick test, never as a setting.' 'check-https-endpoint validate-tls-endpoint'
  fi
  if [ -n "${OPT_FROM_POD}" ]; then
    tk_field 'Requested from' "pod ${OPT_FROM_POD} in namespace $(tk_value 'NS')"
    if [ -n "${OPT_HEADER_FILE}" ] || [ -n "${OPT_CACERT}" ]; then
      tk_fail 2 '--header-file and --cacert are files on this computer; they cannot be used together with --from-pod.'
    fi
    tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it first with deploy-curl-test-pod (it removes itself after one hour).' 'deploy-curl-test-pod get-pod-status' tpl "${TPL_pod_ready}" pod "${OPT_FROM_POD}"
    a=('The endpoint answers with the expected status' match "${OPT_EXPECT_STATUS}" 15 'Either no HTTP answer came back (see the curl message) or the status code is not the expected one.' 'diagnose-401 diagnose-403 diagnose-404 diagnose-503 check-service-connectivity' px "${OPT_FROM_POD}" curl -sS -o /dev/null -m "${OPT_MAX_TIME}" -X "${OPT_METHOD}")
    [ -n "${OPT_INSECURE}" ] && a+=(--insecure)
    [ -n "${OPT_RESOLVE}" ] && a+=(--resolve)
    [ -n "${OPT_RESOLVE}" ] && a+=("${OPT_RESOLVE}")
    a+=(-w)
    a+=('%{http_code}')
    a+=("${OPT_URL}")
    tk_check "${a[@]}"
  else
    tk_field 'Requested from' 'this computer'
    a=('The endpoint answers with the expected status' match "${OPT_EXPECT_STATUS}" 15 'Either no HTTP answer came back (see the curl message) or the status code is not the expected one.' 'diagnose-401 diagnose-403 diagnose-404 diagnose-503 check-gateway-routes' x curl -sS -o "$(tk_value 'DEVNULL')" -m "${OPT_MAX_TIME}" -X "${OPT_METHOD}")
    [ -n "${OPT_INSECURE}" ] && a+=(--insecure)
    [ -n "${OPT_CACERT}" ] && a+=(--cacert)
    [ -n "${OPT_CACERT}" ] && a+=("${OPT_CACERT}")
    [ -n "${OPT_HEADER_FILE}" ] && a+=("-H@${OPT_HEADER_FILE}")
    [ -n "${OPT_RESOLVE}" ] && a+=(--resolve)
    [ -n "${OPT_RESOLVE}" ] && a+=("${OPT_RESOLVE}")
    a+=(-w)
    a+=('%{http_code}')
    a+=("${OPT_URL}")
    tk_check "${a[@]}"
  fi
  tk_endreport
}

tk_run main
