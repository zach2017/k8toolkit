# =============================================================================
# verify-istio-gateway.ps1 - Verify stage 3 - the ingress gateway pods are ready and the Service has an address.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\verify-istio-gateway.ps1 --help   (or verify-istio-gateway.bat /?)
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
  verify-istio-gateway  (version 1.0.0, category 20-istio)

PURPOSE
  Verify stage 3 - the ingress gateway pods are ready and the Service has an
  address.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script proves that the Istio components really work as intended, using
  evidence instead of assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-istio-gateway.sh [OPTIONS]
  Windows       verify-istio-gateway.bat [OPTIONS]
  PowerShell    .\verify-istio-gateway.ps1 [OPTIONS]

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
    ./verify-istio-gateway.sh
    ./verify-istio-gateway.sh --output json
  Windows
    verify-istio-gateway.bat
    verify-istio-gateway.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o name
  kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  kubectl get services --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  name
  kubectl get services --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  kubectl get gateways.networking.istio.io --all-namespaces -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A LoadBalancer Service without an address is normal on Kind (no cloud load
  balancer). Use port-forward-ingress-gateway or the NodePort values.
  This check does not send traffic. Use test-gateway-route for that.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list services
  get, list gateways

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
  install-istio-gateway, get-ingress-gateway-status,
  port-forward-ingress-gateway, test-gateway-route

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
Initialize-Tk @{ Name = 'verify-istio-gateway'; Purpose = 'Verify stage 3 - the ingress gateway pods are ready and the Service has an address.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Istio ingress gateway verification')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')")
    Invoke-TkField @('Pod selector', "$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    Invoke-TkCheck @('Gateway pods exist', 'nonempty', '', '6', 'No pod matches the gateway selector. Check ISTIO_GATEWAY_NAMESPACE and ISTIO_GATEWAY_SELECTOR in your profile.', 'install-istio-gateway get-istio-components', 'k', 'get', 'pods', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')", '-o', 'name')
    Invoke-TkCheck @('Every gateway pod is ready', 'empty', '', '15', 'Some gateway pods are not ready. A gateway pod stays unready until it reaches istiod.', 'get-pod-status get-ingress-gateway-logs verify-istiod', 'tpl', $Tpl_not_ready_pods, 'pods', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    Invoke-TkCheck @('A Service selects the gateway', 'nonempty', '', '6', 'No Service for the gateway pods.', 'install-istio-gateway', 'k', 'get', 'services', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')", '-o', 'name')
    Invoke-TkShow @('Service type, address and ports', 'ctpl', '{{range .items}}{{.metadata.name}} type={{.spec.type}} address={{range .status.loadBalancer.ingress}}{{.ip}}{{.hostname}} {{end}}ports={{range .spec.ports}}{{.port}}{{with .nodePort}}:{{.}}{{end}} {{end}}{{"\n"}}{{end}}', 'services', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    Invoke-TkWcheck @('Gateway resources exist', 'nonempty', '', '6', 'No Istio Gateway resource in the cluster: the gateway pod accepts no host yet.', 'install-gateway-config get-istio-gateways', 'k', 'get', 'gateways.networking.istio.io', '--all-namespaces', '-o', 'name')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
