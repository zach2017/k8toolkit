# =============================================================================
# delete-service.ps1 - Delete a Service after confirmation; the pods behind it keep running.
#
# Category  : 10-services (Services)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-service.ps1 --help   (or delete-service.bat /?)
#
# Generated from registry/10-services.yaml by tools/generate.py.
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
  delete-service  (version 1.0.0, category 10-services)

PURPOSE
  Delete a Service after confirmation; the pods behind it keep running.

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script removes services after asking
  for confirmation.

WHEN TO USE
  - The service is no longer needed.

USAGE
  Linux/macOS   ./delete-service.sh --service VALUE [OPTIONS]
  Windows       delete-service.bat --service VALUE [OPTIONS]
  PowerShell    .\delete-service.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./delete-service.sh --namespace demo --service grocery-api
    ./delete-service.sh --namespace demo --service grocery-api --dry-run
  Windows
    delete-service.bat --namespace demo --service grocery-api
    delete-service.bat --namespace demo --service grocery-api --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get service <service> -o name
  kubectl get service <service> -o go-template=<fields>
  kubectl delete service <service> (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.
  Deleting a LoadBalancer Service releases its external IP address; a new
  Service usually gets a different address.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list service
  delete service

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-services, delete-deployment, uninstall-helm-release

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
  https://kubernetes.io/docs/concepts/services-networking/service/
  https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
  https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
============================================================
'@
Initialize-Tk @{ Name = 'delete-service'; Purpose = 'Delete a Service after confirmation; the pods behind it keep running.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'service', "$($Opt['service'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Service '$($Opt['service'])' was not found in namespace '$(Get-TkVal 'NS')'.")
    }
    $Opt['managed'] = Get-TkValueTry @('tpl', '{{with .metadata.labels}}{{index . "app.kubernetes.io/managed-by"}}{{end}}', 'service', "$($Opt['service'])")
    if ("$($Opt['managed'])" -ceq 'Helm') {
        Invoke-TkWarn @('This Service belongs to a Helm release. Use uninstall-helm-release instead, or the next Helm upgrade recreates it.')
    }
    Invoke-TkDestroy @("Delete service/$($Opt['service'])", 'delete', 'service', "$($Opt['service'])")
    Invoke-TkNote @('Clients that call this Service by name will now fail. The pods were not touched.')
}

Start-Tk { Invoke-Main }
