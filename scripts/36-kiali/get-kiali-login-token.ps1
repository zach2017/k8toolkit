# =============================================================================
# get-kiali-login-token.ps1 - Create a short-lived Kubernetes token for signing in to Kiali and save it to a private file (it is not shown).
#
# Category  : 36-kiali (Kiali (service mesh console))
# Operation : CHANGE (modifies resources)
# Help      : .\get-kiali-login-token.ps1 --help   (or get-kiali-login-token.bat /?)
#
# Generated from registry/36-kiali.yaml by tools/generate.py.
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
  get-kiali-login-token  (version 1.0.0, category 36-kiali)

PURPOSE
  Create a short-lived Kubernetes token for signing in to Kiali and save it
  to a private file (it is not shown).

SIMPLE EXPLANATION
  Kiali is like a live floor plan of the store that shows which departments
  are talking to each other. This script reads the current Kiali views and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Kiali views.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-kiali-login-token.sh --token-file VALUE [OPTIONS]
  Windows       get-kiali-login-token.bat --token-file VALUE [OPTIONS]
  PowerShell    .\get-kiali-login-token.ps1 --token-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --token-file VALUE    File to write the token to (created with owner-only
                        permissions)

OPTIONAL ARGUMENTS
  --duration VALUE      How long the token is valid [default: 1h]
  --service-account VALUE
                        Service account whose token is created [default:
                        kiali]
  --force               Overwrite the file if it exists
  --namespace VALUE     Namespace of the component (default: profile value
                        ISTIO_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./get-kiali-login-token.sh --token-file ./secrets/kiali-token.txt
    ./get-kiali-login-token.sh --token-file ./secrets/kiali-token.txt --duration 30m --force
  Windows
    get-kiali-login-token.bat --token-file .\secrets/kiali-token.txt
    get-kiali-login-token.bat --token-file .\secrets/kiali-token.txt --duration 30m --force

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get serviceaccount <service-account> -o name
  kubectl create token <service-account> --duration=<secs>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The token is requested from the Kubernetes API (TokenRequest) and expires
  by itself; nothing is stored in the cluster.
  The file is written with owner-only permissions and the token never
  appears on the screen or in a log.
  Needs the permission to create tokens for the service account ('create
  serviceaccounts/token').
  For a team, give each person a personal, read-only account instead of
  sharing this one (docs/29-Kiali-and-Tracing.md).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list serviceaccount
  create token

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

RELATED SCRIPTS
  port-forward-kiali, get-kiali-status, get-service-accounts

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
  docs/29-Kiali-and-Tracing.md
  https://kiali.io/docs/installation/installation-guide/install-with-helm/
  https://kiali.io/docs/configuration/authentication/token/
  https://kiali.io/docs/configuration/p8s-jaeger-grafana/
============================================================
'@
Initialize-Tk @{ Name = 'get-kiali-login-token'; Purpose = 'Create a short-lived Kubernetes token for signing in to Kiali and save it to a private file (it is not shown).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'token-file' 'value' '' 'path' 1 'File to write the token to (created with owner-only permissions)'
Add-TkArg 'duration' 'value' '1h' 'duration' 0 'How long the token is valid'
Add-TkArg 'service-account' 'value' 'kiali' 'k8sname' 0 'Service account whose token is created'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite the file if it exists'
Add-TkArg 'namespace' 'value' '@CFG:ISTIO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'serviceaccount', "$($Opt['service-account'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Service account $($Opt['service-account']) was not found in namespace $(Get-TkVal 'NS'). Is Kiali installed (get-kiali-status)?")
    }
    $Opt['secs'] = Get-TkValue @('fn', 'tk_duration_seconds', "$($Opt['duration'])")
    Invoke-TkSaveTo @("$($Opt['token-file'])", 'kn', 'create', 'token', "$($Opt['service-account'])", "--duration=$($Opt['secs'])s")
    Invoke-TkNote @("Token saved to $($Opt['token-file']) (valid for $($Opt['duration'])). Paste its content into Kiali's sign-in page, then delete the file.")
    Invoke-TkNote @('Kiali shows what this service account may see. The token is a credential: do not share or commit it.')
}

Start-Tk { Invoke-Main }
