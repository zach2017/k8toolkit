#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-internal-registry.sh - Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : ./check-internal-registry.sh --help
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-internal-registry'
TK_PURPOSE='Check that an internal registry is configured, that the toolkit'\''s own test images point at it, and - optionally - that this computer can pull from it.'
TK_DEPS='docker'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-internal-registry  (version 1.0.0, category 47-airgap)

PURPOSE
  Check that an internal registry is configured, that the toolkit's own test
  images point at it, and - optionally - that this computer can pull from
  it.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  inspects the offline artifacts and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-internal-registry.sh [OPTIONS]
  Windows       check-internal-registry.bat [OPTIONS]
  PowerShell    .\check-internal-registry.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --registry VALUE      Internal registry (and path), for example
                        registry.internal.example.com/mirror [default:
                        profile REGISTRY_HOST]
  --test-image VALUE    Image in the internal registry to pull as a test,
                        for example REGISTRY/curlimages/curl:8.24.0
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./check-internal-registry.sh --profile airgap
    ./check-internal-registry.sh --registry registry.internal.example.com/mirror --test-image registry.internal.example.com/mirror/curlimages/curl:8.24.0
  Windows
    check-internal-registry.bat --profile airgap
    check-internal-registry.bat --registry registry.internal.example.com/mirror --test-image registry.internal.example.com/mirror/curlimages/curl:8.24.0

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker pull --quiet <test-image>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Nothing in the cluster is touched.
  A registry with a private certificate authority: the nodes and this
  computer's Docker must trust the CA (INTERNAL_CA_FILE in the profile
  documents where it is).
  Sign in first: the script does not handle registry passwords.

REQUIRED DEPENDENCIES
  docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  mirror-container-images, rewrite-image-references,
  check-internal-repositories, check-registry-access, diagnose-image-pull,
  deploy-curl-test-pod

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
tk_arg registry value '@CFG:REGISTRY_HOST' 'str' 0 'Internal registry (and path), for example registry.internal.example.com/mirror'
tk_arg test-image value '' 'str' 0 'Image in the internal registry to pull as a test, for example REGISTRY/curlimages/curl:8.24.0'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  tk_lreport 'Internal registry check'
  tk_check 'An internal registry is configured (REGISTRY_HOST or --registry)' ok '' 14 'No registry is set. Put REGISTRY_HOST into your profile (config/airgap.env) or pass --registry.' display-config fn tk_first_set "${OPT_REGISTRY}"
  if [ -n "${OPT_REGISTRY}" ]; then
    tk_field Registry "${OPT_REGISTRY}"
    tk_wcheck 'The test images of the toolkit point at the internal registry' empty '' 14 'Test pods would be pulled from public registries. Run rewrite-image-references and copy its lines into the profile.' rewrite-image-references fn tk_public_test_images
    if [ -n "${OPT_TEST_IMAGE}" ]; then
      if tk_ok has docker; then
        tk_check "This computer can pull ${OPT_TEST_IMAGE}" ok '' 11 'docker pull failed: not signed in, a certificate this computer does not trust (private CA), a proxy in the way, or the image was not mirrored.' 'mirror-container-images login-acr' x docker pull --quiet "${OPT_TEST_IMAGE}"
      else
        tk_skip 'Pull from this computer' 'docker is not installed'
      fi
    else
      tk_skip 'Pull test' 'no --test-image given'
    fi
  fi
  tk_infoline 'To prove that the CLUSTER can pull from the registry, start a test pod with a mirrored image: deploy-curl-test-pod --namespace NAMESPACE (it uses TEST_IMAGE_CURL). A pod that stays in ImagePullBackOff is examined with diagnose-image-pull.'
  tk_endreport
}

tk_run main
