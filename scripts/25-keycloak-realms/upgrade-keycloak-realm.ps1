# =============================================================================
# upgrade-keycloak-realm.ps1 - Run the realm configuration again after changing its values (adds what is missing, updates managed clients).
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : CHANGE (modifies resources)
# Help      : .\upgrade-keycloak-realm.ps1 --help   (or upgrade-keycloak-realm.bat /?)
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
  upgrade-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Run the realm configuration again after changing its values (adds what is
  missing, updates managed clients).

SIMPLE EXPLANATION
  A realm is like the staff register of one store chain: its own employees,
  its own roles, its own rules. This script moves the Keycloak realms to the
  pinned version with Helm.

WHEN TO USE
  - A newer pinned version or new settings must be rolled out.

USAGE
  Linux/macOS   ./upgrade-keycloak-realm.sh [OPTIONS]
  Windows       upgrade-keycloak-realm.bat [OPTIONS]
  PowerShell    .\upgrade-keycloak-realm.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --release VALUE       Helm release name [default: keycloak-realm]
  --update-realm-settings
                        Also overwrite realm settings that were changed by
                        hand
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./upgrade-keycloak-realm.sh --dry-run
    ./upgrade-keycloak-realm.sh --values ./my-realm-values.yaml
    ./upgrade-keycloak-realm.sh --update-realm-settings --dry-run
  Windows
    upgrade-keycloak-realm.bat --dry-run
    upgrade-keycloak-realm.bat --values .\my-realm-values.yaml
    upgrade-keycloak-realm.bat --update-realm-settings --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<ns>
  helm upgrade --install <release> <root>/helm/keycloak-realm --namespace <ns> [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  What an upgrade does: creates missing roles, groups, clients, mappers and
  users; updates the settings of the clients the chart manages; syncs client
  secrets from the Kubernetes Secrets.
  What it never does: delete anything, reset the password of an existing
  user, touch clients or users the chart does not list.
  Realm-wide settings are only overwritten with --update-realm-settings, so
  that manual tuning survives.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-keycloak-realm, validate-keycloak-realm, get-job-logs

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
Initialize-Tk @{ Name = 'upgrade-keycloak-realm'; Purpose = 'Run the realm configuration again after changing its values (adds what is missing, updates managed clients).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'release' 'value' 'keycloak-realm' 'k8sname' 0 'Helm release name'
Add-TkArg 'update-realm-settings' 'flag' '' '' 0 'Also overwrite realm settings that were changed by hand'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('h', 'status', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')"))) {
        Invoke-TkFail @('6', "Release $($Opt['release']) is not installed in namespace $(Get-TkVal 'NS'). Use install-keycloak-realm.")
    }
    $Opt['pv'] = "$(Get-TkVal 'ROOT')/helm/keycloak-realm/values-$(Get-TkVal 'CFG.PLATFORM').yaml"
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['pv'])"))) {
        $Opt['pv'] = ''
    }
    $Opt['upd'] = 'false'
    if ($Opt['update-realm-settings']) {
        $Opt['upd'] = 'true'
    }
    $a = @("$($Opt['release'])", "$(Get-TkVal 'ROOT')/helm/keycloak-realm", "$(Get-TkVal 'NS')", '')
    if ($Opt['pv']) { $a += "--values=$($Opt['pv'])" }
    $a += "--set=realm.name=$($Opt['realm'])"
    $a += "--set=keycloak.url=http://keycloak.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    $a += "--set=manage.updateRealmSettings=$($Opt['upd'])"
    Invoke-TkHelmInstall $a
}

Start-Tk { Invoke-Main }
