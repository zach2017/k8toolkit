# =============================================================================
# check-sidecar-injection.ps1 - Check whether a namespace is set up for sidecar injection and whether its pods really have sidecars.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\check-sidecar-injection.ps1 --help   (or check-sidecar-injection.bat /?)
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
  check-sidecar-injection  (version 1.0.0, category 20-istio)

PURPOSE
  Check whether a namespace is set up for sidecar injection and whether its
  pods really have sidecars.

SIMPLE EXPLANATION
  Injection is the rule 'every new employee in this department gets a
  security escort (the sidecar)'. The rule only applies to people who start
  AFTER it was made, which is why existing pods must be restarted.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-sidecar-injection.sh [OPTIONS]
  Windows       check-sidecar-injection.bat [OPTIONS]
  PowerShell    .\check-sidecar-injection.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-sidecar-injection.sh --namespace demo
    ./check-sidecar-injection.sh --namespace demo --output json
  Windows
    check-sidecar-injection.bat --namespace demo
    check-sidecar-injection.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get mutatingwebhookconfigurations --selector=app=sidecar-injector -o name
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespace
  get, list mutatingwebhookconfigurations
  get, list pods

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
  enable-sidecar-injection, restart-injected-deployment, verify-sidecars,
  get-istio-proxies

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
Initialize-Tk @{ Name = 'check-sidecar-injection'; Purpose = 'Check whether a namespace is set up for sidecar injection and whether its pods really have sidecars.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Sidecar injection check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Label istio-injection', 'ctpl', '{{with index .metadata.labels "istio-injection"}}{{.}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Label istio.io/rev', 'ctpl', '{{with index .metadata.labels "istio.io/rev"}}{{.}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The namespace is labelled for injection', 'nonempty', '', '8', 'Neither istio-injection=enabled nor istio.io/rev is set: new pods get no sidecar.', 'enable-sidecar-injection', 'ctpl', '{{if eq (index .metadata.labels "istio-injection") "enabled"}}enabled{{end}}{{with index .metadata.labels "istio.io/rev"}}{{.}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The namespace is not in ambient mode as well', 'ne', 'ambient', '17', 'The namespace is labelled for ambient mode AND for sidecars. Use one data plane only.', 'disable-sidecar-injection', 'ctpl', '{{with index .metadata.labels "istio.io/dataplane-mode"}}{{.}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('A sidecar injector webhook exists', 'nonempty', '', '6', 'No injector webhook: istiod is missing or broken.', 'verify-istiod', 'k', 'get', 'mutatingwebhookconfigurations', '--selector=app=sidecar-injector', '-o', 'name')
    Invoke-TkWcheck @('Every running pod has a sidecar', 'empty', '', '20', 'These pods have no istio-proxy container. They were created before injection was enabled, or they opt out with sidecar.istio.io/inject=false. Restart them to inject.', 'restart-injected-deployment', 'tpl', '{{range $p := .items}}{{if eq .status.phase "Running"}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}', 'pods')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
