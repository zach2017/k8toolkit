# =============================================================================
# get-service-dns.ps1 - Show the DNS names under which a Service can be reached from inside the cluster.
#
# Category  : 10-services (Services)
# Operation : read-only
# Help      : .\get-service-dns.ps1 --help   (or get-service-dns.bat /?)
#
# Generated from registry/10-services.yaml by tools/generate.py.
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
  get-service-dns  (version 1.0.0, category 10-services)

PURPOSE
  Show the DNS names under which a Service can be reached from inside the
  cluster.

SIMPLE EXPLANATION
  Every Service gets an entry in the cluster's phone book (DNS). The short
  name works like an extension number that only people in the same
  department (namespace) can dial. The long name is the full phone number
  that works from every department.

WHEN TO USE
  - You want to see the current services.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-service-dns.sh --service VALUE [OPTIONS]
  Windows       get-service-dns.bat --service VALUE [OPTIONS]
  PowerShell    .\get-service-dns.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./get-service-dns.sh --namespace demo --service grocery-api
    ./get-service-dns.sh --namespace demo --service grocery-api --output json
  Windows
    get-service-dns.bat --namespace demo --service grocery-api
    get-service-dns.bat --namespace demo --service grocery-api --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get service <service> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The cluster DNS domain is taken from CLUSTER_DNS_DOMAIN in the active
  profile (default cluster.local). Not every cluster uses cluster.local.
  Headless Services resolve to the pod addresses directly; StatefulSet pods
  also get pod-name.service.namespace.svc.DOMAIN.
  From outside the cluster these names do not resolve.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list service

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

RELATED SCRIPTS
  check-dns-resolution, get-cluster-dns-status, get-service-status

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/services-networking/service/
  https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
  https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
============================================================
'@
Initialize-Tk @{ Name = 'get-service-dns'; Purpose = 'Show the DNS names under which a Service can be reached from inside the cluster.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('FORM,DNS-NAME,WORKS-FROM', 'tpl', "{{.metadata.name}}{{`"\t`"}}{{.metadata.name}}{{`"\t`"}}pods in namespace {{.metadata.namespace}} only{{`"\n`"}}service.namespace{{`"\t`"}}{{.metadata.name}}.{{.metadata.namespace}}{{`"\t`"}}any pod in the cluster{{`"\n`"}}service.namespace.svc{{`"\t`"}}{{.metadata.name}}.{{.metadata.namespace}}.svc{{`"\t`"}}any pod in the cluster{{`"\n`"}}fully qualified{{`"\t`"}}{{.metadata.name}}.{{.metadata.namespace}}.svc.$(Get-TkVal 'DOMAIN'){{`"\t`"}}any pod in the cluster (recommended in configuration){{`"\n`"}}", 'service', "$($Opt['service'])")
}

Start-Tk { Invoke-Main }
