# =============================================================================
# update-keycloak-realm.ps1 - Change settings of a realm, given as NAME=VALUE pairs.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : CHANGE (modifies resources)
# Help      : .\update-keycloak-realm.ps1 --help   (or update-keycloak-realm.bat /?)
#
# Generated from registry/25-keycloak-realms.yaml by tools/generate.py.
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
  update-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Change settings of a realm, given as NAME=VALUE pairs.

SIMPLE EXPLANATION
  Token lifetimes are a trade-off like the validity of a visitor badge:
  short badges limit the damage when one is stolen, but people must fetch
  new ones more often (the refresh token does that quietly).

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-keycloak-realm.sh --set VALUE [OPTIONS]
  Windows       update-keycloak-realm.bat --set VALUE [OPTIONS]
  PowerShell    .\update-keycloak-realm.ps1 --set VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --set VALUE           Setting to change as NAME=VALUE, for example
                        accessTokenLifespan=300 (repeatable)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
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
    ./update-keycloak-realm.sh --set accessTokenLifespan=300 --set ssoSessionIdleTimeout=1800 --dry-run
    ./update-keycloak-realm.sh --set bruteForceProtected=true --set revokeRefreshToken=true --set refreshTokenMaxReuse=0
  Windows
    update-keycloak-realm.bat --set accessTokenLifespan=300 --set ssoSessionIdleTimeout=1800 --dry-run
    update-keycloak-realm.bat --set bruteForceProtected=true --set revokeRefreshToken=true --set refreshTokenMaxReuse=0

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
  Useful settings: accessTokenLifespan (seconds; 300 is common),
  ssoSessionIdleTimeout, ssoSessionMaxLifespan, revokeRefreshToken=true with
  refreshTokenMaxReuse=0 (a refresh token works once),
  bruteForceProtected=true.
  Only the settings you name are changed. The demonstration chart overwrites
  realm settings only with --update-realm-settings.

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
  describe-keycloak-realm, upgrade-keycloak-realm, get-keycloak-sessions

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
  https://www.keycloak.org/docs/latest/server_admin/#admin-cli
  https://www.keycloak.org/docs/latest/server_admin/#configuring-realms
  https://www.keycloak.org/server/importExport
============================================================
'@
Initialize-Tk @{ Name = 'update-keycloak-realm'; Purpose = 'Change settings of a realm, given as NAME=VALUE pairs.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'set' 'multi' '' 'kv' 1 'Setting to change as NAME=VALUE, for example accessTokenLifespan=300 (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_realm_update = (@'
{
  "%{k}": %{v|q}, #*set
  "realm": %{realm|q}
}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/realm-update.json", $Tpl_realm_update)
    Invoke-TkKcFile @("$(Get-TkVal 'NS')", "$(Get-TkVal 'TMP')/realm-update.json", 'update', "realms/$($Opt['realm'])", '-m', '-f', '-')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Realm $($Opt['realm']) was updated. Show the result with describe-keycloak-realm.")
    }
}

Start-Tk { Invoke-Main }
