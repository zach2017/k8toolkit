# =============================================================================
# diagnose-image-pull.ps1 - Diagnose images that cannot be downloaded - which image, the registry's answer, and the pull credentials.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-image-pull.ps1 --help   (or diagnose-image-pull.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-image-pull  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose images that cannot be downloaded - which image, the registry's
  answer, and the pull credentials.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-image-pull.sh [OPTIONS]
  Windows       diagnose-image-pull.bat [OPTIONS]
  PowerShell    .\diagnose-image-pull.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Look at this pod only (default: every pod in the
                        namespace)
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
    ./diagnose-image-pull.sh --namespace demo
    ./diagnose-image-pull.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde
  Windows
    diagnose-image-pull.bat --namespace demo
    diagnose-image-pull.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods [<sel>] -o go-template=<fields>
  kubectl get secrets -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Compare the two secret lists: a pull secret that a pod names but that does
  not exist is ignored silently by Kubernetes.
  On Azure AKS attach the registry to the cluster (see
  docs/08-Azure-AKS-Guide.md) instead of using pull secrets.
  In an air-gapped cluster every image must come from the internal registry
  (docs/35-Air-Gapped-Installation.md).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list secrets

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
  get-image-pull-errors, create-registry-secret, load-image-into-kind,
  check-registry-access, diagnose-pod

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-image-pull'; Purpose = 'Diagnose images that cannot be downloaded - which image, the registry''s answer, and the pull credentials.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Look at this pod only (default: every pod in the namespace)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_imagepull = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = ''
    if ($Opt['pod']) {
        $Opt['sel'] = "--field-selector=metadata.name=$($Opt['pod'])"
    }
    Invoke-TkReport @('Image pull diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    $a = @('No image fails to download', 'empty', '', '15', '''not found'' or ''manifest unknown'': the name or tag is wrong. ''unauthorized'' or ''denied'': the registry needs credentials. ''no such host'' or a timeout: the registry cannot be reached from the nodes. ErrImageNeverPull: the image must already be on the node (on Kind: load-image-into-kind).', 'create-registry-secret load-image-into-kind check-registry-access', 'tpl', $Tpl_imagepull, 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkCheck $a
    $a = @('Images and pull policy (pod/container: image, policy)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$n}}/{{.name}}: {{.image}}, {{.imagePullPolicy}}{{"\n"}}{{end}}{{end}}', 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkEvidence $a
    $a = @('Pull secrets the pods name (pod: secrets)', 'tpl', '{{range .items}}{{if .spec.imagePullSecrets}}{{.metadata.name}}: {{range .spec.imagePullSecrets}}{{.name}} {{end}}{{"\n"}}{{end}}{{end}}', 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkEvidence $a
    Invoke-TkEvidence @('Registry credential Secrets that exist in the namespace', 'tpl', '{{range .items}}{{if eq .type "kubernetes.io/dockerconfigjson"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'secrets')
    $a = @('No pod uses the tag ''latest'' or no tag', 'empty', '', '20', '''latest'' means ''whatever is newest today'': nodes can run different versions and a restart can change the software.', 'get-pod-images', 'grep', '(:latest$|: ([^ ]*/)?[^/:@ ]+$)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$n}}/{{.name}}: {{.image}}{{"\n"}}{{end}}{{end}}', 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkWcheck $a
    Invoke-TkWcheck @('No warning events about images', 'empty', '', '20', 'What the kubelet reported while pulling.', 'get-pod-events', 'last', '8', 'grep', '(pull|Pull|image|Image)', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
