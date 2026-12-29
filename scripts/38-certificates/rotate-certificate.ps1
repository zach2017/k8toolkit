# =============================================================================
# rotate-certificate.ps1 - Replace a Certificate AND its private key now - sets the key rotation policy to Always, then asks cert-manager to issue again.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : CHANGE (modifies resources)
# Help      : .\rotate-certificate.ps1 --help   (or rotate-certificate.bat /?)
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
  rotate-certificate  (version 1.0.0, category 38-certificates)

PURPOSE
  Replace a Certificate AND its private key now - sets the key rotation
  policy to Always, then asks cert-manager to issue again.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script replaces a credential or
  certificate with a fresh one.

WHEN TO USE
  - On a schedule, or after a suspected leak.

USAGE
  Linux/macOS   ./rotate-certificate.sh --name VALUE [OPTIONS]
  Windows       rotate-certificate.bat --name VALUE [OPTIONS]
  PowerShell    .\rotate-certificate.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the Certificate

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
    ./rotate-certificate.sh --namespace istio-ingress --name demo-gateway --dry-run
    ./rotate-certificate.sh --namespace istio-ingress --name demo-gateway
  Windows
    rotate-certificate.bat --namespace istio-ingress --name demo-gateway --dry-run
    rotate-certificate.bat --namespace istio-ingress --name demo-gateway

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get certificates.cert-manager.io <name> -o name
  kubectl get certificates.cert-manager.io <name> -o go-template=<fields>
  kubectl patch certificates.cert-manager.io <name> --type=merge --patch-file=<tmp>/rotation.json
  (adds --dry-run=server with --dry-run)
  kubectl patch certificates.cert-manager.io <name> --subresource=status --type=json
  --patch-file=<tmp>/renew.json (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Use it after a key may have leaked. The old certificate stays technically
  valid until it expires: a CA can only withdraw it through revocation,
  which cert-manager's CA issuer does not offer.
  How it works: the script sets the condition 'Issuing' on the Certificate's
  status, which is exactly what 'cmctl renew' does. cert-manager then
  requests a new certificate and swaps the Secret's content.
  The Istio gateway loads the new Secret by itself. Applications that read
  the Secret as files or environment variables need a restart or their own
  reload.
  Needs cert-manager (install-cert-manager) and the right to patch
  certificates/status.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list certificates
  patch certificates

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
  get-certificates, describe-certificate, check-certificate-expiration,
  get-certificate-requests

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
Initialize-Tk @{ Name = 'rotate-certificate'; Purpose = 'Replace a Certificate AND its private key now - sets the key rotation policy to Always, then asks cert-manager to issue again.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the Certificate'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rotation_patch = (@'
{"spec": {"privateKey": {"rotationPolicy": "Always"}}}
'@) -replace "`r", ''

$Tpl_renew_replace = (@'
[{"op": "replace", "path": "/status/conditions/%{idx}", "value": {"type": "Issuing", "status": "True", "reason": "ManuallyTriggered", "message": "Re-issuance requested with the k8s-platform-toolkit", "lastTransitionTime": %{now|q}}}]
'@) -replace "`r", ''

$Tpl_renew_add = (@'
[{"op": "add", "path": "/status/conditions/-", "value": {"type": "Issuing", "status": "True", "reason": "ManuallyTriggered", "message": "Re-issuance requested with the k8s-platform-toolkit", "lastTransitionTime": %{now|q}}}]
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'certificates.cert-manager.io', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Certificate $($Opt['name']) was not found in namespace $(Get-TkVal 'NS'). TLS Secrets without a Certificate object are not managed by cert-manager: replace them with create-gateway-tls-secret or create-kubernetes-tls-secret.")
    }
    $Opt['conds'] = Get-TkValueTry @('tpl', '{{with .status}}{{with .conditions}}{{len .}}{{end}}{{end}}', 'certificates.cert-manager.io', "$($Opt['name'])")
    if (-not $Opt['conds']) {
        Invoke-TkFail @('15', "Certificate $($Opt['name']) has no status yet: it was never issued, so there is nothing to renew. Look at describe-certificate for the reason.")
    }
    $Opt['idx'] = Get-TkValueTry @('tpl', '{{range $i, $c := .status.conditions}}{{if eq $c.type "Issuing"}}{{$i}}{{end}}{{end}}', 'certificates.cert-manager.io', "$($Opt['name'])")
    $Opt['now'] = "$(Get-TkVal 'NOW')"
    $Opt['rot'] = 'yes'
    if ($Opt['rot']) {
        Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/rotation.json", $Tpl_rotation_patch)
        Invoke-TkMutate @("Set the private key rotation policy of certificate/$($Opt['name']) to Always", 'patch', 'certificates.cert-manager.io', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/rotation.json")
    }
    if ($Opt['idx']) {
        Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/renew.json", $Tpl_renew_replace)
    } else {
        Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/renew.json", $Tpl_renew_add)
    }
    Invoke-TkMutate @("Ask cert-manager to issue certificate/$($Opt['name']) again", 'patch', 'certificates.cert-manager.io', "$($Opt['name'])", '--subresource=status', '--type=json', "--patch-file=$(Get-TkVal 'TMP')/renew.json")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Requested. cert-manager writes the new certificate into the same Secret: get-certificates --namespace $(Get-TkVal 'NS'), describe-certificate --namespace $(Get-TkVal 'NS') --name $($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
