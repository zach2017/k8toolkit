# =============================================================================
# create-request-authentication.ps1 - Create or update a RequestAuthentication - tell a workload's sidecar how to check bearer tokens (issuer, keys, audience).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : .\create-request-authentication.ps1 --help   (or create-request-authentication.bat /?)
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
  create-request-authentication  (version 1.0.0, category 22-istio-security)

PURPOSE
  Create or update a RequestAuthentication - tell a workload's sidecar how
  to check bearer tokens (issuer, keys, audience).

SIMPLE EXPLANATION
  A token (JWT) is a hall pass signed by the student ID office (Keycloak).
  RequestAuthentication teaches the hallway monitor (the sidecar) what a
  genuine pass looks like: who signed it, and which classroom it is for. A
  forged or expired pass is refused; a student with NO pass is not stopped
  by this rule alone.

WHEN TO USE
  - You need a new authorization policy.

USAGE
  Linux/macOS   ./create-request-authentication.sh --name VALUE [OPTIONS]
  Windows       create-request-authentication.bat --name VALUE [OPTIONS]
  PowerShell    .\create-request-authentication.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the policy object

OPTIONAL ARGUMENTS
  --app VALUE           Workload the policy applies to, by its label
                        app.kubernetes.io/name (default: every workload in
                        the namespace)
  --realm VALUE         Keycloak realm (used to build the default issuer)
  --issuer VALUE        Token issuer exactly as in the token's iss claim
                        (default: https://KEYCLOAK_HOST/realms/REALM)
  --jwks-uri VALUE      Where istiod downloads the signing keys (default:
                        Keycloak's in-cluster address)
  --audience VALUE      Accepted audience (aud claim); repeatable. Default:
                        any audience
  --no-forward-token    Do not pass the token on to the application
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
    ./create-request-authentication.sh --namespace demo --name java-api-server --app java-api-server --audience java-api-server --dry-run
    ./create-request-authentication.sh --namespace demo --name java-api-server --app java-api-server --audience java-api-server
    ./create-request-authentication.sh --namespace demo --name partner-api --app partner-api --issuer https://login.example.com/realms/partners --jwks-uri https://login.example.com/realms/partners/protocol/openid-connect/certs
  Windows
    create-request-authentication.bat --namespace demo --name java-api-server --app java-api-server --audience java-api-server --dry-run
    create-request-authentication.bat --namespace demo --name java-api-server --app java-api-server --audience java-api-server
    create-request-authentication.bat --namespace demo --name partner-api --app partner-api --issuer https://login.example.com/realms/partners --jwks-uri https://login.example.com/realms/partners/protocol/openid-connect/certs

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: RequestAuthentication>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The issuer must equal the token's iss claim character for character - the
  PUBLIC https address users sign in at, not the in-cluster address.
  jwksUri is fetched by istiod, not by the workload. The in-cluster Keycloak
  address needs allow-keycloak-jwks when Keycloak runs with STRICT mutual
  TLS.
  Audience check: Keycloak puts the client ID into aud only when an audience
  mapper exists; the toolkit's realm adds one for java-api-server.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the policy (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch requestauthentication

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
  get-request-authentication, allow-jwt-principal, allow-jwt-role,
  allow-keycloak-jwks, test-jwt-authentication, check-oidc-issuer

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
Initialize-Tk @{ Name = 'create-request-authentication'; Purpose = 'Create or update a RequestAuthentication - tell a workload''s sidecar how to check bearer tokens (issuer, keys, audience).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the policy object'
Add-TkArg 'app' 'value' '' 'k8sname' 0 'Workload the policy applies to, by its label app.kubernetes.io/name (default: every workload in the namespace)'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm (used to build the default issuer)'
Add-TkArg 'issuer' 'value' '' 'url' 0 'Token issuer exactly as in the token''s iss claim (default: https://KEYCLOAK_HOST/realms/REALM)'
Add-TkArg 'jwks-uri' 'value' '' 'url' 0 'Where istiod downloads the signing keys (default: Keycloak''s in-cluster address)'
Add-TkArg 'audience' 'multi' '' 'str' 0 'Accepted audience (aud claim); repeatable. Default: any audience'
Add-TkArg 'no-forward-token' 'flag' '' '' 0 'Do not pass the token on to the application'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ra = (@'
apiVersion: security.istio.io/v1
kind: RequestAuthentication
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector: #?app
    matchLabels: #?app
      app.kubernetes.io/name: %{app} #?app
  jwtRules:
    - issuer: %{issuer|q}
      jwksUri: %{jwks-uri|q}
      audiences: #?audience
        - %{item|q} #*audience
      forwardOriginalToken: true #?!no-forward-token
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['issuer']) { $Opt['issuer'] = "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])" }
    if (-not $Opt['jwks-uri']) { $Opt['jwks-uri'] = "http://keycloak.$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE').svc.$(Get-TkVal 'DOMAIN'):8080/realms/$($Opt['realm'])/protocol/openid-connect/certs" }
    if (-not $Opt['audience']) {
        Invoke-TkWarn @('No --audience: tokens issued for ANY client of the realm are accepted. Name the audience of this API (for example java-api-server).')
    }
    Invoke-TkApply @($Tpl_ra)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Tokens are now CHECKED. They are not yet REQUIRED: a request without a token still passes. Add allow-jwt-principal or allow-jwt-role to require one.')
    }
}

Start-Tk { Invoke-Main }
