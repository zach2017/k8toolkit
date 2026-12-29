#!/usr/bin/env bash
# =============================================================================
# tk.sh - loader for the Kubernetes Platform Toolkit Bash library.
#
# Every task script sources this one file. It finds the toolkit root from its
# own location, so scripts work from any directory and from paths with spaces.
# Requires Bash 3.2 or newer (the version shipped with macOS).
# =============================================================================
if [ -z "${BASH_VERSION:-}" ]; then
  echo "ERROR: this toolkit needs Bash 3.2 or newer (run it with bash, not sh)." >&2
  exit 3
fi
# shellcheck disable=SC2317
if [ -n "${TK_LIB_LOADED:-}" ]; then
  return 0 2>/dev/null || exit 0
fi
TK_LIB_LOADED=1
TK_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TK_ROOT="$(cd "${TK_LIB_DIR}/../.." && pwd)"
# shellcheck disable=SC2034
TK_COMMON_DIR="${TK_ROOT}/lib/common"
# shellcheck source=tk-core.sh
. "${TK_LIB_DIR}/tk-core.sh"
# shellcheck source=tk-config.sh
. "${TK_LIB_DIR}/tk-config.sh"
# shellcheck source=tk-args.sh
. "${TK_LIB_DIR}/tk-args.sh"
# shellcheck source=tk-help.sh
. "${TK_LIB_DIR}/tk-help.sh"
# shellcheck source=tk-output.sh
. "${TK_LIB_DIR}/tk-output.sh"
# shellcheck source=tk-kube.sh
. "${TK_LIB_DIR}/tk-kube.sh"
# shellcheck source=tk-check.sh
. "${TK_LIB_DIR}/tk-check.sh"
# shellcheck source=tk-tools.sh
. "${TK_LIB_DIR}/tk-tools.sh"
# shellcheck source=tk-logs.sh
. "${TK_LIB_DIR}/tk-logs.sh"
# shellcheck source=tk-secrets.sh
. "${TK_LIB_DIR}/tk-secrets.sh"
# shellcheck source=tk-domain.sh
. "${TK_LIB_DIR}/tk-domain.sh"
. "${TK_LIB_DIR}/tk-platform.sh"
# shellcheck source=tk-backup.sh
. "${TK_LIB_DIR}/tk-backup.sh"
# shellcheck source=tk-images.sh
. "${TK_LIB_DIR}/tk-images.sh"
