# =============================================================================
# install-keycloak.ps1 - Install Keycloak with the toolkit's Helm chart (or upgrade it when it is already installed).
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : CHANGE (modifies resources)
# Help      : .\install-keycloak.ps1 --help   (or install-keycloak.bat /?)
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
  install-keycloak  (version 1.0.0, category 24-keycloak)

PURPOSE
  Install Keycloak with the toolkit's Helm chart (or upgrade it when it is
  already installed).

SIMPLE EXPLANATION
  Installing Keycloak is opening the ID office: the office (a pod) gets its
  filing cabinet (the PostgreSQL database), its public counter address (the
  hostname) and its first clerk (the administrator from the Secret).

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-keycloak.sh [OPTIONS]
  Windows       install-keycloak.bat [OPTIONS]
  PowerShell    .\install-keycloak.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --mode VALUE          production = 'start' behind the gateway; development
                        = 'start-dev' for isolated local tests [default:
                        production]
  --host VALUE          Public host name of Keycloak [default: profile
                        KEYCLOAK_HOST]
  --replicas VALUE      Number of Keycloak pods (default: the chart's value)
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
    ./install-keycloak.sh --dry-run
    ./install-keycloak.sh
    ./install-keycloak.sh --profile kind --timeout 10m
    ./install-keycloak.sh --replicas 2 --profile aks
  Windows
    install-keycloak.bat --dry-run
    install-keycloak.bat
    install-keycloak.bat --profile kind --timeout 10m
    install-keycloak.bat --replicas 2 --profile aks

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret keycloak-admin -o name
  kubectl get secret keycloak-db -o name
  helm upgrade --install <pinned keycloak chart from config/versions.yaml> --wait [--values=<pv>]
  --set=mode=<mode> --set=hostname.url=https://<host>
  --set=database.host=postgresql.<postgres_namespace>.svc.<domain> [--set=replicaCount=<replicas>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The public address MUST be https: browsers only send login cookies over
  secure connections. TLS ends at the Istio gateway; inside the mesh
  Keycloak speaks HTTP on port 8080 and mutual TLS protects it.
  Values: helm/keycloak/values.yaml, then values-PLATFORM.yaml of the chart,
  then your --values files, then the options above.
  The first start takes one to three minutes: Keycloak builds its
  configuration and creates the database tables.
  External database (for example Azure Database for PostgreSQL): pass a
  values file with database.host, database.parameters (sslmode=verify-full)
  and keep the credentials in the Secret keycloak-db.
  More than one replica needs working cache discovery between the pods
  (headless Service, port 7800); the chart sets it up.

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
  check-keycloak-prerequisites, get-keycloak-status,
  check-keycloak-discovery, install-keycloak-realm, upgrade-keycloak,
  uninstall-keycloak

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
Initialize-Tk @{ Name = 'install-keycloak'; Purpose = 'Install Keycloak with the toolkit''s Helm chart (or upgrade it when it is already installed).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'mode' 'value' 'production' 'enum:production,development' 0 'production = ''start'' behind the gateway; development = ''start-dev'' for isolated local tests'
Add-TkArg 'host' 'value' '@CFG:KEYCLOAK_HOST' 'host' 0 'Public host name of Keycloak'
Add-TkArg 'replicas' 'value' '' 'posint' 0 'Number of Keycloak pods (default: the chart''s value)'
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
        Invoke-TkFail @('6', "Secret keycloak-admin is missing in namespace $(Get-TkVal 'NS'). Run create-keycloak-admin-secret first (check-keycloak-prerequisites lists everything).")
    }
    if (-not (Test-TkOk @('kn', 'get', 'secret', 'keycloak-db', '-o', 'name'))) {
        Invoke-TkFail @('6', "Secret keycloak-db is missing in namespace $(Get-TkVal 'NS'). Run create-postgresql-secret first.")
    }
    if ("$($Opt['mode'])" -ceq 'development') {
        Invoke-TkWarn @('Development mode (start-dev) switches off production checks and caching. Never use it for real users.')
    }
    $Opt['pv'] = "$(Get-TkVal 'ROOT')/helm/keycloak/values-$(Get-TkVal 'CFG.PLATFORM').yaml"
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['pv'])"))) {
        $Opt['pv'] = ''
    }
    $a = @('keycloak')
    if ($Opt['pv']) { $a += "--values=$($Opt['pv'])" }
    $a += "--set=mode=$($Opt['mode'])"
    $a += "--set=hostname.url=https://$($Opt['host'])"
    $a += "--set=database.host=postgresql.$(Get-TkVal 'CFG.POSTGRES_NAMESPACE').svc.$(Get-TkVal 'DOMAIN')"
    if ($Opt['replicas']) { $a += "--set=replicaCount=$($Opt['replicas'])" }
    Invoke-TkHelmComponent $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: get-keycloak-status, check-keycloak-discovery, then install-keycloak-realm.')
    }
}

Start-Tk { Invoke-Main }
