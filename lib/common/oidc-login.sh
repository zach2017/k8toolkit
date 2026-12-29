# shellcheck shell=sh
# oidc-login.sh - runs INSIDE the test pod (plain sh and curl).
#
# Signs a user in the way a browser does: OpenID Connect Authorization Code
# flow with PKCE. Used by the toolkit's sign-in tests (get-access-token --user,
# test-sso-login, test-role-access). The password grant ("direct access") stays
# switched off in Keycloak.
#
#   1. open Keycloak's authorization address        -> the login page
#   2. send user name and password to the login form -> a redirect with a one-time code
#   3. swap the code for tokens at the token address -> JSON on standard output
#
# Arguments: REALM_URL CLIENT_ID REDIRECT_URI CODE_CHALLENGE SCOPE
# Standard input (never arguments, so nothing secret shows in a process list):
#   curl options with the user name and the password
#   a line "#---"
#   curl options with the client id and secret and the PKCE code verifier
# The redirect address is never opened; only the code in it is read.
set -u
base="$1"; client="$2"; redirect="$3"; challenge="$4"; scope="$5"
all="$(cat)"
login="${all%%#---*}"
secret="${all#*#---}"
hdr="$(mktemp)"; page="$(mktemp)"
trap 'rm -f "$hdr" "$page"' EXIT

curl --silent --show-error --max-time 20 --dump-header "$hdr" --output "$page" --get \
  --data-urlencode "response_type=code" --data-urlencode "client_id=$client" \
  --data-urlencode "redirect_uri=$redirect" --data-urlencode "scope=$scope" \
  --data-urlencode "state=toolkit" --data-urlencode "code_challenge=$challenge" \
  --data-urlencode "code_challenge_method=S256" \
  "$base/protocol/openid-connect/auth" || { echo "step=authorize error=no_answer" >&2; exit 11; }

# Keycloak marks its cookies "Secure" when its public address is https. This
# pod talks to Keycloak over the cluster-internal http address, so the cookies
# are handed back explicitly.
cookies="$(grep -i '^set-cookie:' "$hdr" | sed -e 's/^[^:]*:[[:space:]]*//' -e 's/;.*//' | tr -d '\r' | tr '\n' ';' | sed -e 's/;$//' -e 's/;/; /g')"
flat="$(tr '\n' ' ' < "$page")"
action="$(printf '%s' "$flat" | sed -n 's/.*id="kc-form-login"[^>]*action="\([^"]*\)".*/\1/p')"
[ -n "$action" ] || action="$(printf '%s' "$flat" | sed -n 's/.*<form[^>]*action="\([^"]*\)".*/\1/p')"
action="$(printf '%s' "$action" | sed 's/&amp;/\&/g')"
if [ -z "$action" ]; then
  # No login form: an error page (unknown client, redirect address not registered) or a redirect.
  echo "step=login-page error=no_form" >&2; exit 8
fi
# The form points at Keycloak's public address; keep the path, use the internal host.
origin="${base%%/realms/*}"
path="/${action#*://*/}"

printf '%s' "$login" | curl --silent --show-error --max-time 20 --output /dev/null --dump-header "$hdr" \
  --header "Cookie: $cookies" --config - "$origin$path" || { echo "step=login error=no_answer" >&2; exit 11; }
location="$(grep -i '^location:' "$hdr" | head -n 1 | tr -d '\r' | sed 's/^[^:]*:[[:space:]]*//')"
case "$location" in
  *code=*) ;;
  *) echo "step=login error=refused" >&2; exit 10 ;;
esac
code="${location#*code=}"; code="${code%%&*}"

printf '%s' "$secret" | curl --silent --show-error --max-time 20 --config - \
  --data-urlencode "grant_type=authorization_code" --data-urlencode "code=$code" \
  --data-urlencode "redirect_uri=$redirect" \
  "$base/protocol/openid-connect/token" || { echo "step=token error=no_answer" >&2; exit 11; }
