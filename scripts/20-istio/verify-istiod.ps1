# =============================================================================
# verify-istiod.ps1 - Verify stage 2 - istiod is running, its Service has endpoints and its admission webhooks exist.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\verify-istiod.ps1 --help   (or verify-istiod.bat /?)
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
  verify-istiod  (version 1.0.0, category 20-istio)

PURPOSE
  Verify stage 2 - istiod is running, its Service has endpoints and its
  admission webhooks exist.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script proves that the Istio components really work as intended, using
  evidence instead of assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-istiod.sh [OPTIONS]
  Windows       verify-istiod.bat [OPTIONS]
  PowerShell    .\verify-istiod.ps1 [OPTIONS]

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
    ./verify-istiod.sh
    ./verify-istiod.sh --output json
  Windows
    verify-istiod.bat
    verify-istiod.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --namespace=<istio_namespace> --selector=app=istiod -o name
  kubectl get deployments --namespace=<istio_namespace> --selector=app=istiod -o
  go-template=<fields>
  kubectl get endpointslices.discovery.k8s.io --namespace=<istio_namespace> --selector=app=istiod -o
  go-template=<fields>
  kubectl get mutatingwebhookconfigurations --selector=app=sidecar-injector -o name
  kubectl get validatingwebhookconfigurations --selector=app=istiod -o name
  kubectl get events --namespace=<istio_namespace> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list endpointslices
  get, list mutatingwebhookconfigurations
  get, list validatingwebhookconfigurations
  get, list events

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
  install-istiod, get-istio-status, get-istio-errors, install-istio-gateway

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
Initialize-Tk @{ Name = 'verify-istiod'; Purpose = 'Verify stage 2 - istiod is running, its Service has endpoints and its admission webhooks exist.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Istio control plane verification')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    Invoke-TkCheck @('An istiod Deployment exists', 'nonempty', '', '6', 'No Deployment with the label app=istiod was found.', 'install-istiod detect-istio-installation', 'k', 'get', 'deployments', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--selector=app=istiod', '-o', 'name')
    Invoke-TkCheck @('Every istiod replica is ready', 'empty', '', '15', 'Some istiod replicas are not ready.', 'get-pod-status get-pod-logs', 'ctpl', '{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--selector=app=istiod')
    Invoke-TkCheck @('The istiod Service has endpoints', 'nonempty', '', '15', 'The Service has no ready endpoints: sidecars cannot fetch configuration.', 'get-service-endpoints', 'ctpl', '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}} {{end}}{{end}}{{end}}{{end}}', 'endpointslices.discovery.k8s.io', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--selector=app=istiod')
    Invoke-TkCheck @('A sidecar injector webhook is registered', 'nonempty', '', '6', 'No MutatingWebhookConfiguration for sidecar injection. Pods will not get sidecars.', 'install-istiod', 'k', 'get', 'mutatingwebhookconfigurations', '--selector=app=sidecar-injector', '-o', 'name')
    Invoke-TkWcheck @('The configuration validation webhook is registered', 'nonempty', '', '6', 'No Istio ValidatingWebhookConfiguration: mistakes in Istio resources are not rejected at apply time.', 'analyze-istio', 'k', 'get', 'validatingwebhookconfigurations', '--selector=app=istiod', '-o', 'name')
    Invoke-TkWcheck @('No warning events in the namespace', 'empty', '', '20', 'There are warning events.', 'get-namespace-events', 'tpl', $Tpl_warn_events, 'events', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    Invoke-TkShow @('Image', 'ctpl', '{{range .items}}{{range .spec.template.spec.containers}}{{.image}} {{end}}{{end}}', 'deployments', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--selector=app=istiod')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
