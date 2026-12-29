#!/usr/bin/env bash
# =============================================================================
# tk-config.sh - configuration profiles and pinned versions.
#
# Precedence (highest first):
#   1. command-line arguments
#   2. environment variables (TK_<KEY> first, then <KEY>)
#   3. the selected profile file  config/<profile>.env
#   4. project defaults           config/defaults.env
#
# Files are parsed as plain KEY=VALUE text. They are never executed as shell
# code, so a configuration file cannot run commands.
# =============================================================================
# shellcheck disable=SC2034

TK_CFG_KEYS=""
TK_PROFILE_NAME=""
TK_PROFILE_FILE=""
TK_CONFIG_DIR="${TK_CONFIG_DIR:-${TK_ROOT}/config}"

# tk_config_read_file FILE SOURCE-LABEL : load KEY=VALUE lines into CFG__KEY.
tk_config_read_file() {
  local file="$1" label="$2" line key value
  [ -f "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    line="$(tk_trim "$line")"
    case "$line" in ''|'#'*) continue ;; esac
    case "$line" in 'export '*) line="${line#export }" ;; esac
    case "$line" in *=*) ;; *) tk_warn "Ignoring malformed line in ${file}: ${line}"; continue ;; esac
    key="${line%%=*}"; value="${line#*=}"
    key="$(tk_trim "$key")"
    case "$key" in
      ''|[!A-Za-z_]*|*[!A-Za-z0-9_]*) tk_warn "Ignoring invalid key in ${file}: ${key}"; continue ;;
    esac
    value="$(tk_trim "$value")"
    case "$value" in
      \"*\") value="${value#\"}"; value="${value%\"}" ;;
      \'*\') value="${value#\'}"; value="${value%\'}" ;;
      *' #'*) value="$(tk_trim "${value%% #*}")" ;;
    esac
    printf -v "CFG__${key}" '%s' "$value"
    printf -v "CFGSRC__${key}" '%s' "$label"
    case " ${TK_CFG_KEYS} " in *" ${key} "*) ;; *) TK_CFG_KEYS="${TK_CFG_KEYS} ${key}" ;; esac
  done < "$file"
  return 0
}

# tk_cfg KEY [FALLBACK] : print the effective value of a configuration key.
tk_cfg() {
  local key="$1" fallback="${2:-}" v
  v="TK_${key}"
  if [ -n "${!v:-}" ]; then printf '%s' "${!v}"; return 0; fi
  if [ -n "${!key:-}" ]; then printf '%s' "${!key}"; return 0; fi
  v="CFG__${key}"
  if [ -n "${!v:-}" ]; then printf '%s' "${!v}"; return 0; fi
  printf '%s' "$fallback"
}
# tk_cfg_source KEY : where the effective value came from.
tk_cfg_source() {
  local key="$1" v
  v="TK_${key}"; if [ -n "${!v:-}" ]; then echo "environment (TK_${key})"; return; fi
  if [ -n "${!key:-}" ]; then echo "environment (${key})"; return; fi
  v="CFGSRC__${key}"; if [ -n "${!v:-}" ]; then echo "${!v}"; return; fi
  echo "unset"
}

# tk_config_load : read defaults and the selected profile.
tk_config_load() {
  local profile="${OPT_PROFILE:-}"
  tk_config_read_file "${TK_CONFIG_DIR}/defaults.env" "defaults.env" || tk_debug "No config/defaults.env found."
  if [ -z "$profile" ]; then profile="${TK_PROFILE:-}"; fi
  if [ -z "$profile" ] && [ -f "${TK_CONFIG_DIR}/.active-profile" ]; then
    IFS= read -r profile < "${TK_CONFIG_DIR}/.active-profile" || true
    profile="$(tk_trim "${profile%$'\r'}")"
  fi
  if [ -n "$profile" ]; then
    case "$profile" in
      *[!A-Za-z0-9._-]*) tk_die "$E_ARGS" "Invalid profile name: ${profile}" ;;
    esac
    TK_PROFILE_NAME="$profile"
    if [ -f "${TK_CONFIG_DIR}/${profile}.env" ]; then
      TK_PROFILE_FILE="${TK_CONFIG_DIR}/${profile}.env"
    elif [ -f "${TK_CONFIG_DIR}/${profile}.env.example" ]; then
      TK_PROFILE_FILE="${TK_CONFIG_DIR}/${profile}.env.example"
      tk_debug "Profile ${profile}: using the example file. Run initialize-config to create your own copy."
    else
      tk_die "$E_CONFIG" "Profile '${profile}' not found in ${TK_CONFIG_DIR}. Run list-config-profiles to see the choices."
    fi
    tk_config_read_file "$TK_PROFILE_FILE" "profile ${profile}"
  fi
  if [ "${OPT_DEBUG:-}" = true ]; then TK__LOGLEVEL=DEBUG
  elif [ "${OPT_VERBOSE:-}" = true ]; then TK__LOGLEVEL=INFO
  else TK__LOGLEVEL="$(tk_cfg LOG_LEVEL INFO)"; fi
  tk_color_init
}

# tk_yaml2 FILE SECTION FIELD : read "section:\n  field: value" from a simple
# two-level YAML file (config/versions.yaml, config/repositories.yaml).
tk_yaml2() {
  local file="$1" section="$2" field="$3"
  [ -f "$file" ] || return 1
  awk -v s="$section" -v f="$field" '
    { sub(/\r$/, "") }
    /^[A-Za-z0-9_.-]+:[ \t]*(#.*)?$/ { cur = $0; sub(/:.*/, "", cur); next }
    cur == s && /^[ \t]+[A-Za-z0-9_.-]+:/ {
      line = $0; sub(/^[ \t]+/, "", line)
      k = line; sub(/:.*/, "", k)
      if (k != f) next
      v = line; sub(/^[^:]*:[ \t]*/, "", v)
      if (v ~ /^"/) { sub(/^"/, "", v); sub(/".*$/, "", v) }
      else if (v ~ /^\047/) { sub(/^\047/, "", v); sub(/\047.*$/, "", v) }
      else { sub(/[ \t]+#.*$/, "", v); sub(/[ \t]+$/, "", v) }
      print v; found = 1; exit
    }
    END { if (!found) exit 1 }
  ' "$file"
}
# tk_ver COMPONENT FIELD : pinned value from config/versions.yaml.
tk_ver() {
  local v
  v="$(tk_yaml2 "${TK_CONFIG_DIR}/versions.yaml" "$1" "$2")" || {
    tk_die "$E_CONFIG" "config/versions.yaml has no '${2}' for component '${1}'."
  }
  printf '%s' "$v"
}
tk_repo() { tk_yaml2 "${TK_CONFIG_DIR}/repositories.yaml" "$1" "$2"; }
# tk_yaml2_sections FILE : list the top-level section names.
tk_yaml2_sections() {
  awk '{ sub(/\r$/, "") } /^[A-Za-z0-9_.-]+:[ \t]*(#.*)?$/ { s = $0; sub(/:.*/, "", s); print s }' "$1"
}
