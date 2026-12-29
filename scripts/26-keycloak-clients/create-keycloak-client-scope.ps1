# =============================================================================
# create-keycloak-client-scope.ps1 - Create a client scope - a named bundle of claims that clients can request.
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : .\create-keycloak-client-scope.ps1 --help   (or create-keycloak-client-scope.bat /?)
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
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
  create-keycloak-client-scope  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Create a client scope - a named bundle of claims that clients can request.

SIMPLE EXPLANATION
  A scope is a tick box on the pass application: 'may I also have the
  reading-room stamp?'. The application asks for scopes, Keycloak decides
  which ones it grants, and the API checks which ones the token carries.

WHEN TO USE
  - You need a new Keycloak client.

USAGE
  Linux/macOS   ./create-keycloak-client-scope.sh --scope VALUE [OPTIONS]
  Windows       create-keycloak-client-scope.bat --scope VALUE [OPTIONS]
  PowerShell    .\create-keycloak-client-scope.ps1 --scope VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --scope VALUE         Name of the scope

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --description VALUE   What the scope adds to tokens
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
    ./create-keycloak-client-scope.sh --scope orders.read --description 'Read access to orders' --dry-run
    ./create-keycloak-client-scope.sh --scope orders.read --description 'Read access to orders'
  Windows
    create-keycloak-client-scope.bat --scope orders.read --description 'Read access to orders' --dry-run
    create-keycloak-client-scope.bat --scope orders.read --description 'Read access to orders'

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  The new scope is not attached to any client yet: add it as a default or
  optional scope of a client in the administration console, or in your realm
  values file.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-keycloak-protocol-mapper, describe-keycloak-client,
  configure-keycloak-audience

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
  docs/20-Keycloak-Realm-Configuration.md
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers
  https://datatracker.ietf.org/doc/html/rfc7636
  https://datatracker.ietf.org/doc/html/rfc9700
============================================================
'@
Initialize-Tk @{ Name = 'create-keycloak-client-scope'; Purpose = 'Create a client scope - a named bundle of claims that clients can request.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'scope' 'value' '' 'name' 1 'Name of the scope'
Add-TkArg 'description' 'value' '' 'str' 0 'What the scope adds to tokens'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'client-scopes', "$($Opt['realm'])", "$($Opt['scope'])"))) {
        Invoke-TkNote @("Client scope $($Opt['scope']) already exists in realm $($Opt['realm']). Nothing was changed.")
    } else {
        if ($Opt['description']) {
            Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'create', 'client-scopes', '-r', "$($Opt['realm'])", '-s', "name=$($Opt['scope'])", '-s', 'protocol=openid-connect', '-s', "description=$($Opt['description'])")
        } else {
            Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'create', 'client-scopes', '-r', "$($Opt['realm'])", '-s', "name=$($Opt['scope'])", '-s', 'protocol=openid-connect')
        }
    }
}

Start-Tk { Invoke-Main }
