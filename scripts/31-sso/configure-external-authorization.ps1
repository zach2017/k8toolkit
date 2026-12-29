# =============================================================================
# configure-external-authorization.ps1 - Register OAuth2 Proxy as an external authorizer in Istio's mesh configuration (Option B, step 2).
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-external-authorization.ps1 --help   (or configure-external-authorization.bat /?)
#
# Generated from registry/31-sso.yaml by tools/generate.py.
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
  configure-external-authorization  (version 1.0.0, category 31-sso)

PURPOSE
  Register OAuth2 Proxy as an external authorizer in Istio's mesh
  configuration (Option B, step 2).

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  sets up the sign-on flows so the parts of the platform work together.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-external-authorization.sh [OPTIONS]
  Windows       configure-external-authorization.bat [OPTIONS]
  PowerShell    .\configure-external-authorization.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./configure-external-authorization.sh --dry-run
    ./configure-external-authorization.sh
  Windows
    configure-external-authorization.bat --dry-run
    configure-external-authorization.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace aks-istio-system -o name
  kubectl get deployment oauth2-proxy --namespace=<keycloak_namespace> -o name
  toolkit script: upgrade-istiod --values <root>/config/values/istiod.ext-authz.yaml

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The provider is defined in config/values/istiod.ext-authz.yaml (service
  oauth2-proxy.identity.svc.cluster.local). Edit that file if your
  namespaces or cluster domain differ.
  This upgrades the istiod Helm release. Sidecars and gateways pick the new
  mesh configuration up without a restart.
  Registering a provider changes no traffic. Only an AuthorizationPolicy
  with action CUSTOM uses it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, list deployment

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
  install-oauth2-proxy, configure-gateway-authentication, upgrade-istiod,
  get-oauth2-proxy-status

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
  docs/22-Single-Sign-On.md
  https://www.keycloak.org/securing-apps/oidc-layers
  https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html
  https://istio.io/latest/docs/tasks/security/authorization/authz-custom/
  https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview
============================================================
'@
Initialize-Tk @{ Name = 'configure-external-authorization'; Purpose = 'Register OAuth2 Proxy as an external authorizer in Istio''s mesh configuration (Option B, step 2).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('k', 'get', 'namespace', 'aks-istio-system', '-o', 'name'))) {
        Invoke-TkFail @('16', 'AKS manages Istio in this cluster. Its mesh configuration is changed through the shared ConfigMap of the add-on (see docs/08-Azure-AKS-Guide.md), not with Helm. Nothing was changed.')
    }
    if (-not (Test-TkOk @('k', 'get', 'deployment', 'oauth2-proxy', "--namespace=$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkWarn @('OAuth2 Proxy is not installed yet (install-oauth2-proxy). The authorizer is registered anyway; it is only used once a policy refers to it.')
    }
    Invoke-TkCall @('upgrade-istiod', '--values', "$(Get-TkVal 'ROOT')/config/values/istiod.ext-authz.yaml")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Registered. Nothing is protected yet: configure-gateway-authentication --host HOST --service SERVICE creates the policy for one host.')
    }
}

Start-Tk { Invoke-Main }
