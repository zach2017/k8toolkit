# =============================================================================
# run-cronjob.ps1 - Start a Job right now from the template of a CronJob.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : .\run-cronjob.ps1 --help   (or run-cronjob.bat /?)
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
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
  run-cronjob  (version 1.0.0, category 06-deployments)

PURPOSE
  Start a Job right now from the template of a CronJob.

SIMPLE EXPLANATION
  Workloads are the different kinds of staffing plans in the store:
  permanent counters, one-off tasks and scheduled chores. This script runs a
  sequence of steps.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-cronjob.sh --name VALUE [OPTIONS]
  Windows       run-cronjob.bat --name VALUE [OPTIONS]
  PowerShell    .\run-cronjob.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          CronJob name

OPTIONAL ARGUMENTS
  --job-name VALUE      Name for the new Job (default:
                        NAME-manual-TIMESTAMP)
  --wait                Wait until the Job completes
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./run-cronjob.sh --namespace demo --name nightly-report
    ./run-cronjob.sh --namespace demo --name nightly-report --wait --dry-run
  Windows
    run-cronjob.bat --namespace demo --name nightly-report
    run-cronjob.bat --namespace demo --name nightly-report --wait --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create job <job-name> --from=cronjob/<name> (adds --dry-run=server with --dry-run)
  kubectl wait --for=condition=complete job/<job-name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The schedule of the CronJob is not changed. The manual Job runs once, in
  addition to the scheduled runs.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  create job
  get, watch job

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-cronjobs, get-jobs, suspend-cronjob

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'run-cronjob'; Purpose = 'Start a Job right now from the template of a CronJob.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'CronJob name'
Add-TkArg 'job-name' 'value' '' 'k8sname' 0 'Name for the new Job (default: NAME-manual-TIMESTAMP)'
Add-TkArg 'wait' 'flag' '' '' 0 'Wait until the Job completes'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['job-name']) { $Opt['job-name'] = "$($Opt['name'])-manual-$(Get-TkVal 'STAMPLOWER')" }
    Invoke-TkMutate @("Create job/$($Opt['job-name']) from cronjob/$($Opt['name'])", 'create', 'job', "$($Opt['job-name'])", "--from=cronjob/$($Opt['name'])")
    if (($Opt['wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkWait @('--for=condition=complete', "job/$($Opt['job-name'])")
    }
}

Start-Tk { Invoke-Main }
