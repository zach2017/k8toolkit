# =============================================================================
# restart-injected-deployment.ps1 - Restart the Deployments of a namespace (or one of them) so that their pods are created again with a sidecar.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : CHANGE (modifies resources)
# Help      : .\restart-injected-deployment.ps1 --help   (or restart-injected-deployment.bat /?)
#
# Generated from registry/20-istio.yaml by tools/generate.py.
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
  restart-injected-deployment  (version 1.0.0, category 20-istio)

PURPOSE
  Restart the Deployments of a namespace (or one of them) so that their pods
  are created again with a sidecar.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script replaces the running copies one at a time with fresh ones.

WHEN TO USE
  - Configuration changed and the pods must pick it up.
  - The application is stuck but the pods look healthy.

USAGE
  Linux/macOS   ./restart-injected-deployment.sh [OPTIONS]
  Windows       restart-injected-deployment.bat [OPTIONS]
  PowerShell    .\restart-injected-deployment.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --deployment VALUE    Only this Deployment (default: every Deployment in
                        the namespace)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./restart-injected-deployment.sh --namespace demo --deployment grocery-api --dry-run
    ./restart-injected-deployment.sh --namespace demo --deployment grocery-api
    ./restart-injected-deployment.sh --namespace demo --yes
  Windows
    restart-injected-deployment.bat --namespace demo --deployment grocery-api --dry-run
    restart-injected-deployment.bat --namespace demo --deployment grocery-api
    restart-injected-deployment.bat --namespace demo --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl rollout restart deployment/<deployment>
  kubectl rollout status deployment/<deployment> --timeout=<timeout>s
  kubectl rollout restart deployment

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: A rolling restart replaces pods one after another. With
  one replica and no PodDisruptionBudget there is a short interruption..
  Administrator permissions: not required.
  Kubernetes replaces the pods gradually (a rolling restart); the new pods
  pass through the injector and come up with istio-proxy.
  StatefulSets and DaemonSets are not touched. Restart them with
  restart-statefulset or restart-daemonset.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  patch deployment
  get, watch deployment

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  enable-sidecar-injection, verify-sidecars, restart-deployment,
  get-deployment-status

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
'@
Initialize-Tk @{ Name = 'restart-injected-deployment'; Purpose = 'Restart the Deployments of a namespace (or one of them) so that their pods are created again with a sidecar.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'deployment' 'value' '' 'k8sname' 0 'Only this Deployment (default: every Deployment in the namespace)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkGuardNamespace @("$(Get-TkVal 'NS')")
    $Opt['label'] = Get-TkValue @('ctpl', '{{if eq (index .metadata.labels "istio-injection") "enabled"}}enabled{{end}}{{with index .metadata.labels "istio.io/rev"}}{{.}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    if (-not $Opt['label']) {
        Invoke-TkWarn @("Namespace $(Get-TkVal 'NS') is not labelled for injection: the restarted pods will NOT get a sidecar. Run enable-sidecar-injection first.")
    }
    if ($Opt['deployment']) {
        Invoke-TkMutatePreview @("Rolling restart of deployment/$($Opt['deployment'])", 'rollout', 'restart', "deployment/$($Opt['deployment'])")
        if (-not $Opt['dry-run']) {
            Invoke-TkRolloutWait @("deployment/$($Opt['deployment'])")
        }
    } else {
        Invoke-TkConfirm @("About to restart EVERY Deployment in namespace $(Get-TkVal 'NS'), one rolling restart each.")
        Invoke-TkMutatePreview @("Rolling restart of every Deployment in namespace $(Get-TkVal 'NS')", 'rollout', 'restart', 'deployment')
    }
}

Start-Tk { Invoke-Main }
