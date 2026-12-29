# =============================================================================
# allow-service-account.ps1 - Create or update an ALLOW policy for calls from named service accounts (workload identities).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : .\allow-service-account.ps1 --help   (or allow-service-account.bat /?)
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
  allow-service-account  (version 1.0.0, category 22-istio-security)

PURPOSE
  Create or update an ALLOW policy for calls from named service accounts
  (workload identities).

SIMPLE EXPLANATION
  Every pod runs as a service account; with mutual TLS that account becomes
  a badge nobody can fake
  (spiffe://cluster.local/ns/demo/sa/java-web-client). This rule lets only
  named badges through the door.

WHEN TO USE
  - A legitimate caller is being refused.

USAGE
  Linux/macOS   ./allow-service-account.sh --name VALUE --app VALUE --service-account VALUE [OPTIONS]
  Windows       allow-service-account.bat --name VALUE --app VALUE --service-account VALUE [OPTIONS]
  PowerShell    .\allow-service-account.ps1 --name VALUE --app VALUE --service-account VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the policy object
  --app VALUE           Workload the policy protects, by its label
                        app.kubernetes.io/name
  --service-account VALUE
                        Service account of the caller (repeatable)

OPTIONAL ARGUMENTS
  --from-namespace VALUE
                        Namespace of those service accounts (default: the
                        same namespace)
  --trust-domain VALUE  Trust domain of the mesh [default: cluster.local]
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
    ./allow-service-account.sh --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client --dry-run
    ./allow-service-account.sh --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client
  Windows
    allow-service-account.bat --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client --dry-run
    allow-service-account.bat --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client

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
  Workload identities (service accounts, namespaces) are only known when the
  caller uses mutual TLS. Set the namespace to STRICT (enable-mtls-strict),
  otherwise plain-text callers have no identity and never match.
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
Initialize-Tk @{ Name = 'allow-service-account'; Purpose = 'Create or update an ALLOW policy for calls from named service accounts (workload identities).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the policy object'
Add-TkArg 'app' 'value' '' 'k8sname' 1 'Workload the policy protects, by its label app.kubernetes.io/name'
Add-TkArg 'service-account' 'multi' '' 'k8sname' 1 'Service account of the caller (repeatable)'
Add-TkArg 'from-namespace' 'value' '' 'label' 0 'Namespace of those service accounts (default: the same namespace)'
Add-TkArg 'trust-domain' 'value' 'cluster.local' 'host' 0 'Trust domain of the mesh'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ap_sa = (@'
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
  action: ALLOW
  rules:
    - from:
        - source:
            principals:
              - %{trust-domain}/ns/%{from-namespace}/sa/%{item} #*service-account
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['from-namespace']) { $Opt['from-namespace'] = "$(Get-TkVal 'NS')" }
    Invoke-TkApply @($Tpl_ap_sa)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("From now on the workload '$($Opt['app'])' refuses every request that NO ALLOW policy matches. Test: test-authorization-policy --namespace $(Get-TkVal 'NS') --service $($Opt['app']) ...")
    }
}

Start-Tk { Invoke-Main }
