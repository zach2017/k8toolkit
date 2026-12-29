# =============================================================================
# port-forward-keycloak.ps1 - Forward a local port to Keycloak's HTTP port for a quick look without the gateway (not for signing in).
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : local (no cluster change)
# Help      : .\port-forward-keycloak.ps1 --help   (or port-forward-keycloak.bat /?)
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
  port-forward-keycloak  (version 1.0.0, category 24-keycloak)

PURPOSE
  Forward a local port to Keycloak's HTTP port for a quick look without the
  gateway (not for signing in).

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script opens a
  temporary tunnel from this computer to something inside the cluster.

WHEN TO USE
  - You need to reach an internal port without exposing it.

USAGE
  Linux/macOS   ./port-forward-keycloak.sh [OPTIONS]
  Windows       port-forward-keycloak.bat [OPTIONS]
  PowerShell    .\port-forward-keycloak.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --local-port VALUE    Port on this computer [default: 8080]
  --address VALUE       Local address to listen on [default: 127.0.0.1]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./port-forward-keycloak.sh
    ./port-forward-keycloak.sh --local-port 9080
  Windows
    port-forward-keycloak.bat
    port-forward-keycloak.bat --local-port 9080

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl port-forward --namespace=<ns> --address=<address> service/keycloak <local-port>:8080

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  For a complete local sign-in through localhost, install with a values file
  that sets mode: development and hostname.url: https://localhost:8443 (see
  docs/19-Keycloak-Installation.md) and forward port 8443 instead.
  A port-forward bypasses the gateway and the sidecar's inbound policies;
  use it for diagnosis only.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  create pods/portforward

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
  port-forward-ingress-gateway, check-keycloak-discovery,
  get-keycloak-service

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
Initialize-Tk @{ Name = 'port-forward-keycloak'; Purpose = 'Forward a local port to Keycloak''s HTTP port for a quick look without the gateway (not for signing in).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'local-port' 'value' '8080' 'port' 0 'Port on this computer'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Local address to listen on'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['address'])" -ceq '0.0.0.0') {
        Invoke-TkWarn @('Listening on 0.0.0.0 opens Keycloak''s HTTP port to every computer on your network, without TLS.')
    }
    Invoke-TkNote @("Forwarding http://localhost:$($Opt['local-port']) to service/keycloak:8080 in namespace $(Get-TkVal 'NS'). Stop with Ctrl+C.")
    Invoke-TkNote @('Limits: Keycloak still announces its public hostname, so sign-in pages redirect away from localhost, and cookies need HTTPS.')
    Invoke-TkNote @("Useful for: http://localhost:$($Opt['local-port'])/realms/$(Get-TkVal 'CFG.KEYCLOAK_REALM')/.well-known/openid-configuration")
    Invoke-TkKstream @('port-forward', "--namespace=$(Get-TkVal 'NS')", "--address=$($Opt['address'])", 'service/keycloak', "$($Opt['local-port']):8080")
}

Start-Tk { Invoke-Main } -Direct
