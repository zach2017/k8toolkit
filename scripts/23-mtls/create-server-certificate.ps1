# =============================================================================
# create-server-certificate.ps1 - Create a private key and a server certificate (with the DNS names and IP addresses clients will use), signed by the demonstration CA.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\create-server-certificate.ps1 --help   (or create-server-certificate.bat /?)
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
  create-server-certificate  (version 1.0.0, category 23-mtls)

PURPOSE
  Create a private key and a server certificate (with the DNS names and IP
  addresses clients will use), signed by the demonstration CA.

SIMPLE EXPLANATION
  A server certificate is the ID card a server shows to every caller. The
  card lists the addresses (names) it is valid for; a caller who dialled
  another address rejects it.

WHEN TO USE
  - You need a new mTLS setting.

USAGE
  Linux/macOS   ./create-server-certificate.sh --name VALUE [OPTIONS]
  Windows       create-server-certificate.bat --name VALUE [OPTIONS]
  PowerShell    .\create-server-certificate.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          File name of the key and certificate (NAME.key,
                        NAME.crt)

OPTIONAL ARGUMENTS
  --common-name VALUE   Name written into the certificate (default: the same
                        as --name)
  --dns-name VALUE      DNS name the server is reached by (repeatable);
                        default: the certificate name
  --ip VALUE            IP address the server is reached by (repeatable)
  --days VALUE          Validity in days [default: 365]
  --output-dir VALUE    Folder for the key and certificate files [default:
                        ./certificates]
  --ca-dir VALUE        Folder that holds ca.crt and ca.key (see
                        create-demo-ca) [default: ./certificates]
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
    ./create-server-certificate.sh --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --dry-run
    ./create-server-certificate.sh --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --output-dir ./certificates/java-mtls --ca-dir ./certificates/java-mtls
  Windows
    create-server-certificate.bat --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --dry-run
    create-server-certificate.bat --name server --dns-name java-mtls-server --dns-name java-mtls-server.demo.svc.cluster.local --output-dir .\certificates/java-mtls --ca-dir .\certificates/java-mtls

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
  Writes NAME.key (PRIVATE), NAME.crt and NAME-fullchain.crt (certificate
  followed by the CA certificate) into the output folder. Existing files are
  kept unless --force is given.
  Rotation: create a new certificate under the same name with --force,
  update the Secret (create-kubernetes-tls-secret) and restart the
  application. Do it before the old one expires
  (verify-certificate-expiration).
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
  create-demo-ca, validate-certificate-chain, verify-certificate-san,
  create-kubernetes-tls-secret, create-java-keystore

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
Initialize-Tk @{ Name = 'create-server-certificate'; Purpose = 'Create a private key and a server certificate (with the DNS names and IP addresses clients will use), signed by the demonstration CA.'; Deps = 'openssl' } $TkHelp
Add-TkArg 'name' 'value' '' 'name' 1 'File name of the key and certificate (NAME.key, NAME.crt)'
Add-TkArg 'common-name' 'value' '' 'str' 0 'Name written into the certificate (default: the same as --name)'
Add-TkArg 'dns-name' 'multi' '' 'str' 0 'DNS name the server is reached by (repeatable); default: the certificate name'
Add-TkArg 'ip' 'multi' '' 'str' 0 'IP address the server is reached by (repeatable)'
Add-TkArg 'days' 'value' '365' 'posint' 0 'Validity in days'
Add-TkArg 'output-dir' 'value' './certificates' 'path' 0 'Folder for the key and certificate files'
Add-TkArg 'ca-dir' 'value' './certificates' 'dir' 0 'Folder that holds ca.crt and ca.key (see create-demo-ca)'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite an existing file'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['common-name']) { $Opt['common-name'] = "$($Opt['name'])" }
    if (-not $Opt['dns-name']) { $Opt['dns-name'] = "$($Opt['name'])" }
    $a = @('server', "$($Opt['output-dir'])", "$($Opt['name'])", "$($Opt['common-name'])", "$($Opt['days'])", "$($Opt['ca-dir'])")
    foreach ($i in (Get-TkItems $Opt['dns-name'])) { $a += "DNS:$($i)" }
    foreach ($i in (Get-TkItems $Opt['ip'])) { $a += "IP:$($i)" }
    Invoke-TkCertLeaf $a
}

Start-Tk { Invoke-Main }
