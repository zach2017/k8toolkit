# =============================================================================
# get-proxy-certificates.ps1 - List the certificates of one pod's sidecar with identity, validity and days left.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : .\get-proxy-certificates.ps1 --help   (or get-proxy-certificates.bat /?)
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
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
  get-proxy-certificates  (version 1.0.0, category 23-mtls)

PURPOSE
  List the certificates of one pod's sidecar with identity, validity and
  days left.

SIMPLE EXPLANATION
  A mesh certificate is a day pass, not a passport: by default it is valid
  for 24 hours and the sidecar fetches a new one long before it runs out.
  That is certificate rotation, and it needs no restart.

WHEN TO USE
  - You want to see the current mTLS settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-proxy-certificates.sh --pod VALUE [OPTIONS]
  Windows       get-proxy-certificates.bat --pod VALUE [OPTIONS]
  PowerShell    .\get-proxy-certificates.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./get-proxy-certificates.sh --namespace demo --pod java-api-server-7c9d8b6f5-abcde
    ./get-proxy-certificates.sh --namespace demo --pod java-api-server-7c9d8b6f5-abcde --output json
  Windows
    get-proxy-certificates.bat --namespace demo --pod java-api-server-7c9d8b6f5-abcde
    get-proxy-certificates.bat --namespace demo --pod java-api-server-7c9d8b6f5-abcde --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  KIND workload is the pod's own badge; root is the mesh's certificate
  authority that every badge is checked against.
  DAYS-LEFT 0 on the workload line is normal: the certificate lives for 24
  hours.
  If the workload certificate is close to expiry and not renewed, the
  sidecar has lost contact with istiod (get-istio-proxy-status).

REQUIRED DEPENDENCIES
  kubectl, jq
  jq is needed by the Bash version only; PowerShell reads JSON natively.

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl, jq not found on PATH.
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

RELATED SCRIPTS
  get-spiffe-identity, get-istio-certificates, get-certificate-expiration,
  verify-mtls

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
'@
Initialize-Tk @{ Name = 'get-proxy-certificates'; Purpose = 'List the certificates of one pod''s sidecar with identity, validity and days left.'; Deps = 'kubectl jq' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('KIND,IDENTITY,VALID-FROM,EXPIRES,DAYS-LEFT', 'fn', 'tk_proxy_certs', "$(Get-TkVal 'NS')", "$($Opt['pod'])")
}

Start-Tk { Invoke-Main }
