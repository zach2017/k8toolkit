# =============================================================================
# get-optional-components.ps1 - Show which optional components this toolkit knows and which of them are installed in the cluster.
#
# Category  : 48-optional-components (Optional components)
# Operation : read-only
# Help      : .\get-optional-components.ps1 --help   (or get-optional-components.bat /?)
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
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
  get-optional-components  (version 1.0.0, category 48-optional-components)

PURPOSE
  Show which optional components this toolkit knows and which of them are
  installed in the cluster.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script reads
  the current optional components and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current optional components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-optional-components.sh [OPTIONS]
  Windows       get-optional-components.bat [OPTIONS]
  PowerShell    .\get-optional-components.ps1 [OPTIONS]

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
    ./get-optional-components.sh
    ./get-optional-components.sh --output json
  Windows
    get-optional-components.bat
    get-optional-components.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm list --all-namespaces --no-headers
  kubectl get deployments --all-namespaces --selector=app.kubernetes.io/name in
  (rabbitmq,redis),app.kubernetes.io/managed-by=k8s-platform-toolkit -o go-template=<fields>
  kubectl get kafkas.kafka.strimzi.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  '(unavailable ...)' on a line means the component's objects do not exist
  in this cluster - it is simply not installed.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list kafkas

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
  install-rabbitmq, install-external-secrets, install-argocd,
  install-metrics-server, install-cert-manager, get-cluster-addons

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
  docs/36-Production-Readiness.md
  https://www.rabbitmq.com/docs
  https://external-secrets.io/latest/
  https://strimzi.io/documentation/
  https://argo-cd.readthedocs.io/en/stable/
============================================================
'@
Initialize-Tk @{ Name = 'get-optional-components'; Purpose = 'Show which optional components this toolkit knows and which of them are installed in the cluster.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Optional components')
    Invoke-TkShow @('Metrics Server', 'fn', 'tk_component_state', 'metrics-server')
    Invoke-TkShow @('cert-manager', 'fn', 'tk_component_state', 'cert-manager')
    Invoke-TkShow @('Gateway API CRDs', 'fn', 'tk_component_state', 'gateway-api')
    Invoke-TkShow @('Monitoring stack', 'fn', 'tk_component_state', 'monitoring')
    Invoke-TkEvidence @('Helm releases of optional components (name, namespace, revision, updated, status, chart, app version)', 'grep', '(external-secrets|csi-secrets-store|keda-add-ons-http|strimzi|loki|tempo|argo-cd|jenkins|opensearch|openldap|jaeger|opentelemetry|oauth2-proxy|kiali|metrics-server|cert-manager)', 'h', 'list', '--all-namespaces', '--no-headers')
    Invoke-TkEvidence @('RabbitMQ and Redis installed by the toolkit (namespace/name, ready)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}  ready {{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app.kubernetes.io/name in (rabbitmq,redis),app.kubernetes.io/managed-by=k8s-platform-toolkit')
    Invoke-TkEvidence @('Kafka clusters', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}{{"\n"}}{{end}}', 'kafkas.kafka.strimzi.io', '--all-namespaces')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
