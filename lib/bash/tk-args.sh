#!/usr/bin/env bash
# =============================================================================
# tk-args.sh - declaring, parsing and validating command-line arguments.
#
# Each option value lands in a variable named OPT_<NAME> (upper case, dashes
# become underscores). Flags hold "true" or the empty string.
# Written for Bash 3.2: plain indexed arrays only.
# =============================================================================
# shellcheck disable=SC2034

TK_ARG_NAMES=(); TK_ARG_KINDS=(); TK_ARG_DEFAULTS=(); TK_ARG_VALIDS=()
TK_ARG_REQS=(); TK_ARG_DESCS=(); TK_ARG_SET=()
TK_POSITIONAL=()
TK_ALLOW_POSITIONAL=""
TK_MODE=""

# tk_arg NAME KIND DEFAULT VALIDATOR REQUIRED DESCRIPTION
#   KIND      value | flag | multi (multi may be repeated; items joined by newlines)
#   DEFAULT   literal, or @CFG:KEY to read the configuration profile
#   REQUIRED  1 or 0
tk_arg() {
  local i=${#TK_ARG_NAMES[@]}
  TK_ARG_NAMES[i]="$1"; TK_ARG_KINDS[i]="$2"; TK_ARG_DEFAULTS[i]="$3"
  TK_ARG_VALIDS[i]="$4"; TK_ARG_REQS[i]="$5"; TK_ARG_DESCS[i]="$6"; TK_ARG_SET[i]=""
  printf -v "OPT_$(tk_upper "$1")" '%s' ""
}

# tk_std NAME... : declare well-known arguments with their standard meaning.
tk_std() {
  local n
  for n in "$@"; do
    case "$n" in
      namespace)      tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' label 0 'Namespace to use (default: profile value, else the context namespace)' ;;
      all-namespaces) tk_arg all-namespaces flag '' '' 0 'Search every namespace' ;;
      context)        tk_arg context value '@CFG:KUBE_CONTEXT' ctx 0 'Kubernetes context (default: profile value, else current context)' ;;
      kubeconfig)     tk_arg kubeconfig value '' file 0 'Path to a kubeconfig file' ;;
      timeout)        tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' duration 0 'Time limit, for example 120 or 5m' ;;
      output-file)    tk_arg output-file value '' path 0 'Save the result to this file' ;;
      selector)       tk_arg selector value '' selector 0 'Label selector, for example app=grocery-api' ;;
      watch)          tk_arg watch flag '' '' 0 'Refresh until stopped with Ctrl+C or --timeout' ;;
      interval)       tk_arg interval value '5' posint 0 'Seconds between refreshes' ;;
      dry-run)        tk_arg dry-run flag '' '' 0 'Preview the change without applying it' ;;
      yes)            tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting' ;;
      fail-on-warning) tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found' ;;
      platform)       tk_arg platform value '@CFG:PLATFORM' 'enum:docker-desktop,kind,aks,generic,onprem,airgap' 0 'Target platform' ;;
      cluster)        tk_arg cluster value '@CFG:CLUSTER_NAME' name 0 'Cluster name' ;;
      values)         tk_arg values multi '' file 0 'Helm values file (repeatable)' ;;
      chart-version)  tk_arg chart-version value '' version 0 'Helm chart version (default: pinned in config/versions.yaml)' ;;
      subscription)   tk_arg subscription value '@CFG:AZURE_SUBSCRIPTION_ID' str 0 'Azure subscription name or ID' ;;
      resource-group) tk_arg resource-group value '@CFG:AZURE_RESOURCE_GROUP' azname 0 'Azure resource group' ;;
      registry)       tk_arg registry value '@CFG:AZURE_CONTAINER_REGISTRY' azname 0 'Azure Container Registry name' ;;
      *) tk_die "$E_GENERAL" "Library error: unknown standard argument '${n}'." ;;
    esac
  done
}

# tk_begin : declare the arguments every script understands.
tk_begin() {
  tk_arg help flag '' '' 0 'Show this help and exit'
  tk_arg version flag '' '' 0 'Show the script version and exit'
  tk_arg examples flag '' '' 0 'Show usage examples and exit'
  tk_arg explain flag '' '' 0 'Explain what the script does and exit'
  tk_arg profile value '' name 0 'Configuration profile (kind, aks, generic, ...)'
  tk_arg verbose flag '' '' 0 'Show additional details'
  tk_arg debug flag '' '' 0 'Show diagnostic information (commands that run)'
  tk_arg no-color flag '' '' 0 'Disable terminal colors'
  tk_arg non-interactive flag '' '' 0 'Never prompt; fail instead of asking'
}

TK__I=-1
tk__idx() {
  local i=0 n=${#TK_ARG_NAMES[@]}
  TK__I=-1
  while [ "$i" -lt "$n" ]; do
    if [ "${TK_ARG_NAMES[i]}" = "$1" ]; then TK__I=$i; return 0; fi
    i=$((i + 1))
  done
  return 1
}
tk__set() { # NAME VALUE
  local var cur
  tk__idx "$1" || tk_usage_error "Unknown option: --$1"
  var="OPT_$(tk_upper "$1")"
  if [ "${TK_ARG_KINDS[TK__I]}" = multi ] && [ -n "${TK_ARG_SET[TK__I]}" ]; then
    cur="${!var}"
    printf -v "$var" '%s\n%s' "$cur" "$2"
  else
    printf -v "$var" '%s' "$2"
  fi
  TK_ARG_SET[TK__I]=1
}
tk_usage_error() {
  tk_error "$*"
  tk_note "Try: ${TK_NAME:-script} --help"
  exit "$E_ARGS"
}
# tk_was_set NAME : true when the option was given on the command line.
tk_was_set() { tk__idx "$1" && [ -n "${TK_ARG_SET[TK__I]}" ]; }

# tk_parse "$@" : read the command line, apply configuration, validate.
tk_parse() {
  local a name short
  # Help and friends win over everything else, even invalid arguments.
  for a in "$@"; do
    case "$a" in
      --) break ;;
      -h|--help|'/?') TK_MODE=help; break ;;
      --version) [ -z "$TK_MODE" ] && TK_MODE=version ;;
      --examples) [ -z "$TK_MODE" ] && TK_MODE=examples ;;
      --explain) [ -z "$TK_MODE" ] && TK_MODE=explain ;;
    esac
  done
  if [ -n "$TK_MODE" ]; then
    for a in "$@"; do [ "$a" = "--no-color" ] && OPT_NO_COLOR=true; done
    tk_color_init
    case "$TK_MODE" in
      help) tk_help ;; version) printf '%s %s\n' "${TK_NAME:-script}" "$TK_VERSION" ;;
      examples) tk_help_examples ;; explain) tk_help_explain ;;
    esac
    exit 0
  fi
  while [ $# -gt 0 ]; do
    a="$1"
    case "$a" in
      --)
        shift
        TK_POSITIONAL=("$@")
        break ;;
      --*=*)
        name="${a%%=*}"; name="${name#--}"
        tk__idx "$name" || tk_usage_error "Unknown option: --${name}"
        if [ "${TK_ARG_KINDS[TK__I]}" = flag ]; then
          case "${a#*=}" in
            true|TRUE|True|1|yes) tk__set "$name" true ;;
            false|FALSE|False|0|no) tk__set "$name" "" ;;
            *) tk_usage_error "Option --${name} is a flag; use --${name} or --${name}=true|false" ;;
          esac
        else
          tk__set "$name" "${a#*=}"
        fi ;;
      --*)
        name="${a#--}"
        tk__idx "$name" || tk_usage_error "Unknown option: ${a}"
        if [ "${TK_ARG_KINDS[TK__I]}" = flag ]; then
          tk__set "$name" true
        else
          [ $# -ge 2 ] || tk_usage_error "Option ${a} needs a value."
          tk__set "$name" "$2"
          shift
        fi ;;
      -n|-o|-l|-f)
        case "$a" in -n) short=namespace ;; -o) short=output ;; -l) short=selector ;; -f) short="file" ;; esac
        tk__idx "$short" || tk_usage_error "Unknown option: ${a}"
        [ $# -ge 2 ] || tk_usage_error "Option ${a} needs a value."
        tk__set "$short" "$2"
        shift ;;
      -A|-y)
        case "$a" in -A) short=all-namespaces ;; -y) short=yes ;; esac
        tk__idx "$short" || tk_usage_error "Unknown option: ${a}"
        tk__set "$short" true ;;
      -?*)
        tk_usage_error "Unknown option: ${a}" ;;
      *)
        if [ -n "$TK_ALLOW_POSITIONAL" ]; then
          TK_POSITIONAL[${#TK_POSITIONAL[@]}]="$a"
        else
          tk_usage_error "Unexpected argument: ${a}  (options start with --)"
        fi ;;
    esac
    shift
  done
  tk_env_flags
  tk_config_load
  tk__apply_defaults
  tk__validate_all
}

# Settings inherited from an orchestration script through the environment.
tk_env_flags() {
  if [ "${TK_ASSUME_YES:-}" = 1 ] && tk__idx yes && [ -z "${TK_ARG_SET[TK__I]}" ]; then OPT_YES=true; fi
  if [ "${TK_DRY_RUN:-}" = 1 ] && tk__idx dry-run && [ -z "${TK_ARG_SET[TK__I]}" ]; then OPT_DRY_RUN=true; fi
  if [ "${TK_NON_INTERACTIVE:-}" = 1 ] && [ -z "${OPT_NON_INTERACTIVE:-}" ]; then OPT_NON_INTERACTIVE=true; fi
  if [ "${TK_DEBUG:-}" = 1 ] && [ -z "${OPT_DEBUG:-}" ]; then OPT_DEBUG=true; fi
}

tk__apply_defaults() {
  local i=0 n=${#TK_ARG_NAMES[@]} d var val allowed
  while [ "$i" -lt "$n" ]; do
    if [ -z "${TK_ARG_SET[i]}" ]; then
      d="${TK_ARG_DEFAULTS[i]}"
      var="OPT_$(tk_upper "${TK_ARG_NAMES[i]}")"
      case "$d" in
        '') ;;
        @CFG:*)
          val="$(tk_cfg "${d#@CFG:}")"
          # A profile default that this script cannot use falls back quietly.
          case "${TK_ARG_VALIDS[i]}" in
            enum:*)
              allowed=",${TK_ARG_VALIDS[i]#enum:},"
              case "$allowed" in *",${val},"*) ;; *) val="${allowed#,}"; val="${val%%,*}" ;; esac ;;
          esac
          [ -z "${!var}" ] && printf -v "$var" '%s' "$val" ;;
        *) [ -z "${!var}" ] && printf -v "$var" '%s' "$d" ;;
      esac
    fi
    i=$((i + 1))
  done
}

tk__validate_all() {
  local i=0 n=${#TK_ARG_NAMES[@]} var val item
  while [ "$i" -lt "$n" ]; do
    var="OPT_$(tk_upper "${TK_ARG_NAMES[i]}")"; val="${!var}"
    if [ "${TK_ARG_REQS[i]}" = 1 ] && [ -z "$val" ]; then
      tk_usage_error "Missing required option: --${TK_ARG_NAMES[i]}  (${TK_ARG_DESCS[i]})"
    fi
    if [ -n "$val" ] && [ -n "${TK_ARG_VALIDS[i]}" ] && [ "${TK_ARG_KINDS[i]}" != flag ]; then
      if [ "${TK_ARG_KINDS[i]}" = multi ]; then
        while IFS= read -r item; do
          [ -n "$item" ] && tk_validate "${TK_ARG_NAMES[i]}" "${TK_ARG_VALIDS[i]}" "$item"
        done <<TK_ITEMS
${val}
TK_ITEMS
      else
        tk_validate "${TK_ARG_NAMES[i]}" "${TK_ARG_VALIDS[i]}" "$val"
      fi
    fi
    i=$((i + 1))
  done
  if [ "${OPT_ALL_NAMESPACES:-}" = true ] && tk_was_set namespace; then
    tk_usage_error "Use either --namespace or --all-namespaces, not both."
  fi
  if [ "${OPT_ALL_NAMESPACES:-}" = true ]; then OPT_NAMESPACE=""; fi
  if [ -n "${OPT_TIMEOUT:-}" ]; then OPT_TIMEOUT="$(tk_seconds "$OPT_TIMEOUT")"; fi
}

# tk_validate NAME RULE VALUE : stop with exit code 2 when VALUE breaks RULE.
tk_validate() {
  local name="$1" rule="$2" v="$3" ok=1 why="" allowed
  case "$v" in
    *"$TK_NL"*|*$'\r'*) tk_usage_error "Invalid value for --${name}: line breaks are not allowed." ;;
  esac
  case "$rule" in
    str|path|regex|'') ;;
    int)     case "$v" in ''|*[!0-9]*) ok=0; why="expected a whole number" ;; esac ;;
    posint)  case "$v" in ''|*[!0-9]*|0) ok=0; why="expected a number greater than zero" ;; esac ;;
    port)    case "$v" in ''|*[!0-9]*) ok=0 ;; *) { [ "$v" -ge 1 ] && [ "$v" -le 65535 ]; } || ok=0 ;; esac
             why="expected a port between 1 and 65535" ;;
    label)   [[ "$v" =~ ^[a-z0-9]([-a-z0-9]*[a-z0-9])?$ ]] && [ "${#v}" -le 63 ] || ok=0
             why="expected lower-case letters, digits and dashes (max 63), for example demo" ;;
    k8sname) [[ "$v" =~ ^[a-z0-9]([-a-z0-9.]*[a-z0-9])?$ ]] && [ "${#v}" -le 253 ] || ok=0
             why="expected a Kubernetes name: lower-case letters, digits, dashes and dots" ;;
    name)    [[ "$v" =~ ^[A-Za-z0-9]([A-Za-z0-9._-]*[A-Za-z0-9])?$ ]] || ok=0
             why="expected letters, digits, dots, dashes or underscores" ;;
    azname)  [[ "$v" =~ ^[A-Za-z0-9][A-Za-z0-9._()-]*$ ]] || ok=0
             why="expected an Azure resource name" ;;
    ctx)     [[ "$v" =~ ^[A-Za-z0-9][A-Za-z0-9@:._/+=-]*$ ]] || ok=0
             why="expected a kubeconfig context name" ;;
    selector) [[ "$v" =~ ^[A-Za-z0-9_.,=!()/\ -]+$ ]] || ok=0
             why="expected a label selector such as app=web,tier!=cache" ;;
    kv)      [[ "$v" =~ ^[A-Za-z_][A-Za-z0-9_./-]*=.*$ ]] || ok=0
             why="expected KEY=VALUE" ;;
    duration) [[ "$v" =~ ^[0-9]+$ || "$v" =~ ^([0-9]+[smhd])+$ ]] || ok=0
             why="expected seconds or a duration such as 30s, 5m or 1h" ;;
    file)    [ -f "$v" ] && [ -r "$v" ] || ok=0; why="file not found or not readable" ;;
    dir)     [ -d "$v" ] || ok=0; why="directory not found" ;;
    host)    [[ "$v" =~ ^(\*\.)?[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]] || ok=0
             why="expected a host name such as app.demo.local" ;;
    url)     [[ "$v" =~ ^https?://[^[:space:]]+$ ]] || ok=0; why="expected a URL starting with http:// or https://" ;;
    image)   [[ "$v" =~ ^[A-Za-z0-9][A-Za-z0-9._/:@-]*$ ]] || ok=0
             why="expected an image reference such as registry.example.com/app" ;;
    version) [[ "$v" =~ ^v?[0-9][A-Za-z0-9.+_-]*$ ]] || ok=0; why="expected a version such as 1.2.3" ;;
    quantity) [[ "$v" =~ ^[0-9]+(\.[0-9]+)?(m|k|M|G|T|Ki|Mi|Gi|Ti)?$ ]] || ok=0
             why="expected a Kubernetes quantity such as 250m or 512Mi" ;;
    time)    [[ "$v" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$ ]] || ok=0
             why="expected an RFC 3339 time such as 2026-01-01T12:00:00Z" ;;
    path-abs) case "$v" in /*) ;; *) ok=0; why="expected a path starting with /" ;; esac ;;
    enum:*)
      allowed=",${rule#enum:},"
      case "$allowed" in *",${v},"*) ;; *) ok=0; why="expected one of: ${rule#enum:}" ;; esac ;;
    *) tk_die "$E_GENERAL" "Library error: unknown validator '${rule}' for --${name}." ;;
  esac
  if [ "$ok" -ne 1 ]; then
    if tk_is_secret_key "$name"; then
      tk_usage_error "Invalid value for --${name}: ${why}."
    else
      tk_usage_error "Invalid value for --${name}: '${v}' (${why})."
    fi
  fi
}

# Verbs used by task scripts ---------------------------------------------------
# tk_require NAME... : each option must have a value.
tk_require() {
  local n var
  for n in "$@"; do
    var="OPT_$(tk_upper "$n")"
    [ -n "${!var:-}" ] || tk_usage_error "Missing required option: --${n}"
  done
}
# tk_oneof NAME... : at least one of the options must be given.
tk_oneof() {
  local n var list=""
  for n in "$@"; do
    var="OPT_$(tk_upper "$n")"
    [ -n "${!var:-}" ] && return 0
    list="${list} --${n}"
  done
  tk_usage_error "Give at least one of:${list}"
}
# tk_conflict A B : the two options cannot be combined.
tk_conflict() {
  local a b
  a="OPT_$(tk_upper "$1")"; b="OPT_$(tk_upper "$2")"
  if [ -n "${!a:-}" ] && [ -n "${!b:-}" ]; then
    tk_usage_error "Options --$1 and --$2 cannot be used together."
  fi
}
# tk_items VALUE : print each item of a multi option on its own line.
tk_items() { [ -n "$1" ] && printf '%s\n' "$1"; }
# tk_explicit NAME... : the option must be typed on the command line. A value
# that only comes from a profile or default is not enough for risky actions.
tk_explicit() {
  local n
  for n in "$@"; do
    tk_was_set "$n" || tk_usage_error "For safety, --${n} must be given on the command line for this operation (profile defaults are not used)."
  done
}
