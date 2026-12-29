# =============================================================================
# get-workload-identity.ps1 - List the pods of a namespace with their service account and the mesh identity (SPIFFE ID) that follows from it.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : .\get-workload-identity.ps1 --help   (or get-workload-identity.bat /?)
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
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
  get-workload-identity  (version 1.0.0, category 23-mtls)

PURPOSE
  List the pods of a namespace with their service account and the mesh
  identity (SPIFFE ID) that follows from it.

SIMPLE EXPLANATION
  A workload's identity in the mesh is its service account, written as a
  web-style name: spiffe://cluster.local/ns/demo/sa/java-api-server. It is
  the name on the badge; authorization rules use exactly this name.

WHEN TO USE
  - You want to see the current mTLS settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-workload-identity.sh [OPTIONS]
  Windows       get-workload-identity.bat [OPTIONS]
  PowerShell    .\get-workload-identity.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --trust-domain VALUE  Trust domain of the mesh [default: cluster.local]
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
    ./get-workload-identity.sh --namespace demo
    ./get-workload-identity.sh --namespace demo --output json
  Windows
    get-workload-identity.bat --namespace demo
    get-workload-identity.bat --namespace demo --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The identity is only REAL for pods with a sidecar (column SIDECAR): the
  sidecar holds the certificate that proves it. get-spiffe-identity reads
  the name from the certificate itself.
  Pods that share a service account share an identity. Give each application
  its own service account (the toolkit's chart does).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  get-spiffe-identity, get-proxy-certificates, allow-service-account,
  get-service-accounts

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
'@
Initialize-Tk @{ Name = 'get-workload-identity'; Purpose = 'List the pods of a namespace with their service account and the mesh identity (SPIFFE ID) that follows from it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'trust-domain' 'value' 'cluster.local' 'host' 0 'Trust domain of the mesh'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('POD,SERVICE-ACCOUNT,MESH-IDENTITY,SIDECAR', 'tpl', "{{range .items}}{{.metadata.name}}{{`"\t`"}}{{or .spec.serviceAccountName `"default`"}}{{`"\t`"}}spiffe://$($Opt['trust-domain'])/ns/{{.metadata.namespace}}/sa/{{or .spec.serviceAccountName `"default`"}}{{`"\t`"}}{{`$has := false}}{{range .spec.containers}}{{if eq .name `"istio-proxy`"}}{{`$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name `"istio-proxy`"}}{{`$has = true}}{{end}}{{end}}{{if `$has}}yes{{else}}no{{end}}{{`"\n`"}}{{end}}", 'pods')
}

Start-Tk { Invoke-Main }
