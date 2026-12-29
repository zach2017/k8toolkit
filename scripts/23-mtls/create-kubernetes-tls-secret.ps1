# =============================================================================
# create-kubernetes-tls-secret.ps1 - Create or update a Kubernetes TLS Secret from certificate and key files (optionally with the CA certificate as ca.crt).
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\create-kubernetes-tls-secret.ps1 --help   (or create-kubernetes-tls-secret.bat /?)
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
  create-kubernetes-tls-secret  (version 1.0.0, category 23-mtls)

PURPOSE
  Create or update a Kubernetes TLS Secret from certificate and key files
  (optionally with the CA certificate as ca.crt).

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script creates new mTLS settings from the options you give it.

WHEN TO USE
  - You need a new mTLS setting.

USAGE
  Linux/macOS   ./create-kubernetes-tls-secret.sh --name VALUE --cert-file VALUE --key-file VALUE [OPTIONS]
  Windows       create-kubernetes-tls-secret.bat --name VALUE --cert-file VALUE --key-file VALUE [OPTIONS]
  PowerShell    .\create-kubernetes-tls-secret.ps1 --name VALUE --cert-file VALUE --key-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the Secret
  --cert-file VALUE     Certificate file (PEM)
  --key-file VALUE      Private key file (PEM)

OPTIONAL ARGUMENTS
  --ca-file VALUE       CA certificate to store as ca.crt (needed by servers
                        that check client certificates)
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
    ./create-kubernetes-tls-secret.sh --namespace demo --name java-mtls-server-tls --cert-file ./certificates/java-mtls/server-fullchain.crt --key-file ./certificates/java-mtls/server.key --ca-file ./certificates/java-mtls/ca.crt --dry-run
    ./create-kubernetes-tls-secret.sh --namespace istio-ingress --name demo-tls --cert-file ./certificates/gateway-fullchain.crt --key-file ./certificates/gateway.key
  Windows
    create-kubernetes-tls-secret.bat --namespace demo --name java-mtls-server-tls --cert-file .\certificates/java-mtls/server-fullchain.crt --key-file .\certificates/java-mtls/server.key --ca-file .\certificates/java-mtls/ca.crt --dry-run
    create-kubernetes-tls-secret.bat --namespace istio-ingress --name demo-tls --cert-file .\certificates/gateway-fullchain.crt --key-file .\certificates/gateway.key

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create secret generic <name> --type=kubernetes.io/tls --from-file=tls.crt=<cert-file>
  --from-file=tls.key=<key-file> [--from-file=ca.crt=<ca-file>] --dry-run=client -o yaml | kubectl
  apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The key is read from the file by kubectl; it never appears on a command
  line or in the output.
  A Secret is only base64-encoded, not encrypted: everyone who may read
  Secrets in the namespace can read the key. Limit that with RBAC.
  For the Istio gateway the Secret must be in the namespace of the gateway
  pods; use the full chain (certificate plus CA) as tls.crt.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  openssl, kubectl

REQUIRED PERMISSIONS
  get, create, patch secret

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): openssl, kubectl not found on PATH.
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
  create-server-certificate, configure-java-mtls, create-gateway-tls-secret,
  get-certificate-expiration, create-tls-secret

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
Initialize-Tk @{ Name = 'create-kubernetes-tls-secret'; Purpose = 'Create or update a Kubernetes TLS Secret from certificate and key files (optionally with the CA certificate as ca.crt).'; Deps = 'openssl kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the Secret'
Add-TkArg 'cert-file' 'value' '' 'file' 1 'Certificate file (PEM)'
Add-TkArg 'key-file' 'value' '' 'file' 1 'Private key file (PEM)'
Add-TkArg 'ca-file' 'value' '' 'file' 0 'CA certificate to store as ca.crt (needed by servers that check client certificates)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['days'] = Get-TkValueTry @('fn', 'tk_cert_days_left', "$($Opt['cert-file'])")
    if (-not $Opt['days']) {
        Invoke-TkFail @('12', "No readable certificate in $($Opt['cert-file']) (PEM expected).")
    }
    $a = @("TLS Secret $($Opt['name'])", 'secret', 'generic', "$($Opt['name'])", '--type=kubernetes.io/tls', "--from-file=tls.crt=$($Opt['cert-file'])", "--from-file=tls.key=$($Opt['key-file'])")
    if ($Opt['ca-file']) { $a += "--from-file=ca.crt=$($Opt['ca-file'])" }
    Invoke-TkEnsure $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Secret $($Opt['name']) holds a certificate with $($Opt['days']) day(s) left.")
    }
}

Start-Tk { Invoke-Main }
