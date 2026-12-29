# =============================================================================
# create-destination-rule.ps1 - Create or update a DestinationRule - how to talk to a Service (TLS mode) and which versions (subsets) it has.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : .\create-destination-rule.ps1 --help   (or create-destination-rule.bat /?)
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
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
  create-destination-rule  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Create or update a DestinationRule - how to talk to a Service (TLS mode)
  and which versions (subsets) it has.

SIMPLE EXPLANATION
  A VirtualService says WHERE a request goes; a DestinationRule says HOW to
  deliver it once the destination is chosen: over an encrypted line or not,
  and which shelves (subsets, for example version v1 and v2) the destination
  has.

WHEN TO USE
  - You need a new routing rule.

USAGE
  Linux/macOS   ./create-destination-rule.sh --name VALUE --host VALUE [OPTIONS]
  Windows       create-destination-rule.bat --name VALUE --host VALUE [OPTIONS]
  PowerShell    .\create-destination-rule.ps1 --name VALUE --host VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the DestinationRule (usually the Service
                        name)
  --host VALUE          Service the rule applies to

OPTIONAL ARGUMENTS
  --tls-mode VALUE      TLS used when calling the Service (default: decided
                        by the mesh)
  --subset VALUE        Version group as NAME=VERSION, matching pods with
                        the label version=VERSION (repeatable)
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
    ./create-destination-rule.sh --namespace demo --name java-api-server --host java-api-server --subset v1=v1 --subset v2=v2 --dry-run
    ./create-destination-rule.sh --namespace demo --name java-api-server --host java-api-server --tls-mode ISTIO_MUTUAL
  Windows
    create-destination-rule.bat --namespace demo --name java-api-server --host java-api-server --subset v1=v1 --subset v2=v2 --dry-run
    create-destination-rule.bat --namespace demo --name java-api-server --host java-api-server --tls-mode ISTIO_MUTUAL

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: DestinationRule>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Subsets select pods by the label 'version'. A subset without matching pods
  makes requests fail with HTTP 503 (check-gateway-backends).
  ISTIO_MUTUAL uses the mesh certificates. With automatic mutual TLS (the
  default) you rarely need to set it.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the object (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch destinationrule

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
  get-destination-rules, create-canary-route, configure-circuit-breaker,
  delete-destination-rule, diagnose-mtls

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
'@
Initialize-Tk @{ Name = 'create-destination-rule'; Purpose = 'Create or update a DestinationRule - how to talk to a Service (TLS mode) and which versions (subsets) it has.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the DestinationRule (usually the Service name)'
Add-TkArg 'host' 'value' '' 'host' 1 'Service the rule applies to'
Add-TkArg 'tls-mode' 'value' '' 'enum:ISTIO_MUTUAL,DISABLE,SIMPLE,MUTUAL' 0 'TLS used when calling the Service (default: decided by the mesh)'
Add-TkArg 'subset' 'multi' '' 'kv' 0 'Version group as NAME=VERSION, matching pods with the label version=VERSION (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_dr = (@'
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  host: %{host}
  trafficPolicy: #?tls-mode
    tls: #?tls-mode
      mode: %{tls-mode} #?tls-mode
  subsets: #?subset
    - {name: %{k}, labels: {version: %{v|q}}} #*subset
'@) -replace "`r", ''

function Invoke-Main {
    if ("$($Opt['tls-mode'])" -ceq 'DISABLE') {
        Invoke-TkWarn @("tls-mode DISABLE sends plain text to $($Opt['host']). In a namespace with STRICT mutual TLS these calls will be refused.")
    }
    Invoke-TkApply @($Tpl_dr)
}

Start-Tk { Invoke-Main }
