# =============================================================================
# create-demo-ca.ps1 - Create a private certificate authority (CA) for the demonstration - one key and one self-signed CA certificate.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\create-demo-ca.ps1 --help   (or create-demo-ca.bat /?)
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
  create-demo-ca  (version 1.0.0, category 23-mtls)

PURPOSE
  Create a private certificate authority (CA) for the demonstration - one
  key and one self-signed CA certificate.

SIMPLE EXPLANATION
  A certificate authority is the office that stamps ID cards. Anyone who
  trusts the office's stamp (ca.crt) trusts every card it stamped. Whoever
  holds the stamp itself (ca.key) can make cards for anybody - so the stamp
  stays locked away.

WHEN TO USE
  - You need a new mTLS setting.

USAGE
  Linux/macOS   ./create-demo-ca.sh [OPTIONS]
  Windows       create-demo-ca.bat [OPTIONS]
  PowerShell    .\create-demo-ca.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder for the key and certificate files [default:
                        ./certificates]
  --common-name VALUE   Name written into the CA certificate [default:
                        Kubernetes Platform Toolkit Demo CA]
  --days VALUE          Validity in days [default: 3650]
  --force               Overwrite an existing file
  --dry-run             Preview the change without applying it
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
    ./create-demo-ca.sh --dry-run
    ./create-demo-ca.sh
    ./create-demo-ca.sh --output-dir ./certificates/java-mtls --common-name 'Java mTLS Demo CA'
  Windows
    create-demo-ca.bat --dry-run
    create-demo-ca.bat
    create-demo-ca.bat --output-dir .\certificates/java-mtls --common-name 'Java mTLS Demo CA'

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Writes ca.key (PRIVATE) and ca.crt (public) into the output folder. An
  existing CA is never replaced unless --force is given: a new CA makes all
  certificates of the old one untrusted.
  The private key file is written with owner-only permissions. Never commit
  it, never send it, never put it into a ConfigMap. The project's .gitignore
  excludes the certificates folder.
  These are DEMONSTRATION certificates from a private CA. Browsers and other
  computers do not trust them until you import ca.crt. Use cert-manager or
  your company CA for anything real.

REQUIRED DEPENDENCIES
  openssl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): openssl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-server-certificate, create-client-certificate,
  create-java-truststore, validate-certificate-chain,
  create-gateway-tls-secret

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
Initialize-Tk @{ Name = 'create-demo-ca'; Purpose = 'Create a private certificate authority (CA) for the demonstration - one key and one self-signed CA certificate.'; Deps = 'openssl' } $TkHelp
Add-TkArg 'output-dir' 'value' './certificates' 'path' 0 'Folder for the key and certificate files'
Add-TkArg 'common-name' 'value' 'Kubernetes Platform Toolkit Demo CA' 'str' 0 'Name written into the CA certificate'
Add-TkArg 'days' 'value' '3650' 'posint' 0 'Validity in days'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite an existing file'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkCertCa @("$($Opt['output-dir'])", "$($Opt['common-name'])", "$($Opt['days'])")
}

Start-Tk { Invoke-Main }
