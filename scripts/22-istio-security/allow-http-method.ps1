# =============================================================================
# allow-http-method.ps1 - Create or update an ALLOW policy for requests with the given HTTP methods (from any caller).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : .\allow-http-method.ps1 --help   (or allow-http-method.bat /?)
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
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
  allow-http-method  (version 1.0.0, category 22-istio-security)

PURPOSE
  Create or update an ALLOW policy for requests with the given HTTP methods
  (from any caller).

SIMPLE EXPLANATION
  This rule makes a door read-only: visitors may look (GET) but not change
  anything (POST, PUT, DELETE).

WHEN TO USE
  - A legitimate caller is being refused.

USAGE
  Linux/macOS   ./allow-http-method.sh --name VALUE --app VALUE --method VALUE [OPTIONS]
  Windows       allow-http-method.bat --name VALUE --app VALUE --method VALUE [OPTIONS]
  PowerShell    .\allow-http-method.ps1 --name VALUE --app VALUE --method VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the policy object
  --app VALUE           Workload the policy protects, by its label
                        app.kubernetes.io/name
  --method VALUE        Allowed HTTP method (repeatable)

OPTIONAL ARGUMENTS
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
    ./allow-http-method.sh --namespace demo --name allow-http-method --app java-api-server --method GET --method HEAD --dry-run
    ./allow-http-method.sh --namespace demo --name allow-http-method --app java-api-server --method GET --method HEAD
  Windows
    allow-http-method.bat --namespace demo --name allow-http-method --app java-api-server --method GET --method HEAD --dry-run
    allow-http-method.bat --namespace demo --name allow-http-method --app java-api-server --method GET --method HEAD

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: AuthorizationPolicy>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The rule says nothing about WHO calls. Combine it with identity rules
  through create-authorization-policy when both must hold in ONE rule;
  separate ALLOW policies are alternatives, not additions.
  ALLOW policies add up: a request is allowed when ANY of them matches. As
  soon as one ALLOW policy selects a workload, everything that no ALLOW
  policy matches is refused for that workload.
  Test before and after: test-authorization-policy sends a request and
  compares the status code with what you expect.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the policy (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch authorizationpolicy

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
  get-authorization-policies, test-authorization-policy,
  check-authorization-policies, create-authorization-policy,
  create-default-deny-policy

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
  docs/17-Istio-Security.md
  https://istio.io/latest/docs/concepts/security/
  https://istio.io/latest/docs/reference/config/security/request_authentication/
  https://istio.io/latest/docs/reference/config/security/authorization-policy/
  https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/
============================================================
'@
Initialize-Tk @{ Name = 'allow-http-method'; Purpose = 'Create or update an ALLOW policy for requests with the given HTTP methods (from any caller).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the policy object'
Add-TkArg 'app' 'value' '' 'k8sname' 1 'Workload the policy protects, by its label app.kubernetes.io/name'
Add-TkArg 'method' 'multi' '' 'enum:GET,HEAD,POST,PUT,PATCH,DELETE,OPTIONS' 1 'Allowed HTTP method (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ap_op = (@'
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    matchLabels:
      app.kubernetes.io/name: %{app}
  action: %{action}
  rules:
    - to:
        - operation:
            methods: #?method
              - %{item|q} #*method
            paths: #?path
              - %{item|q} #*path
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['action'] = 'ALLOW'
    $Opt['path'] = ''
    Invoke-TkApply @($Tpl_ap_op)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("From now on the workload '$($Opt['app'])' refuses every request that NO ALLOW policy matches. Test: test-authorization-policy --namespace $(Get-TkVal 'NS') --service $($Opt['app']) ...")
    }
}

Start-Tk { Invoke-Main }
