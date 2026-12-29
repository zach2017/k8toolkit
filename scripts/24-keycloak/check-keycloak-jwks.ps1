# =============================================================================
# check-keycloak-jwks.ps1 - Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\check-keycloak-jwks.ps1 --help   (or check-keycloak-jwks.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  check-keycloak-jwks  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check that a realm publishes its token-signing keys and that workloads
  inside the cluster can download them.

SIMPLE EXPLANATION
  Keycloak signs every token with a private key and publishes the matching
  public key. Anyone who checks tokens - an API, an Istio sidecar -
  downloads that public key first. If the download fails, every token looks
  forged.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-jwks.sh [OPTIONS]
  Windows       check-keycloak-jwks.bat [OPTIONS]
  PowerShell    .\check-keycloak-jwks.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod for the in-cluster download
                        (deploy-curl-test-pod); skipped when it does not
                        exist [default: profile TEST_POD_NAME]
  --from-namespace VALUE
                        Namespace of that test pod [default: profile
                        DEMO_NAMESPACE]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
  --output-file VALUE   Save the result to this file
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
    ./check-keycloak-jwks.sh
    ./check-keycloak-jwks.sh --realm demorealm --from-pod tk-mesh-test
  Windows
    check-keycloak-jwks.bat
    check-keycloak-jwks.bat --realm demorealm --from-pod tk-mesh-test

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> --namespace=<from-namespace> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  istiod downloads the keys for RequestAuthentication and is NOT in the
  mesh: with STRICT mutual TLS on Keycloak it needs the exception that
  allow-keycloak-jwks creates.
  Keys rotate. Validators cache them and fetch again when they meet an
  unknown key id (kid).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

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

RELATED SCRIPTS
  check-keycloak-discovery, allow-keycloak-jwks, check-jwks,
  create-request-authentication, diagnose-jwt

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
'@
Initialize-Tk @{ Name = 'check-keycloak-jwks'; Purpose = 'Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod for the in-cluster download (deploy-curl-test-pod); skipped when it does not exist'
Add-TkArg 'from-namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of that test pod'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['url'] = "http://keycloak.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080/realms/$($Opt['realm'])/protocol/openid-connect/certs"
    Invoke-TkReport @('Keycloak signing keys (JWKS)')
    Invoke-TkField @('Realm', "$($Opt['realm'])")
    Invoke-TkField @('In-cluster key address', "$($Opt['url'])")
    Invoke-TkCheck @('The realm publishes at least one key', 'nonempty', '', '15', 'No signing key: Keycloak cannot issue tokens for this realm.', 'list-keycloak-realms get-keycloak-logs', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'jwks', "$($Opt['realm'])")
    Invoke-TkStat @('Published keys', 'jwksKeys', 'count', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'jwks', "$($Opt['realm'])")
    if ((Test-TkOk @('k', 'get', 'pod', "$($Opt['from-pod'])", "--namespace=$($Opt['from-namespace'])", '-o', 'name'))) {
        Invoke-TkCheck @("A workload in namespace $($Opt['from-namespace']) can download the keys", 'eq', '200', '11', 'The download failed from inside the cluster. 000: mutual TLS or a NetworkPolicy blocks the call; 404: wrong realm; 503: Keycloak has no ready pod.', 'allow-keycloak-jwks get-mtls-status get-network-policies', 'fn', 'tk_pod_http', "$($Opt['from-namespace'])", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", '', '10')
    } else {
        Invoke-TkSkip @("A workload in namespace $($Opt['from-namespace']) can download the keys", "test pod $($Opt['from-pod']) not found (deploy-curl-test-pod --namespace $($Opt['from-namespace']))")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
