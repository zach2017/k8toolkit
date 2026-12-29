# =============================================================================
# get-cluster-role-bindings.ps1 - List ClusterRoleBindings (without the built-in 'system:' bindings by default) and their subjects.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : read-only
# Help      : .\get-cluster-role-bindings.ps1 --help   (or get-cluster-role-bindings.bat /?)
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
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
  get-cluster-role-bindings  (version 1.0.0, category 15-rbac)

PURPOSE
  List ClusterRoleBindings (without the built-in 'system:' bindings by
  default) and their subjects.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script reads the current
  permission rules and shows them, so you can see what exists and how it is
  doing.

WHEN TO USE
  - You are reviewing who has cluster-wide permissions.
  - Before granting cluster-admin to anyone: see who already has it.

USAGE
  Linux/macOS   ./get-cluster-role-bindings.sh [OPTIONS]
  Windows       get-cluster-role-bindings.bat [OPTIONS]
  PowerShell    .\get-cluster-role-bindings.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --include-system      Also list the built-in bindings whose names start
                        with system:
  --role VALUE          Only bindings that grant this ClusterRole, for
                        example cluster-admin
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
    ./get-cluster-role-bindings.sh
    ./get-cluster-role-bindings.sh --role cluster-admin
    ./get-cluster-role-bindings.sh --include-system --output json
  Windows
    get-cluster-role-bindings.bat
    get-cluster-role-bindings.bat --role cluster-admin
    get-cluster-role-bindings.bat --include-system --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get clusterrolebindings -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list clusterrolebindings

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
  get-cluster-roles, create-cluster-role-binding, generate-security-report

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/reference/access-authn-authz/rbac/
  https://kubernetes.io/docs/reference/access-authn-authz/authorization/
  https://kubernetes.io/docs/concepts/security/rbac-good-practices/
============================================================
'@
Initialize-Tk @{ Name = 'get-cluster-role-bindings'; Purpose = 'List ClusterRoleBindings (without the built-in ''system:'' bindings by default) and their subjects.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'include-system' 'flag' '' '' 0 'Also list the built-in bindings whose names start with system:'
Add-TkArg 'role' 'value' '' 'str' 0 'Only bindings that grant this ClusterRole, for example cluster-admin'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['role']) {
        Invoke-TkTable @('NAME,ROLE,SUBJECTS,AGE:age', 'ctpl', "{{range .items}}{{if eq .roleRef.name `"$($Opt['role'])`"}}{{.metadata.name}}{{`"\t`"}}{{.roleRef.name}}{{`"\t`"}}{{range .subjects}}{{.kind}}:{{if .namespace}}{{.namespace}}/{{end}}{{.name}} {{end}}{{`"\t`"}}{{.metadata.creationTimestamp}}{{`"\n`"}}{{end}}{{end}}", 'clusterrolebindings')
    } elseif ($Opt['include-system']) {
        Invoke-TkTable @('NAME,ROLE,SUBJECTS,AGE:age', 'ctpl', '{{range .items}}{{.metadata.name}}{{"\t"}}{{.roleRef.name}}{{"\t"}}{{range .subjects}}{{.kind}}:{{if .namespace}}{{.namespace}}/{{end}}{{.name}} {{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}', 'clusterrolebindings')
    } else {
        Invoke-TkTable @('NAME,ROLE,SUBJECTS,AGE:age', 'ctpl', '{{range .items}}{{if ne (printf "%.7s" .metadata.name) "system:"}}{{.metadata.name}}{{"\t"}}{{.roleRef.name}}{{"\t"}}{{range .subjects}}{{.kind}}:{{if .namespace}}{{.namespace}}/{{end}}{{.name}} {{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}{{end}}', 'clusterrolebindings')
    }
}

Start-Tk { Invoke-Main }
