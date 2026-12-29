# =============================================================================
# verify-istio-base.ps1 - Verify stage 1 - the Istio base release is deployed and every Istio CRD is established.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\verify-istio-base.ps1 --help   (or verify-istio-base.bat /?)
#
# Generated from registry/20-istio.yaml by tools/generate.py.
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
  verify-istio-base  (version 1.0.0, category 20-istio)

PURPOSE
  Verify stage 1 - the Istio base release is deployed and every Istio CRD is
  established.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script proves that the Istio components really work as intended, using
  evidence instead of assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-istio-base.sh [OPTIONS]
  Windows       verify-istio-base.bat [OPTIONS]
  PowerShell    .\verify-istio-base.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./verify-istio-base.sh
    ./verify-istio-base.sh --output json
  Windows
    verify-istio-base.bat
    verify-istio-base.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm status <release> --namespace=<istio_namespace> --output=json
  kubectl get customresourcedefinition virtualservices.networking.istio.io -o go-template=<fields>
  kubectl get customresourcedefinition destinationrules.networking.istio.io -o go-template=<fields>
  kubectl get customresourcedefinition gateways.networking.istio.io -o go-template=<fields>
  kubectl get customresourcedefinition serviceentries.networking.istio.io -o go-template=<fields>
  kubectl get customresourcedefinition peerauthentications.security.istio.io -o go-template=<fields>
  kubectl get customresourcedefinition requestauthentications.security.istio.io -o
  go-template=<fields>
  kubectl get customresourcedefinition authorizationpolicies.security.istio.io -o
  go-template=<fields>
  kubectl get customresourcedefinition telemetries.telemetry.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list customresourcedefinition

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  install-istio-base, get-istio-crds, install-istiod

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
'@
Initialize-Tk @{ Name = 'verify-istio-base'; Purpose = 'Verify stage 1 - the Istio base release is deployed and every Istio CRD is established.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_crd_established = (@'
{{range .status.conditions}}{{if eq .type "Established"}}{{.status}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Istio base verification')
    Invoke-TkCheck @("Helm release $(Get-TkVal 'VER.istio.release') is deployed", 'match', 'deployed', '13', 'The base release is missing or not in state ''deployed''.', 'install-istio-base get-helm-release-status', 'h', 'status', "$(Get-TkVal 'VER.istio.release')", "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--output=json')
    Invoke-TkCheck @('CRD virtualservices.networking.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'virtualservices.networking.istio.io')
    Invoke-TkCheck @('CRD destinationrules.networking.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'destinationrules.networking.istio.io')
    Invoke-TkCheck @('CRD gateways.networking.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'gateways.networking.istio.io')
    Invoke-TkCheck @('CRD serviceentries.networking.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'serviceentries.networking.istio.io')
    Invoke-TkCheck @('CRD peerauthentications.security.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'peerauthentications.security.istio.io')
    Invoke-TkCheck @('CRD requestauthentications.security.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'requestauthentications.security.istio.io')
    Invoke-TkCheck @('CRD authorizationpolicies.security.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'authorizationpolicies.security.istio.io')
    Invoke-TkCheck @('CRD telemetries.telemetry.istio.io', 'eq', 'True', '6', 'CRD missing or not established.', 'install-istio-base', 'ctpl', $Tpl_crd_established, 'customresourcedefinition', 'telemetries.telemetry.istio.io')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
