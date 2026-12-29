# =============================================================================
# install-keycloak-realm.ps1 - Install the demonstration realm (roles, groups, clients, users, mappers) with the toolkit's Helm chart.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : CHANGE (modifies resources)
# Help      : .\install-keycloak-realm.ps1 --help   (or install-keycloak-realm.bat /?)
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
  install-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Install the demonstration realm (roles, groups, clients, users, mappers)
  with the toolkit's Helm chart.

SIMPLE EXPLANATION
  The realm is the rule book of the ID office: who works here (users), which
  badges exist (roles), which departments (groups) and which applications
  may ask the office for passes (clients). This script hands the office a
  complete rule book and lets a clerk (the Job) copy in whatever is not
  there yet.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-keycloak-realm.sh [OPTIONS]
  Windows       install-keycloak-realm.bat [OPTIONS]
  PowerShell    .\install-keycloak-realm.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --release VALUE       Helm release name [default: keycloak-realm]
  --update-realm-settings
                        Also overwrite realm settings (token lifetimes,
                        login options) that were changed by hand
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
    ./install-keycloak-realm.sh --dry-run
    ./install-keycloak-realm.sh
    ./install-keycloak-realm.sh --profile aks --values ./my-realm-values.yaml --timeout 10m
  Windows
    install-keycloak-realm.bat --dry-run
    install-keycloak-realm.bat
    install-keycloak-realm.bat --profile aks --values .\my-realm-values.yaml --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret keycloak-admin -o name
  kubectl get secret keycloak-demo-users -o name
  kubectl get secret java-web-client-oidc -o name
  helm upgrade --install <release> <root>/helm/keycloak-realm --namespace <ns> [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The Job runs as a Helm hook after install and after upgrade. Helm waits
  for it; when it fails, the release is marked failed and the Job's log says
  why: get-job-logs --namespace NS --job RELEASE-configure.
  Redirect URIs and hosts come from the chart's values-PLATFORM.yaml. For
  your own host names pass a values file; the chart refuses wildcard
  redirect URIs.
  Passwords: the Job sets a user's password only when it CREATES the user.
  Later changes to the Secret do not reset passwords; use
  reset-keycloak-password.
  Client secrets are read from the Secrets NAME-oidc and written to
  Keycloak; Keycloak never invents one.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list secret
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
  create-keycloak-demo-users-secret, create-keycloak-client-secret,
  validate-keycloak-realm, upgrade-keycloak-realm, uninstall-keycloak-realm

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
Initialize-Tk @{ Name = 'install-keycloak-realm'; Purpose = 'Install the demonstration realm (roles, groups, clients, users, mappers) with the toolkit''s Helm chart.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'release' 'value' 'keycloak-realm' 'k8sname' 0 'Helm release name'
Add-TkArg 'update-realm-settings' 'flag' '' '' 0 'Also overwrite realm settings (token lifetimes, login options) that were changed by hand'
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
    if (-not (Test-TkOk @('kn', 'get', 'secret', 'keycloak-admin', '-o', 'name'))) {
        Invoke-TkFail @('6', "Secret keycloak-admin is missing in namespace $(Get-TkVal 'NS'): the configuration Job signs in with it.")
    }
    if (-not (Test-TkOk @('kn', 'get', 'secret', 'keycloak-demo-users', '-o', 'name'))) {
        Invoke-TkFail @('6', "Secret keycloak-demo-users is missing in namespace $(Get-TkVal 'NS'). Run create-keycloak-demo-users-secret first (it generates the demonstration passwords).")
    }
    if (-not (Test-TkOk @('kn', 'get', 'secret', 'java-web-client-oidc', '-o', 'name'))) {
        Invoke-TkFail @('6', "Client Secret java-web-client-oidc is missing in namespace $(Get-TkVal 'NS'). Run create-keycloak-client-secret for java-web-client, java-service-client and java-admin first.")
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
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("The configuration Job has run. Verify: validate-keycloak-realm --realm $($Opt['realm'])")
    }
}

Start-Tk { Invoke-Main }
