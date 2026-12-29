# =============================================================================
# uninstall-grafana.ps1 - Remove the standalone Grafana (dashboards and data sources kept in ConfigMaps stay).
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-grafana.ps1 --help   (or uninstall-grafana.bat /?)
#
# Generated from registry/35-grafana.yaml by tools/generate.py.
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
  uninstall-grafana  (version 1.0.0, category 35-grafana)

PURPOSE
  Remove the standalone Grafana (dashboards and data sources kept in
  ConfigMaps stay).

SIMPLE EXPLANATION
  Grafana is like the manager's dashboard on the office wall: charts drawn
  from the activity records. This script removes the Grafana dashboards from
  the cluster after asking for confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-grafana.sh [OPTIONS]
  Windows       uninstall-grafana.bat [OPTIONS]
  PowerShell    .\uninstall-grafana.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./uninstall-grafana.sh --dry-run
    ./uninstall-grafana.sh --yes
  Windows
    uninstall-grafana.bat --dry-run
    uninstall-grafana.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<monitoring_namespace>
  helm uninstall <release> --namespace <monitoring_namespace> --wait

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: All dashboards are unavailable. Dashboards that were
  only saved inside Grafana (not in ConfigMaps) are lost..
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  delete on everything the release created; delete secrets (Helm release
  records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-grafana, list-grafana-dashboards, uninstall-prometheus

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
  docs/28-Grafana-Dashboards.md
  https://grafana.com/docs/grafana/latest/administration/provisioning/
  https://github.com/grafana-community/helm-charts/tree/main/charts/grafana
  https://grafana.com/docs/grafana/latest/dashboards/
============================================================
'@
Initialize-Tk @{ Name = 'uninstall-grafana'; Purpose = 'Remove the standalone Grafana (dashboards and data sources kept in ConfigMaps stay).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('h', 'status', "$(Get-TkVal 'VER.grafana.release')", "--namespace=$(Get-TkVal 'CFG.MONITORING_NAMESPACE')"))) {
        Invoke-TkFail @('6', "No standalone Grafana release '$(Get-TkVal 'VER.grafana.release')' in namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE'). The Grafana of the monitoring stack is removed with uninstall-prometheus.")
    }
    Invoke-TkHelmUninstall @("$(Get-TkVal 'VER.grafana.release')", "$(Get-TkVal 'CFG.MONITORING_NAMESPACE')")
}

Start-Tk { Invoke-Main }
