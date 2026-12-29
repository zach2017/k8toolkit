# =============================================================================
# check-istio-prerequisites.ps1 - Check that this cluster and this computer are ready for a self-managed Istio installation.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\check-istio-prerequisites.ps1 --help   (or check-istio-prerequisites.bat /?)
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
  check-istio-prerequisites  (version 1.0.0, category 20-istio)

PURPOSE
  Check that this cluster and this computer are ready for a self-managed
  Istio installation.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script inspects the Istio components and tells you PASS or FAIL for each
  thing it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-istio-prerequisites.sh [OPTIONS]
  Windows       check-istio-prerequisites.bat [OPTIONS]
  PowerShell    .\check-istio-prerequisites.ps1 [OPTIONS]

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
    ./check-istio-prerequisites.sh
    ./check-istio-prerequisites.sh --output json
  Windows
    check-istio-prerequisites.bat
    check-istio-prerequisites.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/version
  kubectl auth can-i create customresourcedefinitions.apiextensions.k8s.io
  kubectl auth can-i create mutatingwebhookconfigurations.admissionregistration.k8s.io
  kubectl get nodes -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only. Nothing is installed or changed.
  Istio plus the demonstration needs about 2 CPU cores and 4 GiB of memory
  that pods may use.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  create selfsubjectaccessreviews / selfsubjectrulesreviews
  get, list nodes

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
  detect-istio-installation, add-istio-repository, install-istio-base,
  check-helm, check-istioctl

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
Initialize-Tk @{ Name = 'check-istio-prerequisites'; Purpose = 'Check that this cluster and this computer are ready for a self-managed Istio installation.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Istio prerequisites')
    Invoke-TkField @('Pinned Istio version', "$(Get-TkVal 'VER.istio.version')")
    Invoke-TkField @('Kubernetes versions supported by it', "$(Get-TkVal 'VER.istio.k8s')")
    Invoke-TkShow @('Kubernetes version of the cluster', 'fn', 'tk_k8s_server_version')
    Invoke-TkShow @('Istio already present', 'fn', 'tk_component_state', 'istio')
    Invoke-TkSection @('Tools on this computer')
    Invoke-TkCheck @('Helm is installed', 'ok', '', '3', 'Helm was not found. The Istio installation scripts use Helm charts.', 'check-helm install-local-tool', 'fn', 'tk_tool_at_least', 'helm')
    Invoke-TkWcheck @('istioctl is installed', 'ok', '', '3', 'istioctl is optional, but the proxy inspection scripts (get-istio-proxy-status, analyze-istio) need it.', 'check-istioctl', 'fn', 'tk_tool_at_least', 'istioctl')
    Invoke-TkSection @('Cluster')
    Invoke-TkCheck @('The cluster answers', 'ok', '', '4', 'The API server did not answer.', 'check-cluster-access', 'k', 'get', '--raw=/version')
    Invoke-TkCheck @('You may create CustomResourceDefinitions', 'eq', 'yes', '5', 'Installing Istio needs cluster administrator rights (CRDs, cluster roles, admission webhooks).', 'check-user-permission', 'k', 'auth', 'can-i', 'create', 'customresourcedefinitions.apiextensions.k8s.io')
    Invoke-TkCheck @('You may create admission webhooks', 'eq', 'yes', '5', 'Installing istiod creates admission webhooks.', 'check-user-permission', 'k', 'auth', 'can-i', 'create', 'mutatingwebhookconfigurations.admissionregistration.k8s.io')
    Invoke-TkWcheck @('Istio is not managed by the platform (AKS add-on)', 'fail', '', '17', 'AKS already manages Istio in this cluster. Do not install a second one; use the managed mesh.', 'get-aks-istio-status detect-istio-installation', 'fn', 'tk_component_managed', 'istio')
    Invoke-TkWcheck @('No other Istio control plane is installed', 'fail', '', '17', 'An Istio control plane already exists. Upgrade it (upgrade-istiod) instead of installing another one.', 'detect-istio-installation get-istio-version', 'fn', 'tk_component_installed', 'istio')
    Invoke-TkCheck @('At least one node is Ready', 'ge', '1', '15', 'No node is Ready: nothing can be scheduled.', 'get-node-status', 'count', 'ctpl', '{{range .items}}{{range .status.conditions}}{{if and (eq .type "Ready") (eq .status "True")}}x{{"\n"}}{{end}}{{end}}{{end}}', 'nodes')
    Invoke-TkShow @('CPU and memory that pods may use, per node', 'ctpl', '{{range .items}}{{.metadata.name}}: cpu={{.status.allocatable.cpu}} memory={{.status.allocatable.memory}}{{"\n"}}{{end}}', 'nodes')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
