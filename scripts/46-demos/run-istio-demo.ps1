# =============================================================================
# run-istio-demo.ps1 - Install the service mesh with a gateway and an HTTPS route to the home page (or reuse an existing Istio).
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : .\run-istio-demo.ps1 --help   (or run-istio-demo.bat /?)
#
# Generated from registry/46-demos.yaml by tools/generate.py.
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
  run-istio-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Install the service mesh with a gateway and an HTTPS route to the home
  page (or reuse an existing Istio).

SIMPLE EXPLANATION
  Istio gives the building a reception desk (the gateway) and a guard in
  front of every room (the sidecar). Visitors enter through the reception
  only; the guards make sure rooms talk to each other on protected lines.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-istio-demo.sh [OPTIONS]
  Windows       run-istio-demo.bat [OPTIONS]
  PowerShell    .\run-istio-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --start-at VALUE      Begin at this step id
  --stop-after VALUE    Stop after this step id
  --skip VALUE          Comma-separated step ids to skip
  --resume              Skip steps that already completed
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./run-istio-demo.sh --namespace demo --profile kind --dry-run
    ./run-istio-demo.sh --namespace demo --profile kind
    ./run-istio-demo.sh --namespace demo --resume
  Windows
    run-istio-demo.bat --namespace demo --profile kind --dry-run
    run-istio-demo.bat --namespace demo --profile kind
    run-istio-demo.bat --namespace demo --resume

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  step context: check-cluster-connectivity
  step detect: detect-istio-installation
  kubectl get namespace aks-istio-system -o name
  kubectl get deployment istiod --namespace=<istio_namespace> -o name
  step istio-base: install-istio-base
  step istiod: install-istiod
  kubectl get deployments --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector>
  -o name
  step gateway: install-istio-gateway
  step namespace: create-namespace --namespace <ns>
  step injection: enable-sidecar-injection --namespace <ns>
  step demo-ca: create-demo-ca --output-dir <root>/certificates
  step gateway-cert: create-server-certificate --name gateway --output-dir <root>/certificates
  --ca-dir <root>/certificates --dns-name <home_host> --dns-name <application_host> --dns-name
  <api_host> --dns-name <admin_host> --dns-name <keycloak_host> --dns-name <grafana_host> --dns-name
  <kiali_host>
  step gateway-tls: create-gateway-tls-secret --cert-file <root>/certificates/gateway-fullchain.crt
  --key-file <root>/certificates/gateway.key
  step gateway-config: install-gateway-config
  ... and 2 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  Components that are already installed are reused and not recorded as part
  of the demonstration; cleanup-demo will not remove them.
  --dry-run passes through every step: nothing is changed.
  The private key of the demonstration CA stays in the certificates folder
  on this computer. It is for demonstrations only.
  On AKS with the Istio add-on nothing is installed; the add-on's gateway is
  used (set ISTIO_GATEWAY_NAMESPACE and ISTIO_GATEWAY_SELECTOR in your
  profile).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, list deployment
  get, list deployments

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  run-complete-demo, run-mtls-demo, install-istiod, install-gateway-config,
  configure-demo-hosts, cleanup-demo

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
'@
Initialize-Tk @{ Name = 'run-istio-demo'; Purpose = 'Install the service mesh with a gateway and an HTTPS route to the home page (or reuse an existing Istio).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'start-at' 'value' '' 'name' 0 'Begin at this step id'
Add-TkArg 'stop-after' 'value' '' 'name' 0 'Stop after this step id'
Add-TkArg 'skip' 'value' '' 'str' 0 'Comma-separated step ids to skip'
Add-TkArg 'resume' 'flag' '' '' 0 'Skip steps that already completed'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkStepsBegin @('istio')
    Invoke-TkStep @('context', 'Check the connection to the cluster', 'check-cluster-connectivity')
    Invoke-TkStep @('detect', 'Look for an existing Istio', 'detect-istio-installation')
    if ((Test-TkOk @('k', 'get', 'namespace', 'aks-istio-system', '-o', 'name'))) {
        Invoke-TkNote @('AKS manages Istio in this cluster: it is reused. Nothing is installed.')
    } elseif ((Test-TkOk @('k', 'get', 'deployment', 'istiod', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkNote @("Istio is already installed in namespace $(Get-TkVal 'CFG.ISTIO_NAMESPACE'): it is reused.")
    } else {
        Invoke-TkStep @('istio-base', 'Install the Istio base chart (CRDs)', 'install-istio-base')
        Invoke-TkStep @('istiod', 'Install the Istio control plane', 'install-istiod')
    }
    $Opt['gateway'] = Get-TkValueTry @('k', 'get', 'deployments', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')", '-o', 'name')
    if ($Opt['gateway']) {
        Invoke-TkNote @("An ingress gateway is already running in namespace $(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE'): it is reused.")
    } else {
        Invoke-TkStep @('gateway', 'Install the Istio ingress gateway', 'install-istio-gateway')
    }
    Invoke-TkStep @('namespace', "Create the namespace $(Get-TkVal 'NS')", 'create-namespace', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('injection', "Switch on sidecar injection for $(Get-TkVal 'NS')", 'enable-sidecar-injection', '--namespace', "$(Get-TkVal 'NS')")
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$(Get-TkVal 'ROOT')/certificates/ca.crt"))) {
        Invoke-TkStep @('demo-ca', 'Create the demonstration certificate authority', 'create-demo-ca', '--output-dir', "$(Get-TkVal 'ROOT')/certificates")
    }
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$(Get-TkVal 'ROOT')/certificates/gateway.key"))) {
        Invoke-TkStep @('gateway-cert', 'Create the certificate of the gateway', 'create-server-certificate', '--name', 'gateway', '--output-dir', "$(Get-TkVal 'ROOT')/certificates", '--ca-dir', "$(Get-TkVal 'ROOT')/certificates", '--dns-name', "$(Get-TkVal 'CFG.HOME_HOST')", '--dns-name', "$(Get-TkVal 'CFG.APPLICATION_HOST')", '--dns-name', "$(Get-TkVal 'CFG.API_HOST')", '--dns-name', "$(Get-TkVal 'CFG.ADMIN_HOST')", '--dns-name', "$(Get-TkVal 'CFG.KEYCLOAK_HOST')", '--dns-name', "$(Get-TkVal 'CFG.GRAFANA_HOST')", '--dns-name', "$(Get-TkVal 'CFG.KIALI_HOST')")
    }
    Invoke-TkStep @('gateway-tls', 'Store the gateway certificate as a Secret', 'create-gateway-tls-secret', '--cert-file', "$(Get-TkVal 'ROOT')/certificates/gateway-fullchain.crt", '--key-file', "$(Get-TkVal 'ROOT')/certificates/gateway.key")
    Invoke-TkStep @('gateway-config', 'Create the Gateway (HTTPS for the demonstration hosts)', 'install-gateway-config')
    Invoke-TkStep @('routes', 'Create the routes to the applications', 'install-istio-routing', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('verify', 'Check the mesh', 'get-istio-status')
    Invoke-TkStepsEnd @()
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Applications deployed BEFORE injection was switched on need a restart to get a sidecar: restart-injected-deployment.')
        Invoke-TkNote @("Make the host names known on this computer: configure-demo-hosts. Then open https://$(Get-TkVal 'CFG.HOME_HOST') (the browser warns until you trust certificates/ca.crt).")
    }
}

Start-Tk { Invoke-Main }
