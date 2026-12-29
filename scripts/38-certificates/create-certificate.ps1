# =============================================================================
# create-certificate.ps1 - Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : CHANGE (modifies resources)
# Help      : .\create-certificate.ps1 --help   (or create-certificate.bat /?)
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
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
  create-certificate  (version 1.0.0, category 38-certificates)

PURPOSE
  Ask cert-manager for a certificate - creates a Certificate object; the
  result lands in a TLS Secret and is renewed automatically.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script creates new certificates
  from the options you give it.

WHEN TO USE
  - You need a new certificate.

USAGE
  Linux/macOS   ./create-certificate.sh --name VALUE --issuer VALUE [OPTIONS]
  Windows       create-certificate.bat --name VALUE --issuer VALUE [OPTIONS]
  PowerShell    .\create-certificate.ps1 --name VALUE --issuer VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the Certificate
  --issuer VALUE        Issuer or ClusterIssuer that signs it

OPTIONAL ARGUMENTS
  --secret-name VALUE   Secret to write the certificate and key to (default:
                        NAME-tls)
  --dns-name VALUE      DNS name the certificate is valid for (repeatable)
  --ip-address VALUE    IP address the certificate is valid for (repeatable)
  --common-name VALUE   Subject common name (optional; names belong in
                        --dns-name)
  --issuer-kind VALUE   Kind of the issuer [default: Issuer]
  --days VALUE          Lifetime of each certificate in days [default: 90]
  --renew-days VALUE    Renew this many days before expiry [default: 30]
  --key-algorithm VALUE Algorithm of the private key [default: ECDSA]
  --client              Also allow use as a client certificate (mutual TLS)
  --client-only         Use as a client certificate only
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
    ./create-certificate.sh --namespace demo --name shop --dns-name shop.demo.local --issuer demo-ca --dry-run
    ./create-certificate.sh --namespace demo --name shop --dns-name shop.demo.local --dns-name www.shop.demo.local --issuer demo-ca
    ./create-certificate.sh --namespace demo --name java-mtls-client --common-name java-mtls-client --client-only --issuer platform-ca --issuer-kind ClusterIssuer --days 30 --renew-days 10
  Windows
    create-certificate.bat --namespace demo --name shop --dns-name shop.demo.local --issuer demo-ca --dry-run
    create-certificate.bat --namespace demo --name shop --dns-name shop.demo.local --dns-name www.shop.demo.local --issuer demo-ca
    create-certificate.bat --namespace demo --name java-mtls-client --common-name java-mtls-client --client-only --issuer platform-ca --issuer-kind ClusterIssuer --days 30 --renew-days 10

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition certificates.cert-manager.io -o name
  kubectl get clusterissuers.cert-manager.io <issuer> -o name
  kubectl get issuers.cert-manager.io <issuer> -o name
  kubectl apply -f <generated manifest: Certificate>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The Secret (type kubernetes.io/tls) holds tls.crt, tls.key and - for CA
  issuers - ca.crt. cert-manager renews it --renew-days before expiry and
  creates a NEW private key each time (rotationPolicy Always).
  Applications must reload the Secret after a renewal. The Istio gateway
  does that by itself; a Java application that reads a mounted keystore
  needs a restart or a reload mechanism.
  Browsers check the DNS names (SANs), never the common name.
  Needs cert-manager (install-cert-manager).
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, list clusterissuers
  get, list issuers
  get, create, patch certificate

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
  get-certificates, describe-certificate, check-certificate-chain,
  renew-certificate, create-gateway-certificate, create-ca-issuer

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
  docs/30-Certificate-Management.md
  https://cert-manager.io/docs/
  https://cert-manager.io/docs/usage/certificate/
  https://cert-manager.io/docs/configuration/ca/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/
============================================================
'@
Initialize-Tk @{ Name = 'create-certificate'; Purpose = 'Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the Certificate'
Add-TkArg 'secret-name' 'value' '' 'k8sname' 0 'Secret to write the certificate and key to (default: NAME-tls)'
Add-TkArg 'dns-name' 'multi' '' 'str' 0 'DNS name the certificate is valid for (repeatable)'
Add-TkArg 'ip-address' 'multi' '' 'str' 0 'IP address the certificate is valid for (repeatable)'
Add-TkArg 'common-name' 'value' '' 'str' 0 'Subject common name (optional; names belong in --dns-name)'
Add-TkArg 'issuer' 'value' '' 'k8sname' 1 'Issuer or ClusterIssuer that signs it'
Add-TkArg 'issuer-kind' 'value' 'Issuer' 'enum:Issuer,ClusterIssuer' 0 'Kind of the issuer'
Add-TkArg 'days' 'value' '90' 'posint' 0 'Lifetime of each certificate in days'
Add-TkArg 'renew-days' 'value' '30' 'posint' 0 'Renew this many days before expiry'
Add-TkArg 'key-algorithm' 'value' 'ECDSA' 'enum:ECDSA,RSA' 0 'Algorithm of the private key'
Add-TkArg 'client' 'flag' '' '' 0 'Also allow use as a client certificate (mutual TLS)'
Add-TkArg 'client-only' 'flag' '' '' 0 'Use as a client certificate only'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_certificate = (@'
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  secretName: %{secret-name}
  commonName: %{common-name|q} #?common-name
  duration: %{duration}
  renewBefore: %{renew-before}
  privateKey:
    algorithm: %{key-algorithm}
    size: %{key-size|int}
    rotationPolicy: Always
  usages:
    - digital signature
    - key encipherment
    - server auth #?!client-only
    - client auth #?client|client-only
  dnsNames: #?dns-name
    - %{item|q} #*dns-name
  ipAddresses: #?ip-address
    - %{item|q} #*ip-address
  issuerRef:
    name: %{issuer}
    kind: %{issuer-kind}
    group: cert-manager.io
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'certificates.cert-manager.io', '-o', 'name'))) {
        Invoke-TkFail @('6', 'cert-manager is not installed (no Certificate CRD). Run install-cert-manager first.')
    }
    if ((-not $Opt['dns-name']) -and (-not $Opt['ip-address']) -and (-not $Opt['common-name'])) {
        Invoke-TkFail @('2', 'Give at least one --dns-name (or --ip-address, or --common-name for a client certificate).')
    }
    if (-not $Opt['secret-name']) { $Opt['secret-name'] = "$($Opt['name'])-tls" }
    Invoke-TkLimit @("$($Opt['days'])", '--days', '3650', '1')
    Invoke-TkLimit @("$($Opt['renew-days'])", '--renew-days', '3649', '1')
    $Opt['duration'] = ''
    $Opt['renew-before'] = ''
    if ([int]$global:TkOpt['renew-days'] -ge [int]$global:TkOpt['days']) { Stop-Tk $global:TkE.Args "--renew-days ($($global:TkOpt['renew-days'])) must be smaller than --days ($($global:TkOpt['days']))." }
    $global:TkOpt['duration'] = [string]([int]$global:TkOpt['days'] * 24) + 'h'; $global:TkOpt['renew-before'] = [string]([int]$global:TkOpt['renew-days'] * 24) + 'h'
    $Opt['key-size'] = '256'
    if ("$($Opt['key-algorithm'])" -ceq 'RSA') {
        $Opt['key-size'] = '2048'
    }
    if ("$($Opt['issuer-kind'])" -ceq 'ClusterIssuer') {
        if (-not (Test-TkOk @('k', 'get', 'clusterissuers.cert-manager.io', "$($Opt['issuer'])", '-o', 'name'))) {
            Invoke-TkWarn @("ClusterIssuer $($Opt['issuer']) does not exist yet: the certificate stays pending until it does.")
        }
    } else {
        if (-not (Test-TkOk @('kn', 'get', 'issuers.cert-manager.io', "$($Opt['issuer'])", '-o', 'name'))) {
            Invoke-TkWarn @("Issuer $($Opt['issuer']) does not exist in namespace $(Get-TkVal 'NS') yet: the certificate stays pending until it does.")
        }
    }
    Invoke-TkApply @($Tpl_certificate)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("cert-manager now issues it (seconds for a CA issuer). Check: get-certificates --namespace $(Get-TkVal 'NS'), then check-certificate-chain --namespace $(Get-TkVal 'NS') --secret $($Opt['secret-name'])")
    }
}

Start-Tk { Invoke-Main }
