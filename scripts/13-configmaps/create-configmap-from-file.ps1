# =============================================================================
# create-configmap-from-file.ps1 - Create or update a ConfigMap from files (one key per file) or from an env file of KEY=VALUE lines.
#
# Category  : 13-configmaps (ConfigMaps)
# Operation : CHANGE (modifies resources)
# Help      : .\create-configmap-from-file.ps1 --help   (or create-configmap-from-file.bat /?)
#
# Generated from registry/13-configmaps.yaml by tools/generate.py.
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
  create-configmap-from-file  (version 1.0.0, category 13-configmaps)

PURPOSE
  Create or update a ConfigMap from files (one key per file) or from an env
  file of KEY=VALUE lines.

SIMPLE EXPLANATION
  A ConfigMap is like the notice sheet taped next to a till: opening hours,
  prices of the day - settings anyone may read. This script creates new
  ConfigMaps from the options you give it.

WHEN TO USE
  - You need a new ConfigMap.

USAGE
  Linux/macOS   ./create-configmap-from-file.sh --name VALUE [OPTIONS]
  Windows       create-configmap-from-file.bat --name VALUE [OPTIONS]
  PowerShell    .\create-configmap-from-file.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          ConfigMap name

OPTIONAL ARGUMENTS
  --file VALUE          File to store, as PATH or KEY=PATH (repeatable; the
                        key defaults to the file name)
  --env-file VALUE      File with KEY=VALUE lines; each line becomes one key
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./create-configmap-from-file.sh --namespace demo --name app-settings --file ./application.yaml
    ./create-configmap-from-file.sh --namespace demo --name app-settings --file config.yaml=./application-kind.yaml --dry-run
    ./create-configmap-from-file.sh --namespace demo --name app-env --env-file ./settings.env
  Windows
    create-configmap-from-file.bat --namespace demo --name app-settings --file .\application.yaml
    create-configmap-from-file.bat --namespace demo --name app-settings --file config.yaml=./application-kind.yaml --dry-run
    create-configmap-from-file.bat --namespace demo --name app-env --env-file .\settings.env

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create configmap <name> [--from-file=<_>] [--from-env-file=<env-file>] --dry-run=client -o
  yaml | kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A ConfigMap can hold at most 1 MiB.
  --file and --env-file cannot be combined (a kubectl rule).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch configmap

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
  create-configmap, update-configmap, export-configmap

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/configuration/configmap/
  https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/
============================================================
'@
Initialize-Tk @{ Name = 'create-configmap-from-file'; Purpose = 'Create or update a ConfigMap from files (one key per file) or from an env file of KEY=VALUE lines.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'ConfigMap name'
Add-TkArg 'file' 'multi' '' 'str' 0 'File to store, as PATH or KEY=PATH (repeatable; the key defaults to the file name)'
Add-TkArg 'env-file' 'value' '' 'file' 0 'File with KEY=VALUE lines; each line becomes one key'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((-not $Opt['file']) -and (-not $Opt['env-file'])) {
        Invoke-TkFail @('2', 'Give --file PATH (repeatable) or --env-file FILE.')
    }
    Invoke-TkConflict @('file', 'env-file')
    $a = @("Create or update configmap/$($Opt['name'])", 'configmap', "$($Opt['name'])")
    foreach ($i in (Get-TkItems $Opt['file'])) { $a += "--from-file=$($i)" }
    if ($Opt['env-file']) { $a += "--from-env-file=$($Opt['env-file'])" }
    Invoke-TkEnsure $a
}

Start-Tk { Invoke-Main }
