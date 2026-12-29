#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# configure-demo-hosts.sh - Show the hosts-file lines that make the demonstration host names point to the ingress gateway (nothing is changed).
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : read-only
# Help      : ./configure-demo-hosts.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='configure-demo-hosts'
TK_PURPOSE='Show the hosts-file lines that make the demonstration host names point to the ingress gateway (nothing is changed).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  configure-demo-hosts  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Show the hosts-file lines that make the demonstration host names point to
  the ingress gateway (nothing is changed).

SIMPLE EXPLANATION
  The hosts file is your computer's private phone book. A line in it makes a
  made-up name such as app.demo.local point to an address of your choice,
  without any DNS server.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-demo-hosts.sh [OPTIONS]
  Windows       configure-demo-hosts.bat [OPTIONS]
  PowerShell    .\configure-demo-hosts.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --address VALUE       Address the names should point to (default: the
                        gateway's load balancer address, else 127.0.0.1)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./configure-demo-hosts.sh
    ./configure-demo-hosts.sh --address 127.0.0.1
  Windows
    configure-demo-hosts.bat
    configure-demo-hosts.bat --address 127.0.0.1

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
  Remove the lines again when you are done (cleanup-demo-hosts shows them).
  On a real cluster use real DNS records instead.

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
  port-forward-ingress-gateway, test-gateway-route,
  get-ingress-gateway-status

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
TK_HELP_EOF

tk_begin
tk_arg address value '' 'str' 0 'Address the names should point to (default: the gateway'\''s load balancer address, else 127.0.0.1)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  if [ -z "${OPT_ADDRESS}" ]; then
    OPT_ADDRESS="$(tk_get_try fn tk_gateway_address)"
  fi
  if [ -z "${OPT_ADDRESS}" ]; then
    OPT_ADDRESS=127.0.0.1
    tk_note 'The gateway has no load balancer address; using 127.0.0.1. Run port-forward-ingress-gateway and use port 8443 in the browser.'
  fi
  tk_say '# Kubernetes Platform Toolkit demonstration hosts'
  tk_say "${OPT_ADDRESS} $(tk_value 'CFG.HOME_HOST') $(tk_value 'CFG.APPLICATION_HOST') $(tk_value 'CFG.API_HOST') $(tk_value 'CFG.ADMIN_HOST') $(tk_value 'CFG.KEYCLOAK_HOST') $(tk_value 'CFG.GRAFANA_HOST') $(tk_value 'CFG.KIALI_HOST')"
  tk_note ''
  tk_note 'Add the two lines above to your hosts file yourself (administrator rights needed):'
  tk_note '  Linux and macOS : /etc/hosts'
  tk_note '  Windows         : C:\\Windows\\System32\\drivers\\etc\\hosts   (edit with Notepad started as administrator)'
  tk_note 'This script does not edit the file: the toolkit never changes your operating system.'
}

tk_run main
