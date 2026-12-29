#!/usr/bin/env bash
# =============================================================================
# tk-secrets.sh - handling secret values without leaking them.
#
# Rules followed here:
#   * a secret value never appears on a command line (other users can read
#     process listings), in a log line, or on standard output;
#   * values come from a protected file, an environment variable, or a hidden
#     prompt;
#   * anything written to disk goes to a private temporary file (mode 600 in a
#     mode 700 folder) that is removed when the script ends.
# Reminder: a Kubernetes Secret is base64 ENCODED, not encrypted.
# =============================================================================
# shellcheck disable=SC2034

# tk_secret_from_file FILE : print the file content without trailing newlines.
tk_secret_from_file() {
  local f="$1" perms
  [ -r "$f" ] || tk_die "$E_ARGS" "Cannot read the secret file: ${f}"
  perms="$(ls -l "$f" 2>/dev/null | cut -c5-10)"
  case "$perms" in
    ------) ;;
    *) tk_warn "The file ${f} can be read by other users of this computer. Protect it with: chmod 600 ${f}" ;;
  esac
  printf '%s' "$(cat "$f")"
}

# tk_secret_value FILE PROMPT : the secret from FILE, or from a hidden prompt
# when no file is given and a person is at the keyboard.
tk_secret_value() {
  local file="$1" prompt="$2" v=""
  if [ -n "$file" ]; then tk_secret_from_file "$file"; return 0; fi
  if [ "${OPT_NON_INTERACTIVE:-}" = true ] || [ ! -t 0 ]; then
    tk_die "$E_ARGS" "No secret value was given. Use a protected file (for example --password-file FILE), or run the script interactively to be prompted."
  fi
  printf '%s (input is hidden): ' "$prompt" >&2
  IFS= read -rs v || v=""
  printf '\n' >&2
  [ -n "$v" ] || tk_die "$E_ARGS" "An empty value was entered. Nothing was changed."
  printf '%s' "$v"
}

# tk_random_string LENGTH : letters and digits from the system random source.
tk_random_string() {
  local n="${1:-32}" out=""
  if tk_has openssl; then
    out="$(openssl rand -base64 $((n * 2)) 2>/dev/null | tr -dc 'A-Za-z0-9' | cut -c1-"$n")"
  fi
  if [ "${#out}" -lt "$n" ] && [ -r /dev/urandom ]; then
    out="$(LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom 2>/dev/null | head -c "$n")"
  fi
  [ "${#out}" -ge "$n" ] || tk_die "$E_DEP" "No secure random source found (need openssl or /dev/urandom)."
  printf '%s' "$out"
}

# tk_secret_env_file OUT : build a private KEY=VALUE file for
# "kubectl create secret generic --from-env-file" from --env-file and from
# --variable KEY=ENVVAR items (the value is read from the environment variable
# ENVVAR of this process, so it never appears on a command line).
tk_secret_env_file() {
  local out="$1" item key var val n=0
  ( umask 077; : > "$out" ) || tk_die "$E_GENERAL" "Cannot write the temporary file."
  if [ -n "${OPT_ENV_FILE:-}" ]; then
    [ -r "$OPT_ENV_FILE" ] || tk_die "$E_ARGS" "Cannot read the env file: ${OPT_ENV_FILE}"
    grep -v '^[[:space:]]*#' "$OPT_ENV_FILE" | grep '=' >> "$out"
    n="$(grep -c . "$out")"
  fi
  while IFS= read -r item; do
    [ -z "$item" ] && continue
    key="${item%%=*}"; var="${item#*=}"
    case "$var" in
      ''|[0-9]*|*[!A-Za-z0-9_]*) tk_die "$E_ARGS" "Invalid environment variable name in --variable ${key}=...: use letters, digits and underscores." ;;
    esac
    [ -n "${!var+x}" ] || tk_die "$E_ARGS" "Environment variable ${var} is not set (needed for key ${key})."
    val="${!var}"
    case "$val" in *"$TK_NL"*) tk_die "$E_ARGS" "The value of ${var} has several lines; use create-secret-from-file for multi-line values." ;; esac
    printf '%s=%s\n' "$key" "$val" >> "$out"
    n=$((n + 1))
  done <<TK_VARS
${OPT_VARIABLE:-}
TK_VARS
  [ "$n" -gt 0 ] || tk_die "$E_ARGS" "Nothing to store. Give --env-file FILE and/or --variable KEY=ENVVAR."
  tk_note "Prepared ${n} key(s). Values are not shown."
}

# tk_dockerconfig_file OUT SERVER USERNAME : write a private .dockerconfigjson.
# The password comes from --password-file or a hidden prompt.
tk_dockerconfig_file() {
  local out="$1" server="$2" user="$3" pw auth
  pw="$(tk_secret_value "${OPT_PASSWORD_FILE:-}" "Password or access token for ${user} at ${server}")" || exit $?
  [ -n "$pw" ] || tk_die "$E_ARGS" "The password is empty."
  auth="$(printf '%s:%s' "$user" "$pw" | base64 | tr -d '\n')"
  ( umask 077
    printf '{"auths":{%s:{"username":%s,"password":%s,"auth":%s}}}\n' \
      "$(tk_json_string "$server")" "$(tk_json_string "$user")" "$(tk_json_string "$pw")" "$(tk_json_string "$auth")" > "$out"
  ) || tk_die "$E_GENERAL" "Cannot write the temporary file."
  pw=""; auth=""
}

# tk_secret_patch_file OUT KEY : write a private merge patch that sets one key
# of a Secret. The new value comes from --value-file, from --generate LENGTH
# (random letters and digits) or from a hidden prompt. It is never printed.
tk_secret_patch_file() {
  local out="$1" key="$2" val b64
  if [ -n "${OPT_VALUE_FILE:-}" ] && [ -n "${OPT_GENERATE:-}" ]; then
    tk_usage_error "Options --value-file and --generate cannot be used together."
  fi
  if [ -n "${OPT_GENERATE:-}" ]; then
    val="$(tk_random_string "$OPT_GENERATE")" || exit $?
    b64="$(printf '%s' "$val" | base64 | tr -d '\n')"
  elif [ -n "${OPT_VALUE_FILE:-}" ] && [ "${OPT_KEEP_NEWLINE:-}" = true ]; then
    [ -r "$OPT_VALUE_FILE" ] || tk_die "$E_ARGS" "Cannot read the value file: ${OPT_VALUE_FILE}"
    b64="$(base64 < "$OPT_VALUE_FILE" | tr -d '\n')"
  else
    val="$(tk_secret_value "${OPT_VALUE_FILE:-}" "New value for key ${key}")" || exit $?
    b64="$(printf '%s' "$val" | base64 | tr -d '\n')"
  fi
  [ -n "$b64" ] || tk_die "$E_ARGS" "The new value is empty."
  ( umask 077; printf '{"data":{%s:"%s"}}\n' "$(tk_json_string "$key")" "$b64" > "$out" ) || tk_die "$E_GENERAL" "Cannot write the temporary file."
  val=""; b64=""
}
