# =============================================================================
# check-java-readiness.ps1 - Check that every pod of one application is Ready and that its Service has endpoints.
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : read-only
# Help      : .\check-java-readiness.ps1 --help   (or check-java-readiness.bat /?)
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
  check-java-readiness  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Check that every pod of one application is Ready and that its Service has
  endpoints.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script inspects
  the Java applications and tells you PASS or FAIL for each thing it looked
  at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-java-readiness.sh --name VALUE [OPTIONS]
  Windows       check-java-readiness.bat --name VALUE [OPTIONS]
  PowerShell    .\check-java-readiness.ps1 --name VALUE [OPTIONS]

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
    ./check-java-readiness.sh --namespace demo --name java-api-server
    ./check-java-readiness.sh --namespace demo --name java-api-server --output json
  Windows
    check-java-readiness.bat --namespace demo --name java-api-server
    check-java-readiness.bat --namespace demo --name java-api-server --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <name> -o name
  kubectl get deployment <name> -o go-template=<fields>
  kubectl get pods --selector=app.kubernetes.io/name=<name> -o go-template=<fields>
  kubectl get endpointslices.discovery.k8s.io --selector=kubernetes.io/service-name=<name> -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This check only reads Kubernetes objects; it needs no test pod.
  check-java-health asks the application itself.
  During a rolling update a short time with fewer Ready pods is normal.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment
  get, list pods
  get, list endpointslices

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
  check-java-health, get-java-application-status, get-service-endpoints,
  diagnose-probe-failure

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
Initialize-Tk @{ Name = 'check-java-readiness'; Purpose = 'Check that every pod of one application is Ready and that its Service has endpoints.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ready_of = (@'
{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}
'@) -replace "`r", ''

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @("Readiness of $($Opt['name'])")
    Invoke-TkCheck @('The Deployment exists', 'ok', '', '6', "$($Opt['name']) is not deployed in this namespace.", 'get-java-application-status', 'kn', 'get', 'deployment', "$($Opt['name'])", '-o', 'name')
    Invoke-TkShow @('Ready pods / wanted pods', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['name'])")
    Invoke-TkCheck @('All wanted pods are Ready', 'match', '^([1-9][0-9]*)/\1$', '15', 'Not every pod is Ready. A pod is Ready when /actuator/health/readiness answers 200.', 'get-java-application-status get-java-application-logs diagnose-probe-failure', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['name'])")
    Invoke-TkWcheck @('No pod is Running but not Ready', 'empty', '', '15', 'The container runs but its readiness probe fails: the application is still starting or reports a problem.', 'get-java-application-logs diagnose-probe-failure', 'tpl', $Tpl_not_ready_pods, 'pods', "--selector=app.kubernetes.io/name=$($Opt['name'])")
    Invoke-TkCheck @('The Service has ready endpoints', 'nonempty', '', '15', 'No pod stands behind the Service, so every request fails (503 at the gateway).', 'get-service-endpoints diagnose-service diagnose-503', 'tpl', '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}} {{end}}{{end}}{{end}}{{end}}', 'endpointslices.discovery.k8s.io', "--selector=kubernetes.io/service-name=$($Opt['name'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
