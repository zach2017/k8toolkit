# =============================================================================
# get-kafka-status.ps1 - Show the state of the Kafka clusters that Strimzi manages - readiness, version, listeners and pods.
#
# Category  : 48-optional-components (Optional components)
# Operation : read-only
# Help      : .\get-kafka-status.ps1 --help   (or get-kafka-status.bat /?)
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
  get-kafka-status  (version 1.0.0, category 48-optional-components)

PURPOSE
  Show the state of the Kafka clusters that Strimzi manages - readiness,
  version, listeners and pods.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script reads
  the current optional components and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current optional components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-kafka-status.sh [OPTIONS]
  Windows       get-kafka-status.bat [OPTIONS]
  PowerShell    .\get-kafka-status.ps1 [OPTIONS]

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
    ./get-kafka-status.sh
    ./get-kafka-status.sh --output json
  Windows
    get-kafka-status.bat
    get-kafka-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition kafkas.kafka.strimzi.io -o name
  kubectl get kafkas.kafka.strimzi.io --namespace=<kns> -o name
  kubectl get kafkas.kafka.strimzi.io --namespace=<kns> -o go-template=<fields>
  kubectl get pods --namespace=<kns> -o go-template=<fields>
  kubectl get persistentvolumeclaims --namespace=<kns> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, list kafkas
  get, list pods
  get, list persistentvolumeclaims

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
  install-kafka, get-strimzi-status, uninstall-kafka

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
Initialize-Tk @{ Name = 'get-kafka-status'; Purpose = 'Show the state of the Kafka clusters that Strimzi manages - readiness, version, listeners and pods.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pod_rows = (@'
{{range .items}}{{.metadata.name}}  {{.status.phase}}  restarts {{range .status.containerStatuses}}{{.restartCount}} {{end}} {{range .spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['kns'] = "$(Get-TkVal 'VER.kafka.namespace')"
    Invoke-TkLreport @('Kafka status')
    Invoke-TkField @('Namespace', "$($Opt['kns'])")
    Invoke-TkCheck @('The Kafka CRD is installed', 'ok', '', '6', 'The Strimzi operator is not installed.', 'install-strimzi', 'k', 'get', 'customresourcedefinition', 'kafkas.kafka.strimzi.io', '-o', 'name')
    Invoke-TkCheck @('A Kafka cluster exists', 'nonempty', '', '6', 'No Kafka object in the namespace.', 'install-kafka', 'k', 'get', 'kafkas.kafka.strimzi.io', "--namespace=$($Opt['kns'])", '-o', 'name')
    Invoke-TkCheck @('Every Kafka cluster is Ready', 'empty', '', '15', 'Kafka clusters that are not Ready. Right after creation that is normal for a few minutes.', 'get-strimzi-status get-strimzi-errors', 'ctpl', '{{range .items}}{{$n := .metadata.name}}{{$r := "Unknown"}}{{$m := "no status yet"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{$r = .status}}{{end}}{{if eq .type "NotReady"}}{{$m = .message}}{{end}}{{end}}{{if ne $r "True"}}{{$n}}: {{$m}}{{"\n"}}{{end}}{{end}}', 'kafkas.kafka.strimzi.io', "--namespace=$($Opt['kns'])")
    Invoke-TkEvidence @('Clusters (name, Kafka version, listeners)', 'ctpl', '{{range .items}}{{.metadata.name}}  {{.status.kafkaVersion}}  {{range .status.listeners}}{{.name}}={{.bootstrapServers}} {{end}}{{"\n"}}{{end}}', 'kafkas.kafka.strimzi.io', "--namespace=$($Opt['kns'])")
    Invoke-TkEvidence @('Pods', 'ctpl', $Tpl_pod_rows, 'pods', "--namespace=$($Opt['kns'])")
    Invoke-TkEvidence @('Volume claims', 'ctpl', '{{range .items}}{{.metadata.name}}  {{.status.phase}}  {{.spec.resources.requests.storage}}{{"\n"}}{{end}}', 'persistentvolumeclaims', "--namespace=$($Opt['kns'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
