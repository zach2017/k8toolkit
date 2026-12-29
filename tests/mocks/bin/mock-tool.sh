#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# mock-tool.sh - a stand-in for kubectl, helm, docker and az in the tests.
# The files kubectl, helm, docker and az next to it start this script; put
# this folder first in PATH and the toolkit talks to the stand-in instead of
# a real cluster, registry or cloud.
#
#   TK_MOCK_LOG    file that receives one line per call: tool, then every
#                  argument, separated by tabs (shows exactly what a script
#                  would have run - also arguments with spaces)
#   TK_MOCK_MODE   how calls that would reach a server answer:
#                    ok (default)  succeed with empty output
#                    refused       the server cannot be reached
#                    forbidden     the account is not allowed
#                    notfound      the object does not exist
#                    timeout       the server did not answer in time
#                    unauthorized  the sign-in is not valid
#   TK_MOCK_STDOUT text printed by successful server calls (default: nothing)
#   TK_MOCK_RULES  file with answers for certain calls, for tests in which
#                  two calls must get different answers. One rule per line:
#                  a piece of the call, a tab, the answer. The first rule
#                  whose piece is found in the arguments (joined by single
#                  spaces) answers the call; in the answer write \t for a
#                  tab and \n for a new line. Calls that match no rule get
#                  TK_MOCK_STDOUT. Only used in mode ok.
#
# Calls that only read local settings (kubectl config, any "version") always
# succeed, like the real tools do without a server.
# ---------------------------------------------------------------------------
tool="${TK_MOCK_TOOL:-$(basename "$0")}"
if [ -n "${TK_MOCK_LOG:-}" ]; then
  { printf '%s' "$tool"; for a in "$@"; do printf '\t%s' "$a"; done; printf '\n'; } >> "$TK_MOCK_LOG"
fi
all=" $* "
case "$tool" in
  kubectl)
    case "${1:-}" in
      config)
        case "$all" in
          *" current-context "*) echo "mock-context" ;;
          *" get-contexts "*) echo "mock-context" ;;
          *" view "*) case "$all" in *server*) printf 'https://mock.invalid:6443' ;; *namespace*) printf '' ;; *) echo "apiVersion: v1" ;; esac ;;
        esac
        exit 0 ;;
      version)
        case "$all" in
          *"json"*) echo '{"clientVersion":{"gitVersion":"v1.36.0"},"serverVersion":{"gitVersion":"v1.36.0"}}' ;;
          *) echo "Client Version: v1.36.0" ;;
        esac
        exit 0 ;;
    esac ;;
  helm) case "${1:-}" in version) echo "v4.3.3+g0000000"; exit 0 ;; esac ;;
  docker) case "${1:-}" in version|--version) echo "29.0.0"; exit 0 ;; esac ;;
  az)
    case "${1:-}" in
      version|--version) echo '{"azure-cli": "2.80.0"}'; exit 0 ;;
    esac ;;
esac
case "${TK_MOCK_MODE:-ok}" in
  ok)
    if [ -n "${TK_MOCK_RULES:-}" ] && [ -r "${TK_MOCK_RULES}" ]; then
      tab="$(printf '\t')"
      while IFS= read -r rule || [ -n "$rule" ]; do
        piece="${rule%%"$tab"*}"
        if [ -z "$piece" ] || [ "$piece" = "$rule" ]; then continue; fi
        case "$all" in
          *"$piece"*)
            answer="${rule#*"$tab"}"
            [ -z "$answer" ] || printf '%s\n' "$answer" | awk '{ gsub(/\\t/, "\t"); gsub(/\\n/, "\n"); print }'
            exit 0 ;;
        esac
      done < "$TK_MOCK_RULES"
    fi
    [ -z "${TK_MOCK_STDOUT:-}" ] || printf '%s\n' "$TK_MOCK_STDOUT"; exit 0 ;;
  refused) echo "The connection to the server mock.invalid:6443 was refused - did you specify the right host or port?" >&2; exit 1 ;;
  forbidden) echo 'Error from server (Forbidden): pods is forbidden: User "tester" cannot list resource "pods" in API group "" in the namespace "demo"' >&2; exit 1 ;;
  notfound) echo 'Error from server (NotFound): pods "missing" not found' >&2; exit 1 ;;
  timeout) echo "error: timed out waiting for the condition" >&2; exit 1 ;;
  unauthorized) echo "error: You must be logged in to the server (Unauthorized)" >&2; exit 1 ;;
  *) echo "mock-tool: unknown TK_MOCK_MODE ${TK_MOCK_MODE}" >&2; exit 64 ;;
esac
