# =============================================================================
# test-gateway-route.ps1 - Send one HTTPS request through the ingress gateway for a host and path, and report the answer.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : read-only
# Help      : .\test-gateway-route.ps1 --help   (or test-gateway-route.bat /?)
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-gateway-route  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Send one HTTPS request through the ingress gateway for a host and path,
  and report the answer.

SIMPLE EXPLANATION
  Routing rules are like the signs above the aisles: they decide which
  department a customer is sent to. This script runs a controlled experiment
  against the routing rules and reports whether the result matches what is
  expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-gateway-route.sh --host VALUE [OPTIONS]
  Windows       test-gateway-route.bat --host VALUE [OPTIONS]
  PowerShell    .\test-gateway-route.ps1 --host VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --host VALUE          Host name to request, for example app.demo.local

OPTIONAL ARGUMENTS
  --path VALUE          Path to request [default: /]
  --address VALUE       Address of the gateway (default: its load balancer
                        address; use 127.0.0.1 with
                        port-forward-ingress-gateway)
  --port VALUE          HTTPS port at that address (8443 with
                        port-forward-ingress-gateway) [default: 443]
  --cacert VALUE        CA certificate used to verify HTTPS (PEM)
  --expect-status VALUE Fail unless the HTTP status is exactly this
  --max-time VALUE      Seconds to wait for an answer [default: 10]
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
    ./test-gateway-route.sh --host app.demo.local --address 127.0.0.1 --port 8443 --cacert ./certificates/ca.crt
    ./test-gateway-route.sh --host api.demo.local --path /api/hello --cacert ./certificates/ca.crt --expect-status 200
  Windows
    test-gateway-route.bat --host app.demo.local --address 127.0.0.1 --port 8443 --cacert .\certificates/ca.crt
    test-gateway-route.bat --host api.demo.local --path /api/hello --cacert .\certificates/ca.crt --expect-status 200

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl --silent --show-error --output <devnull> --max-time <max-time> --resolve
  <host>:<port>:<address> [--cacert] [<cacert>] --write-out HTTP %{http_code} in %{time_total}s
  https://<host>:<port><path>
  curl --silent --output <devnull> --max-time <max-time> --resolve <host>:<port>:<address>
  [--cacert] [<cacert>] --write-out %{http_code} https://<host>:<port><path>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The request is sent from THIS computer. --resolve makes curl use the given
  address for the host name, so no hosts-file entry is needed for the test.
  Certificate checking is always on. For the demonstration CA pass --cacert;
  there is no option to switch checking off.
  A 302 or 401 is a success for routing: it means the application (or the
  login) answered.

REQUIRED DEPENDENCIES
  curl, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version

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
  check-gateway-routes, check-gateway-backends,
  port-forward-ingress-gateway, get-ingress-gateway-logs, diagnose-404,
  diagnose-503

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
'@
Initialize-Tk @{ Name = 'test-gateway-route'; Purpose = 'Send one HTTPS request through the ingress gateway for a host and path, and report the answer.'; Deps = 'curl kubectl' } $TkHelp
Add-TkArg 'host' 'value' '' 'host' 1 'Host name to request, for example app.demo.local'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request'
Add-TkArg 'address' 'value' '' 'str' 0 'Address of the gateway (default: its load balancer address; use 127.0.0.1 with port-forward-ingress-gateway)'
Add-TkArg 'port' 'value' '443' 'port' 0 'HTTPS port at that address (8443 with port-forward-ingress-gateway)'
Add-TkArg 'cacert' 'value' '' 'file' 0 'CA certificate used to verify HTTPS (PEM)'
Add-TkArg 'expect-status' 'value' '' 'int' 0 'Fail unless the HTTP status is exactly this'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['address']) {
        $Opt['address'] = Get-TkValueTry @('fn', 'tk_gateway_address')
    }
    if (-not $Opt['address']) {
        Invoke-TkFail @('6', 'The gateway Service has no load balancer address. Start port-forward-ingress-gateway in another terminal and pass: --address 127.0.0.1 --port 8443')
    }
    Invoke-TkReport @('Gateway route test')
    Invoke-TkField @('Request', "https://$($Opt['host']):$($Opt['port'])$($Opt['path'])")
    Invoke-TkField @('Sent to', "$($Opt['address']):$($Opt['port'])")
    $a = @("The gateway answers with a valid certificate for $($Opt['host'])", 'ok', '', '12', 'No trusted HTTPS answer. curl exit 60: the certificate is not trusted (pass the demo CA with --cacert). Exit 35: no HTTPS listener for this host (TLS Secret missing?). Exit 7: nothing listens at that address and port.', 'check-gateway-listeners validate-tls-endpoint diagnose-certificate', 'x', 'curl', '--silent', '--show-error', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['host']):$($Opt['port']):$($Opt['address'])")
    if ($Opt['cacert']) { $a += '--cacert' }
    if ($Opt['cacert']) { $a += "$($Opt['cacert'])" }
    $a += '--write-out'
    $a += 'HTTP %{http_code} in %{time_total}s'
    $a += "https://$($Opt['host']):$($Opt['port'])$($Opt['path'])"
    Invoke-TkCheck $a
    $Opt['code'] = Get-TkValueTry @('x', 'curl', '--silent', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['host']):$($Opt['port']):$($Opt['address'])", '--cacert', "$($Opt['cacert'])", '--write-out', '%{http_code}', "https://$($Opt['host']):$($Opt['port'])$($Opt['path'])")
    if ($Opt['code']) {
        $a = @('A route exists for this host and path (status is not 404)', 'ne', '404', '6', 'HTTP 404 from the gateway: no VirtualService matches this host and path.', 'check-gateway-routes diagnose-404', 'x', 'curl', '--silent', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['host']):$($Opt['port']):$($Opt['address'])")
        if ($Opt['cacert']) { $a += '--cacert' }
        if ($Opt['cacert']) { $a += "$($Opt['cacert'])" }
        $a += '--write-out'
        $a += '%{http_code}'
        $a += "https://$($Opt['host']):$($Opt['port'])$($Opt['path'])"
        Invoke-TkCheck $a
        $a = @('The backend answered (status is not 503)', 'ne', '503', '15', 'HTTP 503: the route exists but no healthy backend answered.', 'check-gateway-backends diagnose-503', 'x', 'curl', '--silent', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['host']):$($Opt['port']):$($Opt['address'])")
        if ($Opt['cacert']) { $a += '--cacert' }
        if ($Opt['cacert']) { $a += "$($Opt['cacert'])" }
        $a += '--write-out'
        $a += '%{http_code}'
        $a += "https://$($Opt['host']):$($Opt['port'])$($Opt['path'])"
        Invoke-TkCheck $a
        if ($Opt['expect-status']) {
            $a = @("The status is $($Opt['expect-status'])", 'eq', "$($Opt['expect-status'])", '15', 'The answer has another status than expected.', 'get-ingress-gateway-logs', 'x', 'curl', '--silent', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['host']):$($Opt['port']):$($Opt['address'])")
            if ($Opt['cacert']) { $a += '--cacert' }
            if ($Opt['cacert']) { $a += "$($Opt['cacert'])" }
            $a += '--write-out'
            $a += '%{http_code}'
            $a += "https://$($Opt['host']):$($Opt['port'])$($Opt['path'])"
            Invoke-TkCheck $a
        }
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
