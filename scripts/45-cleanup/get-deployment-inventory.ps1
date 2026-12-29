# =============================================================================
# get-deployment-inventory.ps1 - Show what this toolkit has installed in the current cluster, and for which demonstration.
#
# Category  : 45-cleanup (Cleanup)
# Operation : read-only
# Help      : .\get-deployment-inventory.ps1 --help   (or get-deployment-inventory.bat /?)
#
# Generated from registry/45-cleanup.yaml by tools/generate.py.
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
  get-deployment-inventory  (version 1.0.0, category 45-cleanup)

PURPOSE
  Show what this toolkit has installed in the current cluster, and for which
  demonstration.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script reads the
  current demonstration steps and shows them, so you can see what exists and
  how it is doing.

WHEN TO USE
  - You want to see the current demonstration steps.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-deployment-inventory.sh [OPTIONS]
  Windows       get-deployment-inventory.bat [OPTIONS]
  PowerShell    .\get-deployment-inventory.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --demo VALUE          Only entries of this demonstration
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./get-deployment-inventory.sh
    ./get-deployment-inventory.sh --demo complete
    ./get-deployment-inventory.sh --output json
  Windows
    get-deployment-inventory.bat
    get-deployment-inventory.bat --demo complete
    get-deployment-inventory.bat --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The inventory is a file on THIS computer (output/inventory/CONTEXT.tsv,
  one per kubeconfig context). Installations made from another computer are
  not in it.
  'manual' means a script was run directly, not as part of a run-*-demo
  script.
  It records Helm releases. Objects created directly are found by their
  label app.kubernetes.io/managed-by=k8s-platform-toolkit instead.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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
  cleanup-demo, list-helm-releases, cleanup-complete-demo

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
  docs/38-Cleanup-Guide.md
  https://helm.sh/docs/helm/helm_uninstall/
  https://kubernetes.io/docs/concepts/architecture/garbage-collection/
============================================================
'@
Initialize-Tk @{ Name = 'get-deployment-inventory'; Purpose = 'Show what this toolkit has installed in the current cluster, and for which demonstration.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'demo' 'value' '' 'name' 0 'Only entries of this demonstration'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('TIME,DEMONSTRATION,KIND,NAMESPACE,NAME', 'fn', 'tk_inventory_table', "$($Opt['demo'])")
}

Start-Tk { Invoke-Main }
