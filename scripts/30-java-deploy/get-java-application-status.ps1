# =============================================================================
# get-java-application-status.ps1 - Show whether one application is deployed and healthy - release, image, pods, restarts and recent problems.
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : read-only
# Help      : .\get-java-application-status.ps1 --help   (or get-java-application-status.bat /?)
#
# Generated from registry/30-java-deploy.yaml by tools/generate.py.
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
  get-java-application-status  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Show whether one application is deployed and healthy - release, image,
  pods, restarts and recent problems.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script reads the
  current Java applications and shows them, so you can see what exists and
  how it is doing.

WHEN TO USE
  - You want to see the current Java applications.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-java-application-status.sh --name VALUE [OPTIONS]
  Windows       get-java-application-status.bat --name VALUE [OPTIONS]
  PowerShell    .\get-java-application-status.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./get-java-application-status.sh --namespace demo --name java-api-server
    ./get-java-application-status.sh --namespace demo --name java-api-server --output json
    ./get-java-application-status.sh --namespace demo --name java-web-client --output html --output-file ./reports/java-web-client.html
  Windows
    get-java-application-status.bat --namespace demo --name java-api-server
    get-java-application-status.bat --namespace demo --name java-api-server --output json
    get-java-application-status.bat --namespace demo --name java-web-client --output html --output-file .\reports/java-web-client.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm status <name> --namespace=<ns> -o json
  kubectl get deployment <name> -o name
  kubectl get deployment <name> -o go-template=<fields>
  kubectl get pods --selector=app.kubernetes.io/name=<name> -o go-template=<fields>
  kubectl get events --field-selector=type=Warning,involvedObject.kind=Pod -o go-template=<fields>
  kubectl get service <name> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Ready means the readiness probe of the application
  (/actuator/health/readiness on the management port) answers.
  The check of warning events covers all pods of the namespace; the pod
  names tell you which application is meant.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment
  get, list pods
  get, list events
  get, list service

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-java-application-logs, get-java-application-errors, check-java-health,
  get-deployment-status, diagnose-deployment, diagnose-java-startup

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
  docs/23-Java25-Spring-Boot.md
  https://helm.sh/docs/helm/helm_upgrade/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://docs.spring.io/spring-boot/reference/actuator/endpoints.html
============================================================
'@
Initialize-Tk @{ Name = 'get-java-application-status'; Purpose = 'Show whether one application is deployed and healthy - release, image, pods, restarts and recent problems.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_images_of = (@'
{{range .spec.template.spec.containers}}{{.name}}={{.image}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_ready_of = (@'
{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}
'@) -replace "`r", ''

$Tpl_pod_states = (@'
{{range .items}}{{.metadata.name}}: {{.status.phase}}{{range .status.containerStatuses}} [{{.name}} ready={{.ready}} restarts={{.restartCount}}{{if .state.waiting}} waiting={{.state.waiting.reason}}{{end}}{{if .state.terminated}} terminated={{.state.terminated.reason}}{{end}}]{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_bad_containers = (@'
{{range $p := .items}}{{range .status.containerStatuses}}{{if or (and .state.waiting (ne .state.waiting.reason "ContainerCreating") (ne .state.waiting.reason "PodInitializing")) (and .state.terminated (ne .state.terminated.reason "Completed"))}}{{$p.metadata.name}}/{{.name}}: {{if .state.waiting}}{{.state.waiting.reason}}{{with .state.waiting.message}} - {{printf "%.120s" .}}{{end}}{{else}}{{.state.terminated.reason}} (exit {{.state.terminated.exitCode}}){{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @("Java application $($Opt['name'])")
    Invoke-TkCheck @('The Helm release exists', 'ok', '', '6', "$($Opt['name']) is not installed in this namespace.", 'list-helm-releases get-helm-release-status', 'h', 'status', "$($Opt['name'])", "--namespace=$(Get-TkVal 'NS')", '-o', 'json')
    if ((Test-TkOk @('kn', 'get', 'deployment', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkShow @('Image', 'tpl', $Tpl_images_of, 'deployment', "$($Opt['name'])")
        Invoke-TkShow @('Ready pods / wanted pods', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['name'])")
        Invoke-TkCheck @('All wanted pods are Ready', 'match', '^([1-9][0-9]*)/\1$', '15', 'Not every pod is Ready (or the Deployment is scaled to zero). Look at the pod states below and at the logs.', 'get-java-application-logs get-java-application-errors diagnose-deployment', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['name'])")
        Invoke-TkEvidence @('Pods', 'tpl', $Tpl_pod_states, 'pods', "--selector=app.kubernetes.io/name=$($Opt['name'])")
        Invoke-TkWcheck @('No container is waiting or stopped with an error', 'empty', '', '15', 'A container cannot start or keeps crashing. ImagePullBackOff: the image is not reachable (load-java-image-kind, push-java-docker-image). CrashLoopBackOff: read the logs; a missing client secret or certificate stops the start with a clear message.', 'get-java-application-logs diagnose-crashloop diagnose-image-pull', 'tpl', $Tpl_bad_containers, 'pods', "--selector=app.kubernetes.io/name=$($Opt['name'])")
        Invoke-TkWcheck @('No warning events for its pods', 'empty', '', '15', 'Kubernetes reported problems (failed probes, scheduling, image pulls).', 'get-deployment-events diagnose-probe-failure', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning,involvedObject.kind=Pod')
        Invoke-TkShow @('Service ports', 'tpl', '{{range .spec.ports}}{{.name}}={{.port}} {{end}}', 'service', "$($Opt['name'])")
    } else {
        Invoke-TkSkip @('Deployment', "not found - deploy it with deploy-$($Opt['name'])")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
