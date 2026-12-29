# =============================================================================
# update-keycloak-client.ps1 - Change simple settings of a client, given as NAME=VALUE pairs.
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : .\update-keycloak-client.ps1 --help   (or update-keycloak-client.bat /?)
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
  update-keycloak-client  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Change simple settings of a client, given as NAME=VALUE pairs.

SIMPLE EXPLANATION
  A Keycloak client is like a department that has registered with the
  identification office so it may ask 'who is this person?'. This script
  changes existing Keycloak clients.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-keycloak-client.sh --client VALUE --set VALUE [OPTIONS]
  Windows       update-keycloak-client.bat --client VALUE --set VALUE [OPTIONS]
  PowerShell    .\update-keycloak-client.ps1 --client VALUE --set VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --set VALUE           Setting to change as NAME=VALUE, for example
                        enabled=false (repeatable)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --allow-password-grant
                        Permit directAccessGrantsEnabled=true (not
                        recommended)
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
    ./update-keycloak-client.sh --client java-web-client --set enabled=false --dry-run
    ./update-keycloak-client.sh --client java-web-client --set 'description=Demonstration web application'
  Windows
    update-keycloak-client.bat --client java-web-client --set enabled=false --dry-run
    update-keycloak-client.bat --client java-web-client --set 'description=Demonstration web application'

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
  Only simple text, number and true/false settings. Lists (redirect URIs)
  have their own script: configure-keycloak-redirect-uri.
  A client managed by the realm chart is set back to the chart's values by
  the next upgrade-keycloak-realm.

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
  describe-keycloak-client, configure-keycloak-redirect-uri,
  rotate-keycloak-client-secret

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
Initialize-Tk @{ Name = 'update-keycloak-client'; Purpose = 'Change simple settings of a client, given as NAME=VALUE pairs.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'client' 'value' '' 'name' 1 'Client ID'
Add-TkArg 'set' 'multi' '' 'kv' 1 'Setting to change as NAME=VALUE, for example enabled=false (repeatable)'
Add-TkArg 'allow-password-grant' 'flag' '' '' 0 'Permit directAccessGrantsEnabled=true (not recommended)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_client_update = (@'
{
  "%{k}": %{v|q}, #*set
  "clientId": %{client|q}
}
'@) -replace "`r", ''

function Invoke-Main {
    foreach ($i in (Get-TkItems $Opt['set'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if ("$($ik)" -ceq 'secret') {
            Invoke-TkFail @('2', 'Do not set the secret here: it would appear on a command line. Use rotate-keycloak-client-secret or sync-keycloak-client-secret.')
        }
        if (("$($ik)" -ceq 'implicitFlowEnabled') -and ("$($iv)" -ceq 'true')) {
            Invoke-TkFail @('2', 'The implicit flow puts tokens into the browser address bar and is refused by this toolkit.')
        }
        if (("$($ik)" -ceq 'directAccessGrantsEnabled') -and ("$($iv)" -ceq 'true')) {
            if (-not $Opt['allow-password-grant']) {
                Invoke-TkFail @('2', 'directAccessGrantsEnabled=true lets the application collect users'' passwords (deprecated password grant). Pass --allow-password-grant if you really need it for a legacy test.')
            }
            Invoke-TkWarn @("Enabling the password grant for client $($Opt['client']). Applications then handle users' passwords directly.")
        }
    }
    $Opt['cid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", "$($Opt['client'])")
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/client-update.json", $Tpl_client_update)
    Invoke-TkKcFile @("$(Get-TkVal 'NS')", "$(Get-TkVal 'TMP')/client-update.json", 'update', "clients/$($Opt['cid'])", '-r', "$($Opt['realm'])", '-m', '-f', '-')
}

Start-Tk { Invoke-Main }
