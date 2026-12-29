# =============================================================================
# check-keycloak-https.ps1 - Check the public HTTPS address of Keycloak from this computer - certificate trust, host name and an answer from the realm.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\check-keycloak-https.ps1 --help   (or check-keycloak-https.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  check-keycloak-https  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check the public HTTPS address of Keycloak from this computer -
  certificate trust, host name and an answer from the realm.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script
  inspects the Keycloak servers and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-https.sh [OPTIONS]
  Windows       check-keycloak-https.bat [OPTIONS]
  PowerShell    .\check-keycloak-https.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --cacert VALUE        CA certificate used to verify HTTPS (PEM)
  --address VALUE       Address of the ingress gateway (default: its load
                        balancer address; 127.0.0.1 with
                        port-forward-ingress-gateway)
  --port VALUE          HTTPS port at that address [default: 443]
  --max-time VALUE      Seconds to wait [default: 10]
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
    ./check-keycloak-https.sh --cacert ./certificates/ca.crt
    ./check-keycloak-https.sh --address 127.0.0.1 --port 8443 --cacert ./certificates/ca.crt
  Windows
    check-keycloak-https.bat --cacert .\certificates/ca.crt
    check-keycloak-https.bat --address 127.0.0.1 --port 8443 --cacert .\certificates/ca.crt

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl --silent --show-error --output <devnull> --max-time <max-time> --resolve
  <host>:<port>:<address> [--cacert] [<cacert>] <url>
  curl --silent --output <devnull> --max-time <max-time> --resolve <host>:<port>:<address>
  [--cacert] [<cacert>] --write-out %{http_code} <url>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Certificate checking is always on; there is no switch to turn it off. Give
  the demonstration CA with --cacert.
  A browser needs the same trust: import ca.crt into the browser or
  operating system, or use a publicly trusted certificate.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  check-keycloak-discovery, check-keycloak-hostname, test-gateway-route,
  validate-tls-endpoint, port-forward-ingress-gateway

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
'@
Initialize-Tk @{ Name = 'check-keycloak-https'; Purpose = 'Check the public HTTPS address of Keycloak from this computer - certificate trust, host name and an answer from the realm.'; Deps = 'curl kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'cacert' 'value' '' 'file' 0 'CA certificate used to verify HTTPS (PEM)'
Add-TkArg 'address' 'value' '' 'str' 0 'Address of the ingress gateway (default: its load balancer address; 127.0.0.1 with port-forward-ingress-gateway)'
Add-TkArg 'port' 'value' '443' 'port' 0 'HTTPS port at that address'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['host'] = "$(Get-TkVal 'CFG.KEYCLOAK_HOST')"
    if (-not $Opt['address']) {
        $Opt['address'] = Get-TkValueTry @('fn', 'tk_gateway_address')
    }
    if (-not $Opt['address']) {
        Invoke-TkFail @('6', 'The gateway has no load balancer address. Start port-forward-ingress-gateway and pass: --address 127.0.0.1 --port 8443')
    }
    $Opt['url'] = "https://$($Opt['host']):$($Opt['port'])/realms/$($Opt['realm'])/.well-known/openid-configuration"
    Invoke-TkReport @('Keycloak HTTPS check')
    Invoke-TkField @('Request', "$($Opt['url'])")
    Invoke-TkField @('Sent to', "$($Opt['address']):$($Opt['port'])")
    $a = @("The certificate is trusted and valid for $($Opt['host'])", 'ok', '', '12', 'No trusted HTTPS connection. curl exit 60: untrusted certificate (pass the demo CA with --cacert); 51: the certificate does not list this host name; 35: no HTTPS listener (TLS Secret missing at the gateway); 7: nothing listens there.', 'check-gateway-listeners validate-tls-endpoint diagnose-certificate', 'x', 'curl', '--silent', '--show-error', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['host']):$($Opt['port']):$($Opt['address'])")
    if ($Opt['cacert']) { $a += '--cacert' }
    if ($Opt['cacert']) { $a += "$($Opt['cacert'])" }
    $a += "$($Opt['url'])"
    Invoke-TkCheck $a
    $a = @('The realm answers with HTTP 200', 'eq', '200', '15', '404: the realm does not exist or no route for the host; 503: Keycloak has no ready pod.', 'check-gateway-routes list-keycloak-realms get-keycloak-status', 'x', 'curl', '--silent', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['host']):$($Opt['port']):$($Opt['address'])")
    if ($Opt['cacert']) { $a += '--cacert' }
    if ($Opt['cacert']) { $a += "$($Opt['cacert'])" }
    $a += '--write-out'
    $a += '%{http_code}'
    $a += "$($Opt['url'])"
    Invoke-TkCheck $a
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
