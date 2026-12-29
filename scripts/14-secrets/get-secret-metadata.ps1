# =============================================================================
# get-secret-metadata.ps1 - Show the type, labels, owner and key names of one Secret (values are never shown).
#
# Category  : 14-secrets (Secrets)
# Operation : read-only
# Help      : .\get-secret-metadata.ps1 --help   (or get-secret-metadata.bat /?)
#
# Generated from registry/14-secrets.yaml by tools/generate.py.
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
  get-secret-metadata  (version 1.0.0, category 14-secrets)

PURPOSE
  Show the type, labels, owner and key names of one Secret (values are never
  shown).

SIMPLE EXPLANATION
  A Secret is like the safe in the back office: it holds keys and codes. In
  Kubernetes the contents are only encoded (base64), not encrypted, so treat
  access to it like access to the safe. This script reads the current
  Secrets and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Secrets.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-secret-metadata.sh --secret VALUE [OPTIONS]
  Windows       get-secret-metadata.bat --secret VALUE [OPTIONS]
  PowerShell    .\get-secret-metadata.ps1 --secret VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --secret VALUE        Secret name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./get-secret-metadata.sh --namespace demo --secret demo-credentials
    ./get-secret-metadata.sh --namespace demo --secret demo-credentials --output json
  Windows
    get-secret-metadata.bat --namespace demo --secret demo-credentials
    get-secret-metadata.bat --namespace demo --secret demo-credentials --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get secret <secret> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the NAMES of annotations are shown: the 'last-applied-configuration'
  annotation can contain the secret data itself.
  No secret value is printed, logged or placed on a command line by this
  script.
  Base64 is an encoding, not encryption: anyone allowed to read the Secret
  can decode it. Limit access with RBAC (check-user-permission) and prefer
  an external secret manager for production (install-external-secrets,
  install-keyvault-csi-provider).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret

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
  get-secret-keys, get-secrets, check-secret-exists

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
  https://kubernetes.io/docs/concepts/configuration/secret/
  https://kubernetes.io/docs/concepts/security/secrets-good-practices/
  https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/
============================================================
'@
Initialize-Tk @{ Name = 'get-secret-metadata'; Purpose = 'Show the type, labels, owner and key names of one Secret (values are never shown).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'secret' 'value' '' 'k8sname' 1 'Secret name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
Name{{"\t"}}{{.metadata.name}}{{"\n"}}Namespace{{"\t"}}{{.metadata.namespace}}{{"\n"}}Type{{"\t"}}{{.type}}{{"\n"}}Created{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}Immutable{{"\t"}}{{.immutable}}{{"\n"}}Owner{{"\t"}}{{range .metadata.ownerReferences}}{{.kind}}/{{.name}} {{end}}{{"\n"}}Labels{{"\t"}}{{range $k, $v := .metadata.labels}}{{$k}}={{$v}} {{end}}{{"\n"}}Annotation-names{{"\t"}}{{range $k, $v := .metadata.annotations}}{{$k}} {{end}}{{"\n"}}Keys{{"\t"}}{{range $k, $v := .data}}{{$k}} {{end}}{{"\n"}}Helm-release{{"\t"}}{{with .metadata.labels}}{{index . "owner"}}{{end}}{{with .metadata.annotations}}{{index . "meta.helm.sh/release-name"}}{{end}}{{"\n"}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkTable @('FIELD,VALUE', 'tpl', $Tpl_rows, 'secret', "$($Opt['secret'])")
}

Start-Tk { Invoke-Main }
