#!/bin/bash
# ---------------------------------------------------------------------------
# Mock "pod" for unit tests. The platform library runs this program instead of
# "kubectl exec" when TK_TEST_PEXEC points to it:
#     pexec.sh NAMESPACE TARGET CONTAINER COMMAND...
# It plays the tools that the toolkit runs inside pods:
#   curl          canned HTTP status codes (see rules below)
#   pilot-agent   canned Envoy certificate list
#   kc-admin.sh   the real helper from helm/keycloak, driving the kcadm mock
#   psql          the psql mock (tests/mocks/psql.sh)
# State and call records go to $TK_MOCK_DIR (default /tmp/tk-mock).
# ---------------------------------------------------------------------------
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
D="${TK_MOCK_DIR:-/tmp/tk-mock}"; mkdir -p "$D"
ns="$1"; target="$2"; container="$3"; shift 3
printf '%s|%s|%s|%s\n' "$ns" "$target" "$container" "$*" >> "$D/pexec.log"
case "$1" in
  curl)
    case " $* " in *" --config - "*)
      # RabbitMQ management API: the whole request (with the credentials) comes
      # as a curl configuration on standard input. Queue lengths are kept in
      # $D/rabbit/QUEUE. The expected credentials are TK_MOCK_RABBIT_USER.
      cfg="$(cat)"; mkdir -p "$D/rabbit"
      case "$cfg" in *"/protocol/openid-connect/"*)
        # Keycloak token and logout endpoints: forwarded with real curl to the
        # stand-in server (tests/mocks/keycloak-login.py) at TK_MOCK_KEYCLOAK_URL.
        [ -n "${TK_MOCK_KEYCLOAK_URL:-}" ] || { echo "curl: (7) Failed to connect to keycloak" >&2; exit 7; }
        printf '%s\n' "$cfg" | sed "s#\"http://keycloak\.[^/\"]*#\"${TK_MOCK_KEYCLOAK_URL}#" | no_proxy=127.0.0.1,localhost NO_PROXY=127.0.0.1,localhost curl --config -
        exit $? ;;
      esac
      want="${TK_MOCK_RABBIT_USER:-demo:mock-rabbit-password}"
      got="$(printf '%s\n' "$cfg" | sed -n 's/^user = "\(.*\)"$/\1/p' | head -n 1 | sed 's/\\"/"/g; s/\\\\/\\/g')"
      if [ "$got" != "$want" ]; then echo "curl: (22) The requested URL returned error: 401" >&2; exit 22; fi
      url="$(printf '%s\n' "$cfg" | sed -n 's/^url = "\(.*\)"$/\1/p' | head -n 1)"
      case "$url" in *rabbitmq.*:15672/api/*) ;; *) echo "curl: (6) Could not resolve host" >&2; exit 6 ;; esac
      case "$url" in
        */exchanges/%2F/amq.default/publish)
          q="$(printf '%s\n' "$cfg" | sed -n 's/.*\\"routing_key\\":\\"\([^\\]*\)\\".*/\1/p' | head -n 1)"
          n="$(printf '%s\n' "$cfg" | grep -c '^url = ')"
          cur="$(cat "$D/rabbit/$q" 2>/dev/null || echo 0)"; echo $((cur + n)) > "$D/rabbit/$q"; exit 0 ;;
        */queues/%2F/*/get)
          q="${url%/get}"; q="${q##*/}"
          [ -f "$D/rabbit/$q" ] || { echo "curl: (22) The requested URL returned error: 404" >&2; exit 22; }
          n="$(printf '%s\n' "$cfg" | sed -n 's/.*\\"count\\":\([0-9]*\).*/\1/p' | head -n 1)"
          cur="$(cat "$D/rabbit/$q")"; [ "$n" -gt "$cur" ] && n="$cur"
          echo $((cur - n)) > "$D/rabbit/$q"
          printf '['; i=0; while [ "$i" -lt "$n" ]; do [ "$i" -gt 0 ] && printf ','; printf '{"payload_bytes":31,"redelivered":false,"exchange":"","routing_key":"%s","message_count":%s,"properties":{"delivery_mode":2},"payload":"toolkit demonstration message %s","payload_encoding":"string"}' "$q" $((cur - i - 1)) $((i + 1)); i=$((i + 1)); done; printf ']'
          exit 0 ;;
        */queues/%2F/*\?columns=*)
          q="${url%%\?*}"; q="${q##*/}"
          [ -f "$D/rabbit/$q" ] || { echo "curl: (22) The requested URL returned error: 404" >&2; exit 22; }
          cur="$(cat "$D/rabbit/$q")"; printf '{"consumers":0,"messages":%s,"messages_ready":%s,"name":"%s"}' "$cur" "$cur" "$q"; exit 0 ;;
        */queues/%2F/*)
          q="${url##*/}"; [ -f "$D/rabbit/$q" ] || echo 0 > "$D/rabbit/$q"; exit 0 ;;
      esac
      echo "curl: (22) The requested URL returned error: 404" >&2; exit 22 ;;
    esac
    url=""; hdr=""; for a in "$@"; do url="$a"; done
    # Redirect checks (--write-out '%{http_code} %{redirect_url}'): the web applications send
    # visitors without a session to their sign-in address, and from there to Keycloak.
    case " $* " in *"redirect_url"*)
      case "$url" in
        */oauth2/authorization/keycloak) printf '302 https://keycloak.demo.local/realms/demorealm/protocol/openid-connect/auth?response_type=code&client_id=java-web-client&scope=openid%%20profile%%20email&state=x&redirect_uri=https://app.demo.local/login/oauth2/code/keycloak&nonce=n&code_challenge=c&code_challenge_method=S256' ;;
        */api/hello*) printf '200 ' ;;
        */api/*) printf '401 ' ;;
        */profile|*/dashboard|*/products|*/session|*/events|*/identity) printf '302 http://%s/oauth2/authorization/keycloak' "$(printf '%s' "$url" | sed 's#^[a-z]*://##; s#/.*##')" ;;
        *) printf '200 ' ;;
      esac
      exit 0 ;;
    esac
    case " $* " in *" --header @- "*) hdr="$(cat)" ;; esac
    # A caller outside the mesh gets no HTTP answer from a STRICT workload.
    case "$target" in *nonmesh*) printf '000'; echo "curl: (56) Recv failure: Connection reset by peer" >&2; exit 56 ;; esac
    case "$url" in *no-such-service*) printf '000'; echo "curl: (6) Could not resolve host" >&2; exit 6 ;; esac
    case "$hdr" in
      *"this.is-not.a-valid-token"*) printf '401'; exit 0 ;;
    esac
    # A token that is a JWT (as issued by tests/mocks/keycloak-login.py): answer
    # like java-api-server does - expired tokens 401, then the role table.
    tok="$(printf '%s' "$hdr" | sed -n 's/^[Aa]uthorization: Bearer \(.*\)$/\1/p' | tr -d '\r\n')"
    claims=""
    case "$tok" in *.*.*)
      part="$(printf '%s' "$tok" | cut -d. -f2 | tr '_-' '/+')"
      case $(( ${#part} % 4 )) in 2) part="${part}==" ;; 3) part="${part}=" ;; esac
      claims="$(printf '%s' "$part" | base64 -d 2>/dev/null | jq -c . 2>/dev/null)" ;;
    esac
    if [ -n "$claims" ]; then
      if [ "$(printf '%s' "$claims" | jq -r '(.exp // 0) | floor')" -lt "$(date +%s)" ]; then printf '401'; exit 0; fi
      roles=" $(printf '%s' "$claims" | jq -r '(.roles // []) | join(" ")') "
      may() { for r in "$@"; do case "$roles" in *" $r "*) return 0 ;; esac; done; return 1; }
      case "$url" in
        */api/hello*|*/api/security/identity|*/api/profile) printf '200' ;;
        */api/products*|*/api/prices) if may viewer user developer admin service-reader service-writer; then printf '200'; else printf '403'; fi ;;
        */api/inventory) if may user developer admin; then printf '200'; else printf '403'; fi ;;
        */api/admin*) if may admin; then printf '200'; else printf '403'; fi ;;
        */api/*) printf '403' ;;
        *) printf '200' ;;
      esac
      exit 0
    fi
    case "$hdr" in
      *"Bearer "*) case "$url" in */api/admin*) case "$hdr" in *admin-token*) printf '200' ;; *) printf '403' ;; esac ;; *) printf '200' ;; esac; exit 0 ;;
    esac
    case "$url" in
      *java-home*) case "/${url#*://*/}" in /|/css/*|/js/*|/favicon.svg) printf '200' ;; *) printf '403' ;; esac; exit 0 ;;
      */call/inventory) printf '502'; exit 0 ;;
    esac
    case "$url" in
      */api/hello*|*/actuator/health*|*/realms/*) printf '200' ;;
      */api/*) printf '403' ;;
      *) printf '200' ;;
    esac
    exit 0 ;;
  pilot-agent)
    cat <<'JSON'
{"certificates":[{"ca_cert":[{"path":"\u003cinline\u003e","serial_number":"a1b2c3","subject_alt_names":[{"uri":"spiffe://cluster.local"}],"days_until_expiration":"3649","valid_from":"2026-12-01T10:00:00Z","expiration_time":"2036-11-28T10:00:00Z"}],"cert_chain":[{"path":"\u003cinline\u003e","serial_number":"d4e5f6","subject_alt_names":[{"uri":"spiffe://cluster.local/ns/demo/sa/java-api-server"}],"days_until_expiration":"0","valid_from":"2026-12-28T09:58:00Z","expiration_time":"2026-12-29T10:00:00Z"}]}]}
JSON
    exit 0 ;;
  /opt/toolkit/bin/kc-admin.sh)
    shift
    # The health, metrics and discovery commands talk to the pod's own ports;
    # there is no pod here, so they get canned answers.
    case "${1:-}" in
      health) printf '{\n    "status": "UP",\n    "checks": [\n        {\n            "name": "Keycloak database connections async health check",\n            "status": "UP"\n        }\n    ]\n}\n'; exit 0 ;;
      metrics) printf '# HELP jvm_memory_used_bytes The amount of used memory\njvm_memory_used_bytes{area="heap",id="G1 Eden Space"} 5.24288E7\nhttp_server_requests_seconds_count{method="GET",outcome="SUCCESS",status="200",uri="/realms/{realm}/.well-known/openid-configuration"} 42.0\nagroal_active_count{datasource="default"} 1.0\nagroal_available_count{datasource="default"} 9.0\n'; exit 0 ;;
      oidc)
        case "$3" in
          issuer) echo "https://keycloak.demo.local/realms/$2" ;;
          jwks_uri) echo "http://localhost:8080/realms/$2/protocol/openid-connect/certs" ;;
          token_endpoint) echo "http://localhost:8080/realms/$2/protocol/openid-connect/token" ;;
          authorization_endpoint) echo "https://keycloak.demo.local/realms/$2/protocol/openid-connect/auth" ;;
          end_session_endpoint) echo "https://keycloak.demo.local/realms/$2/protocol/openid-connect/logout" ;;
          *) echo "The discovery document of realm '$2' has no text field '$3'." >&2; exit 6 ;;
        esac; exit 0 ;;
      jwks) printf 'mock-rsa-sig-key-1\nmock-rsa-enc-key-1\n'; exit 0 ;;
      tcp-check) case "$2" in *unreachable*) echo "Cannot connect to $2:$3 from this pod." >&2; exit 15 ;; *) echo open; exit 0 ;; esac ;;
    esac
    mkdir -p "$D/kc-cred"; [ -f "$D/kc-cred/username" ] || { printf 'admin' > "$D/kc-cred/username"; printf 'mock-admin-password' > "$D/kc-cred/password"; }
    KCADM="$HERE/kcadm-admin.py" KCADM_MOCK_DIR="${KCADM_MOCK_DIR:-$D/kc}" KCADM_MOCK_SEED="${KCADM_MOCK_SEED:-demo}" KC_ADMIN_CONFIG="$D/kcadm.config" KC_ADMIN_CREDENTIALS_DIR="$D/kc-cred" \
      exec bash "$ROOT/helm/keycloak/files/kc-admin.sh" "$@" ;;
  sh)
    # sh -c LOGIN-SCRIPT tk REALM_URL CLIENT REDIRECT CHALLENGE SCOPE : the real
    # sign-in script (lib/common/oidc-login.sh) runs here against the stand-in
    # Keycloak; only the address is replaced.
    case "$3" in *"openid-connect/auth"*)
      [ -n "${TK_MOCK_KEYCLOAK_URL:-}" ] || { echo "step=authorize error=no_answer" >&2; exit 11; }
      script="$3"; base="$5"; shift 5
      no_proxy=127.0.0.1,localhost NO_PROXY=127.0.0.1,localhost exec sh -c "$script" tk "${TK_MOCK_KEYCLOAK_URL}/realms/${base##*/realms/}" "$@" ;;
    esac
    # sh -c LOOP tk URL REQUESTS DURATION RATE : the traffic generator loop
    case "$3" in *"curl -s -o /dev/null"*)
      n=$(( $7 * $8 )); [ "$6" -lt "$n" ] && n="$6"
      case "$5" in *no-such-service*) n=0 ;; esac
      echo "sent=$n"; exit 0 ;;
    esac
    echo "mock pod: unsupported sh command" >&2; exit 127 ;;
  psql)
    shift
    exec bash "$HERE/psql.sh" "$@" ;;
  bash)
    # bash -c SCRIPT tk USER DATABASE : the dump and restore pipelines
    case "$3" in
      *pg_dump*) printf 'MOCK-PGDUMP database=%s user=%s\n' "$6" "$5" | base64; exit 0 ;;
      *pg_restore*) base64 -d > "$D/restored-$6.dump"; exit 0 ;;
    esac
    echo "mock pod: unsupported bash command" >&2; exit 127 ;;
  *)
    echo "mock pod: no such command: $1" >&2; exit 127 ;;
esac
