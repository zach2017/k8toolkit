# =============================================================================
# upgrade-keycloak.ps1 - Upgrade Keycloak to the pinned (or given) chart and image version, keeping the settings in use.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : CHANGE (modifies resources)
# Help      : .\upgrade-keycloak.ps1 --help   (or upgrade-keycloak.bat /?)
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
  upgrade-keycloak  (version 1.0.0, category 24-keycloak)

PURPOSE
  Upgrade Keycloak to the pinned (or given) chart and image version, keeping
  the settings in use.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script moves
  the Keycloak servers to the pinned version with Helm.

WHEN TO USE
  - A newer pinned version or new settings must be rolled out.

USAGE
  Linux/macOS   ./upgrade-keycloak.sh [OPTIONS]
  Windows       upgrade-keycloak.bat [OPTIONS]
  PowerShell    .\upgrade-keycloak.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --host VALUE          Public host name of Keycloak [default: profile
                        KEYCLOAK_HOST]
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
    ./upgrade-keycloak.sh --dry-run
    ./upgrade-keycloak.sh --timeout 15m
  Windows
    upgrade-keycloak.bat --dry-run
    upgrade-keycloak.bat --timeout 15m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<ns>
  helm upgrade --install <pinned keycloak chart from config/versions.yaml> --wait [--values=<pv>]
  --reuse-values --set=hostname.url=https://<host>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: With one replica Keycloak is away while the pod
  restarts and migrates the database (minutes). Signed-in users keep their
  application sessions; new sign-ins wait..
  Administrator permissions: not required.
  Upgrade ONE major version at a time and read the Keycloak upgrading guide
  for that version first.
  With several replicas, stop at one replica (scale-keycloak --replicas 1)
  before a major upgrade: old and new versions must not share a cache.
  Rolling back the Helm release does not roll back the database. Restore the
  backup instead (restore-keycloak).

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
  backup-keycloak, get-keycloak-version, get-keycloak-status,
  get-keycloak-errors, restore-keycloak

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
Initialize-Tk @{ Name = 'upgrade-keycloak'; Purpose = 'Upgrade Keycloak to the pinned (or given) chart and image version, keeping the settings in use.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'host' 'value' '@CFG:KEYCLOAK_HOST' 'host' 0 'Public host name of Keycloak'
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
    if (-not (Test-TkOk @('h', 'status', "$(Get-TkVal 'VER.keycloak.release')", "--namespace=$(Get-TkVal 'NS')"))) {
        Invoke-TkFail @('6', "Keycloak is not installed in namespace $(Get-TkVal 'NS'). Use install-keycloak.")
    }
    Invoke-TkWarn @('Keycloak changes its database tables during an upgrade and cannot go back by itself. Take a backup first: backup-keycloak.')
    $Opt['pv'] = "$(Get-TkVal 'ROOT')/helm/keycloak/values-$(Get-TkVal 'CFG.PLATFORM').yaml"
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['pv'])"))) {
        $Opt['pv'] = ''
    }
    $a = @('keycloak')
    if ($Opt['pv']) { $a += "--values=$($Opt['pv'])" }
    $a += '--reuse-values'
    $a += "--set=hostname.url=https://$($Opt['host'])"
    Invoke-TkHelmComponent $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: get-keycloak-status and get-keycloak-errors. The first start after an upgrade runs the database migration and takes longer.')
    }
}

Start-Tk { Invoke-Main }
