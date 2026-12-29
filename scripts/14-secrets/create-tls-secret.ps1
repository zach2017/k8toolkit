# =============================================================================
# create-tls-secret.ps1 - Create or update a TLS Secret from a certificate file and a private key file.
#
# Category  : 14-secrets (Secrets)
# Operation : CHANGE (modifies resources)
# Help      : .\create-tls-secret.ps1 --help   (or create-tls-secret.bat /?)
#
# Generated from registry/14-secrets.yaml by tools/generate.py.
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
  create-tls-secret  (version 1.0.0, category 14-secrets)

PURPOSE
  Create or update a TLS Secret from a certificate file and a private key
  file.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script creates new certificates
  from the options you give it.

WHEN TO USE
  - You need a new certificate.

USAGE
  Linux/macOS   ./create-tls-secret.sh --name VALUE --cert VALUE --key VALUE [OPTIONS]
  Windows       create-tls-secret.bat --name VALUE --cert VALUE --key VALUE [OPTIONS]
  PowerShell    .\create-tls-secret.ps1 --name VALUE --cert VALUE --key VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Secret name
  --cert VALUE          Certificate file in PEM format (include the
                        intermediate certificates)
  --key VALUE           Private key file in PEM format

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
    ./create-tls-secret.sh --namespace istio-ingress --name demo-tls --cert ./certificates/server.crt --key ./certificates/server.key
    ./create-tls-secret.sh --namespace istio-ingress --name demo-tls --cert ./certificates/server.crt --key ./certificates/server.key --dry-run
  Windows
    create-tls-secret.bat --namespace istio-ingress --name demo-tls --cert .\certificates/server.crt --key .\certificates/server.key
    create-tls-secret.bat --namespace istio-ingress --name demo-tls --cert .\certificates/server.crt --key .\certificates/server.key --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create secret tls <name> --cert=<cert> --key=<key> --dry-run=client -o yaml | kubectl
  apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  An Istio gateway reads its TLS Secret from the namespace where the gateway
  pods run.
  Put the server certificate first and the intermediates after it in the
  certificate file.
  Never commit a real private key. The certificates/ folder of this project
  only holds keys generated for the demonstration.
  Base64 is an encoding, not encryption: anyone allowed to read the Secret
  can decode it. Limit access with RBAC (check-user-permission) and prefer
  an external secret manager for production (install-external-secrets,
  install-keyvault-csi-provider).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch secret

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
  create-server-certificate, create-gateway-tls-secret,
  check-certificate-chain, get-secret-keys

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/concepts/configuration/secret/
  https://kubernetes.io/docs/concepts/security/secrets-good-practices/
  https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/
============================================================
'@
Initialize-Tk @{ Name = 'create-tls-secret'; Purpose = 'Create or update a TLS Secret from a certificate file and a private key file.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Secret name'
Add-TkArg 'cert' 'value' '' 'file' 1 'Certificate file in PEM format (include the intermediate certificates)'
Add-TkArg 'key' 'value' '' 'file' 1 'Private key file in PEM format'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkEnsure @("Create or update TLS secret/$($Opt['name']) (private key hidden)", 'secret', 'tls', "$($Opt['name'])", "--cert=$($Opt['cert'])", "--key=$($Opt['key'])")
    Invoke-TkNote @('kubectl checked that the certificate and the private key belong together.')
}

Start-Tk { Invoke-Main }
