# =============================================================================
# create-authorization-policy.ps1 - Create or update an AuthorizationPolicy from its parts - who (workload or token identity), what (method, path, port) and which token claims.
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : .\create-authorization-policy.ps1 --help   (or create-authorization-policy.bat /?)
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
  create-authorization-policy  (version 1.0.0, category 22-istio-security)

PURPOSE
  Create or update an AuthorizationPolicy from its parts - who (workload or
  token identity), what (method, path, port) and which token claims.

SIMPLE EXPLANATION
  An AuthorizationPolicy is the guest list at one door: WHO is on the list
  (which workload, which user), and WHAT they may do there (read, write,
  which rooms). The doorman checks the list for every single request.

WHEN TO USE
  - You need a new authorization policy.

USAGE
  Linux/macOS   ./create-authorization-policy.sh --name VALUE [OPTIONS]
  Windows       create-authorization-policy.bat --name VALUE [OPTIONS]
  PowerShell    .\create-authorization-policy.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the policy object

OPTIONAL ARGUMENTS
  --app VALUE           Workload the policy applies to, by its label
                        app.kubernetes.io/name (default: every workload in
                        the namespace)
  --action VALUE        What to do with matching requests [default: ALLOW]
  --principal VALUE     Calling workload identity, for example
                        cluster.local/ns/demo/sa/java-web-client
                        (repeatable)
  --from-namespace VALUE
                        Namespace of the caller (repeatable)
  --request-principal VALUE
                        Token identity as ISSUER/SUBJECT; ISSUER/* for any
                        user of that issuer (repeatable)
  --method VALUE        HTTP method (repeatable)
  --path VALUE          HTTP path; a trailing * matches a prefix, for
                        example /api/admin/* (repeatable)
  --port VALUE          Destination port (repeatable)
  --claim VALUE         Required token claim as NAME=VALUE, for example
                        roles=admin (repeatable; all must match)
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
    ./create-authorization-policy.sh --namespace demo --name api-readers --app java-api-server --principal cluster.local/ns/demo/sa/java-web-client --method GET --path '/api/*' --dry-run
    ./create-authorization-policy.sh --namespace demo --name api-admins --app java-api-server --path '/api/admin/*' --claim roles=admin
    ./create-authorization-policy.sh --namespace demo --name block-actuator --app java-api-server --action DENY --path '/actuator/*' --port 8080
  Windows
    create-authorization-policy.bat --namespace demo --name api-readers --app java-api-server --principal cluster.local/ns/demo/sa/java-web-client --method GET --path '/api/*' --dry-run
    create-authorization-policy.bat --namespace demo --name api-admins --app java-api-server --path '/api/admin/*' --claim roles=admin
    create-authorization-policy.bat --namespace demo --name block-actuator --app java-api-server --action DENY --path '/actuator/*' --port 8080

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
  Conditions of different kinds must ALL match (from AND to AND when);
  values of one kind are alternatives (GET OR POST).
  ALLOW policies add up: a request is allowed when ANY of them matches. As
  soon as one ALLOW policy selects a workload, everything that no ALLOW
  policy matches is refused for that workload.
  Workload identities (service accounts, namespaces) are only known when the
  caller uses mutual TLS. Set the namespace to STRICT (enable-mtls-strict),
  otherwise plain-text callers have no identity and never match.
  Token conditions (--request-principal, --claim) need a
  RequestAuthentication for the workload; without it no request has a token
  identity.
  Paths are matched exactly, or as a prefix or suffix with ONE star at the
  end or the start. They are compared before any rewrite and are
  case-sensitive.
  Test before and after: test-authorization-policy sends a request and
  compares the status code with what you expect.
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
  get-authorization-policies, describe-authorization-policy,
  test-authorization-policy, create-default-deny-policy,
  check-authorization-policies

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
Initialize-Tk @{ Name = 'create-authorization-policy'; Purpose = 'Create or update an AuthorizationPolicy from its parts - who (workload or token identity), what (method, path, port) and which token claims.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the policy object'
Add-TkArg 'app' 'value' '' 'k8sname' 0 'Workload the policy applies to, by its label app.kubernetes.io/name (default: every workload in the namespace)'
Add-TkArg 'action' 'value' 'ALLOW' 'enum:ALLOW,DENY,AUDIT' 0 'What to do with matching requests'
Add-TkArg 'principal' 'multi' '' 'str' 0 'Calling workload identity, for example cluster.local/ns/demo/sa/java-web-client (repeatable)'
Add-TkArg 'from-namespace' 'multi' '' 'label' 0 'Namespace of the caller (repeatable)'
Add-TkArg 'request-principal' 'multi' '' 'str' 0 'Token identity as ISSUER/SUBJECT; ISSUER/* for any user of that issuer (repeatable)'
Add-TkArg 'method' 'multi' '' 'enum:GET,HEAD,POST,PUT,PATCH,DELETE,OPTIONS' 0 'HTTP method (repeatable)'
Add-TkArg 'path' 'multi' '' 'str' 0 'HTTP path; a trailing * matches a prefix, for example /api/admin/* (repeatable)'
Add-TkArg 'port' 'multi' '' 'port' 0 'Destination port (repeatable)'
Add-TkArg 'claim' 'multi' '' 'kv' 0 'Required token claim as NAME=VALUE, for example roles=admin (repeatable; all must match)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ap_generic = (@'
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector: #?app
    matchLabels: #?app
      app.kubernetes.io/name: %{app} #?app
  action: %{action}
  rules:
    -
      from: #?has-from
        - source: #?has-from
            principals: #?principal
              - %{item|q} #*principal
            namespaces: #?from-namespace
              - %{item|q} #*from-namespace
            requestPrincipals: #?request-principal
              - %{item|q} #*request-principal
      to: #?has-to
        - operation: #?has-to
            methods: #?method
              - %{item|q} #*method
            paths: #?path
              - %{item|q} #*path
            ports: #?port
              - %{item|q} #*port
      when: #?claim
        - {key: "request.auth.claims[%{k}]", values: [%{v|q}]} #*claim
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['has-from'] = ''
    $Opt['has-to'] = ''
    if (($Opt['principal']) -or ($Opt['from-namespace']) -or ($Opt['request-principal'])) {
        $Opt['has-from'] = 'true'
    }
    if (($Opt['method']) -or ($Opt['path']) -or ($Opt['port'])) {
        $Opt['has-to'] = 'true'
    }
    if ((-not $Opt['has-from']) -and (-not $Opt['has-to']) -and (-not $Opt['claim'])) {
        Invoke-TkFail @('2', 'Give at least one condition (--principal, --from-namespace, --request-principal, --method, --path, --port or --claim). An ALLOW policy without any rule would refuse everything; use create-default-deny-policy for that on purpose.')
    }
    if ("$($Opt['action'])" -ceq 'DENY') {
        Invoke-TkWarn @('DENY policies are checked BEFORE every ALLOW policy and win. A DENY that matches too much locks callers out even when an ALLOW rule exists.')
    }
    Invoke-TkApply @($Tpl_ap_generic)
}

Start-Tk { Invoke-Main }
