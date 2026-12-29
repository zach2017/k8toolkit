#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# download-required-tools.sh - Show where to download each command-line tool and how to verify it (the toolkit does not download programs for you).
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : ./download-required-tools.sh --help
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='download-required-tools'
TK_PURPOSE='Show where to download each command-line tool and how to verify it (the toolkit does not download programs for you).'
TK_DEPS=''
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  download-required-tools  (version 1.0.0, category 47-airgap)

PURPOSE
  Show where to download each command-line tool and how to verify it (the
  toolkit does not download programs for you).

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  downloads the offline artifacts to this computer.

WHEN TO USE
  - You are preparing an offline bundle.
  - You want to inspect something before installing it.

USAGE
  Linux/macOS   ./download-required-tools.sh [OPTIONS]
  Windows       download-required-tools.bat [OPTIONS]
  PowerShell    .\download-required-tools.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./download-required-tools.sh
  Windows
    download-required-tools.bat

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Pick the file for the right operating system AND processor (amd64 or
  arm64).
  After copying, check-prerequisites confirms versions.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  list-required-tools, check-prerequisites, install-local-tool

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
  docs/35-Air-Gapped-Installation.md
  https://helm.sh/docs/topics/registries/
  https://docs.docker.com/reference/cli/docker/image/save/
  https://istio.io/latest/docs/setup/install/helm/
============================================================
TK_HELP_EOF

tk_begin
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_say 'The toolkit does not download or install programs: software should come onto a computer on purpose, from its official source, and be verified.'
  tk_say ''
  tk_say "  kubectl $(tk_value 'VER.kubectl.version')   https://kubernetes.io/docs/tasks/tools/                (checksum file next to each binary)"
  tk_say "  helm $(tk_value 'VER.helm.version')       https://github.com/helm/helm/releases                  (.sha256sum and signature files)"
  tk_say "  kind $(tk_value 'VER.kind.version')      https://github.com/kubernetes-sigs/kind/releases       (.sha256sum files)"
  tk_say "  istioctl $(tk_value 'VER.istio.version')  https://github.com/istio/istio/releases                (.sha256 files)"
  tk_say "  JDK $(tk_value 'VER.java.jdk_build')  https://adoptium.net/temurin/releases/?version=25      (checksum and signature files)"
  tk_say '  jq, yq, openssl, curl: from your operating system'\''s package repository'
  tk_say ''
  tk_say 'Steps: download the file and its checksum on a computer with internet access, compare them (sha256sum -c, Get-FileHash),'
  tk_say 'carry both into the restricted network, compare again, then put the program on the PATH. See docs/35-Air-Gapped-Installation.md.'
}

tk_run main
