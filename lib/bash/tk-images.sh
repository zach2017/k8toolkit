#!/usr/bin/env bash
# =============================================================================
# tk-images.sh - the global image list, and the image upgrade with two lanes.
#
# The image list (config/images.yaml) says which version every application
# runs. The functions here read and change that list, compare it with the
# cluster, and move requests between two versions of a service:
#
#   current lane       Deployment and Service NAME            (version in use)
#   new-version lane   Deployment and Service NAME-candidate  (version on trial)
#
# Istio VirtualServices decide which share of the requests each lane gets.
# The pods of the new version are NOT part of the Service NAME, so a route
# that nobody changed can never send a request to the new version by accident.
# =============================================================================
# shellcheck disable=SC2034,SC2016

TK_LANE_SUFFIX="-candidate"
TK_LANE_CHART="java-application"
TK_LANE_LABEL="tk.toolkit/image-upgrade"

# --- The image list -----------------------------------------------------------------
# tk_images_file : path of the image list (--image-list, IMAGE_LIST_FILE, or
# config/images.yaml).
tk_images_file() {
  local f="${OPT_IMAGE_LIST:-$(tk_cfg IMAGE_LIST_FILE)}"
  [ -n "$f" ] || f="${TK_CONFIG_DIR}/images.yaml"
  printf '%s\n' "$f"
  return 0
}
tk__images_need_file() {
  TK_IMAGES_FILE="$(tk_images_file)"
  if [ ! -f "$TK_IMAGES_FILE" ]; then
    TK_ERR="Image list not found: ${TK_IMAGES_FILE}"; TK_CLASS="$E_CONFIG"; TK_RC=14
    return 14
  fi
  TK_RC=0
  return 0
}
# tk_images_copy FILE : write a copy of the image list to FILE (the folder is
# created) and print FILE. Tests work on such a copy, so that the list that
# people keep is not changed by a test run.
tk_images_copy() {
  local dest="$1"
  tk__images_need_file || return "$TK_RC"
  if ! { mkdir -p "$(dirname "$dest")" && cp "$TK_IMAGES_FILE" "$dest"; } 2> /dev/null; then
    TK_ERR="Cannot write a copy of the image list to ${dest}"; TK_CLASS="$E_PERM"; TK_RC=5
    return 5
  fi
  printf '%s\n' "$dest"
  return 0
}
# tk_images_has NAME : true when the list has an entry NAME.
tk_images_has() {
  tk__images_need_file || return "$TK_RC"
  if tk_yaml2_sections "$TK_IMAGES_FILE" | grep -x -F -- "$1" > /dev/null; then TK_RC=0; return 0; fi
  TK_ERR="The image list ${TK_IMAGES_FILE} has no entry '${1}'. Run list-images to see the entries."
  TK_CLASS="$E_NOTFOUND"; TK_RC=6
  return 6
}
# tk_images_get NAME KEY : one value of an entry. Missing values get their
# default. Extra keys: "image" is the repository with the registry of the
# profile in front, "ref" is image:current, and "namespace" resolves the name
# of a profile setting such as DEMO_NAMESPACE.
tk_images_get() {
  local name="$1" key="$2" v="" repo
  tk__images_need_file || return "$TK_RC"
  case "$key" in
    image|ref)
      repo="$(tk_yaml2 "$TK_IMAGES_FILE" "$name" repository)" || repo=""
      [ -n "$repo" ] || repo="$name"
      if tk_image_has_registry "$repo"; then v="$repo"; else v="$(tk_java_image "$repo")"; fi
      if [ "$key" = ref ]; then v="${v}:$(tk_yaml2 "$TK_IMAGES_FILE" "$name" current || true)"; fi ;;
    namespace)
      v="$(tk_yaml2 "$TK_IMAGES_FILE" "$name" namespace)" || v=""
      case "$v" in
        '') v="$(tk_cfg DEMO_NAMESPACE demo)" ;;
        *[!A-Z0-9_]*) ;;
        *) v="$(tk_cfg "$v")" ;;
      esac ;;
    *)
      v="$(tk_yaml2 "$TK_IMAGES_FILE" "$name" "$key")" || v=""
      if [ -z "$v" ]; then
        case "$key" in
          repository) v="$name" ;;
          strategy) v=route ;;
          steps) v="10,50,100" ;;
          port) v=8080 ;;
          health) v="8081/actuator/health/readiness" ;;
        esac
      fi ;;
  esac
  printf '%s\n' "$v"
  return 0
}
# tk_images_url NAME KEY [LANE] : the address inside the cluster for the
# "health" or "smoke" request of an entry; LANE is current or candidate.
# Prints nothing when the entry has no such request.
tk_images_url() {
  local name="$1" key="$2" lane="${3:-current}" v host
  v="$(tk_images_get "$name" "$key")" || return "$TK_RC"
  [ -n "$v" ] || return 0
  host="$name"; [ "$lane" = candidate ] && host="${name}${TK_LANE_SUFFIX}"
  printf 'http://%s.%s.svc.%s:%s/%s\n' "$host" "$(tk_effective_namespace)" "$(tk_cfg CLUSTER_DNS_DOMAIN cluster.local)" "${v%%/*}" "${v#*/}"
  return 0
}
tk__images_bad() { tk_die "$E_CONFIG" "Image list ${TK_IMAGES_FILE}, entry '${1}': ${2}"; }
# tk__images_tag_ok TAG : true for a usable image tag ("latest" is not one).
tk__images_tag_ok() {
  case "$1" in ''|latest|[!A-Za-z0-9_]*|*[!A-Za-z0-9_.-]*) return 1 ;; esac
  [ "${#1}" -le 128 ]
}
# tk_images_use NAME : the entry must exist and be well formed. Unless
# --namespace was typed, the namespace of the entry becomes the namespace of
# this run.
tk_images_use() {
  local name="$1" v step
  tk_images_has "$name" || tk_die "$TK_CLASS" "$TK_ERR"
  v="$(tk_images_get "$name" current)"
  [ -n "$v" ] || tk__images_bad "$name" "the field 'current' is missing. It holds the version in use, for example \"1.0.0\"."
  tk__images_tag_ok "$v" || tk__images_bad "$name" "current: '${v}' is not a version. Use a fixed image tag such as 1.0.0 (never 'latest')."
  v="$(tk_images_get "$name" previous)"
  if [ -n "$v" ]; then tk__images_tag_ok "$v" || tk__images_bad "$name" "previous: '${v}' is not a version."; fi
  v="$(tk_images_get "$name" repository)"
  case "$v" in *[!A-Za-z0-9_./:-]*) tk__images_bad "$name" "repository: '${v}' is not an image name." ;; esac
  v="$(tk_images_get "$name" strategy)"
  case "$v" in route|rolling) ;; *) tk__images_bad "$name" "strategy: '${v}' is not known. Use route or rolling." ;; esac
  v="$(tk_images_get "$name" steps)"
  case "$v" in ''|*[!0-9,]*|,*|*,|*,,*) tk__images_bad "$name" "steps: '${v}' must be numbers from 1 to 100 with commas between them, for example \"10,50,100\"." ;; esac
  for step in $(printf '%s' "$v" | tr ',' ' '); do
    if [ "${#step}" -gt 3 ] || [ "$step" -lt 1 ] || [ "$step" -gt 100 ]; then tk__images_bad "$name" "steps: ${step} is not between 1 and 100."; fi
  done
  v="$(tk_images_get "$name" port)"
  case "$v" in ''|*[!0-9]*) tk__images_bad "$name" "port: '${v}' is not a port number." ;; esac
  for step in health smoke; do
    v="$(tk_images_get "$name" "$step")"
    case "$v" in
      '') ;;
      [0-9]*/*) case "$v" in *[!A-Za-z0-9_./?=\&%~-]*) tk__images_bad "$name" "${step}: '${v}' has characters that are not allowed in an address." ;; esac
                case "${v%%/*}" in *[!0-9]*) tk__images_bad "$name" "${step}: '${v}' must look like PORT/PATH, for example 8080/api/hello." ;; esac ;;
      *) tk__images_bad "$name" "${step}: '${v}' must look like PORT/PATH, for example 8080/api/hello." ;;
    esac
  done
  v="$(tk_images_get "$name" namespace)"
  case "$v" in ''|*[!a-z0-9-]*|-*|*-) tk__images_bad "$name" "namespace: '${v}' is not a namespace (or the profile setting it names is empty)." ;; esac
  tk_was_set namespace || OPT_NAMESPACE="$v"
  return 0
}
# tk_images_set NAME KEY VALUE : change one value of an entry in the image
# list. Every other line of the file stays as it is. With --dry-run nothing
# is written.
tk_images_set() {
  local name="$1" key="$2" value="$3" old tf
  tk_images_has "$name" || tk_die "$TK_CLASS" "$TK_ERR"
  case "$key" in ''|*[!a-z0-9-]*) tk_die "$E_ARGS" "Not a field name of the image list: '${key}'." ;; esac
  case "$value" in *[!A-Za-z0-9_./:,@+-]*) tk_die "$E_ARGS" "The value '${value}' has characters that are not allowed in the image list (letters, digits and . _ - / : , @ + only)." ;; esac
  old="$(tk_yaml2 "$TK_IMAGES_FILE" "$name" "$key")" || old=""
  if [ "$old" = "$value" ]; then
    tk_note "Image list: ${name}.${key} is \"${value}\" already."
    return 0
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY: would set ${name}.${key} = \"${value}\" (now \"${old}\") in ${TK_IMAGES_FILE}. Nothing was written."
    return 0
  fi
  [ -w "$TK_IMAGES_FILE" ] || tk_die "$E_PERM" "The image list ${TK_IMAGES_FILE} cannot be written."
  tk_tmpfile imgset; tf="$TK_TMPFILE"
  awk -v s="$name" -v f="$key" -v v="$value" '
    NR == FNR {
      t = $0; sub(/\r$/, "", t)
      if (t ~ /^[A-Za-z0-9_.-]+:[ \t]*(#.*)?$/) { cur = t; sub(/:.*/, "", cur); next }
      if (cur == s && t ~ /^[ \t]+[A-Za-z0-9_.-]+:/) {
        last = FNR; k = t; sub(/^[ \t]+/, "", k); sub(/:.*/, "", k)
        if (k == f && !hit) hit = FNR
      }
      next
    }
    {
      cr = ""; t = $0; if (sub(/\r$/, "", t)) cr = "\r"
      if (hit && FNR == hit) {
        ind = t; sub(/[^ \t].*$/, "", ind)
        rest = t; sub(/^[^:]*:[ \t]*/, "", rest); tail = ""
        if (rest ~ /^"/) { rest = substr(rest, 2); q = index(rest, "\""); if (q) tail = substr(rest, q + 1) }
        else if (rest ~ /^\047/) { rest = substr(rest, 2); q = index(rest, "\047"); if (q) tail = substr(rest, q + 1) }
        else if (match(rest, /[ \t]+#.*$/)) tail = substr(rest, RSTART)
        print ind f ": \"" v "\"" tail cr
        next
      }
      print t cr
      if (!hit && last && FNR == last) print "  " f ": \"" v "\"" cr
      if (!hit && !last && t ~ /^[A-Za-z0-9_.-]+:[ \t]*(#.*)?$/) { c = t; sub(/:.*/, "", c); if (c == s) print "  " f ": \"" v "\"" cr }
    }
  ' "$TK_IMAGES_FILE" "$TK_IMAGES_FILE" > "$tf" || tk_die "$E_GENERAL" "Could not rewrite ${TK_IMAGES_FILE}."
  # Write a complete new file next to the list, then swap it in one step.
  if ! { cp -p "$TK_IMAGES_FILE" "${TK_IMAGES_FILE}.new" && cat "$tf" > "${TK_IMAGES_FILE}.new" && mv -f "${TK_IMAGES_FILE}.new" "$TK_IMAGES_FILE"; }; then
    rm -f "${TK_IMAGES_FILE}.new"
    tk_die "$E_PERM" "The image list ${TK_IMAGES_FILE} cannot be written."
  fi
  tk_note "Image list: ${name}.${key} = \"${value}\" (was \"${old}\")"
  return 0
}
tk__dash() { if [ -n "$1" ]; then printf '%s' "$1"; else printf '%s' "-"; fi; }
# tk__image_split REF : "IMAGE<TAB>VERSION" of repository[:tag][@digest].
tk__image_split() {
  local ref="$1" ver="" last
  case "$ref" in *@*) ver="@${ref#*@}"; ref="${ref%%@*}" ;; esac
  last="${ref##*/}"
  case "$last" in
    *:*) ver="${last##*:}"; ref="${ref%:*}" ;;
    *) ver="${ver#@}" ;;
  esac
  printf '%s\t%s\n' "$ref" "$(tk__dash "$ver")"
}
# tk__upgrade_script NAME : the script that upgrades a platform component
# (upgrade-NAME, else install-NAME, else the first script whose name starts
# with one of them), or "-".
tk__upgrade_script() {
  awk -F '\t' -v n="$1" '
    $1 == "upgrade-" n { a = $1 }
    $1 == "install-" n { b = $1 }
    index($1, "upgrade-" n "-") == 1 && c == "" { c = $1 }
    index($1, "install-" n "-") == 1 && d == "" { d = $1 }
    END { r = a; if (r == "") r = b; if (r == "") r = c; if (r == "") r = d; if (r == "") r = "-"; printf "%s", r }
  ' "${TK_COMMON_DIR}/script-map.tsv"
}
# tk_images_rows [KIND] : the global image list. Rows: service, kind, image,
# version, previous version, where the version is written, how to upgrade.
# KIND keeps one kind: application, platform, helper, base or chart.
tk_images_rows() {
  local want="${1:-}" name who ref kind chart version repo url seen rows where="config/images.yaml"
  tk__images_need_file || return "$TK_RC"
  [ "$TK_IMAGES_FILE" = "${TK_CONFIG_DIR}/images.yaml" ] || where="$TK_IMAGES_FILE"
  tk_tmpfile imgrows; rows="$TK_TMPFILE"; : > "$rows"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    printf '%s\tapplication\t%s\t%s\t%s\t%s\tupgrade-image\n' "$name" "$(tk_images_get "$name" image)" \
      "$(tk__dash "$(tk_images_get "$name" current)")" "$(tk__dash "$(tk_images_get "$name" previous)")" "$where" >> "$rows"
  done <<EOF
$(tk_yaml2_sections "$TK_IMAGES_FILE")
EOF
  seen=" "
  while IFS="$TK_TAB" read -r who ref; do
    [ -n "$ref" ] || continue
    case "$who" in kind|java) continue ;; esac
    case "$seen" in *" ${ref} "*) continue ;; esac
    seen="${seen}${ref} "
    case "$who" in
      java_build|java_runtime) kind=base ;;
      curl|busybox|netshoot|registry) kind=helper ;;
      *) kind=platform ;;
    esac
    name="$(printf '%s' "$who" | tr '_' '-')"
    if [ "$kind" = platform ]; then url="$(tk__upgrade_script "$name")"; else url="-"; fi
    printf '%s\t%s\t%s\t-\tconfig/versions.yaml\t%s\n' "$name" "$kind" "$(tk__image_split "$ref")" "$url" >> "$rows"
  done <<EOF
$(tk_versions_table images)
EOF
  while IFS="$TK_TAB" read -r who chart version repo url; do
    [ -n "$chart" ] || continue
    name="$(printf '%s' "$who" | tr '_' '-')"
    printf '%s\tchart\tchart %s/%s\t%s\t-\tconfig/versions.yaml\t%s\n' "$name" "$repo" "$chart" "$version" "$(tk__upgrade_script "$name")" >> "$rows"
  done <<EOF
$(tk_versions_table charts)
EOF
  if [ -n "$want" ]; then awk -F '\t' -v k="$want" '$2 == k' "$rows"; else cat "$rows"; fi
  return 0
}

# --- Images in the cluster ----------------------------------------------------------
TK_TPL_POD_IMAGES='{{range .items}}{{$ns := .metadata.namespace}}{{$o := printf "Pod/%s" .metadata.name}}{{range .metadata.ownerReferences}}{{if .controller}}{{if ne .kind "Node"}}{{$o = printf "%s/%s" .kind .name}}{{end}}{{end}}{{end}}{{$h := ""}}{{if .metadata.labels}}{{$h = index .metadata.labels "pod-template-hash"}}{{end}}{{range .spec.initContainers}}{{$ns}}{{"\t"}}{{$o}}{{"\t"}}{{.name}}{{"\t"}}{{.image}}{{"\t"}}h:{{$h}}{{"\n"}}{{end}}{{range .spec.containers}}{{$ns}}{{"\t"}}{{$o}}{{"\t"}}{{.name}}{{"\t"}}{{.image}}{{"\t"}}h:{{$h}}{{"\n"}}{{end}}{{end}}'
# tk_images_running [NAMESPACE] : every image that pods run, per workload.
# Rows: namespace, workload, container, image, number of pods. Without a
# namespace all namespaces are read.
tk_images_running() {
  local ns="${1:-}" scope="--all-namespaces"
  [ -n "$ns" ] && scope="--namespace=${ns}"
  tk__tpl_rows "$TK_TPL_POD_IMAGES" pods "$scope" || return "$TK_RC"
  awk -F '\t' '
    NF >= 5 && index($2, "/") > 1 {
      slash = index($2, "/"); kind = tolower(substr($2, 1, slash - 1)); name = substr($2, slash + 1)
      hash = substr($5, 3)
      if (kind == "replicaset" && hash != "" && hash != "<no value>" && length(name) > length(hash) + 1 && substr(name, length(name) - length(hash)) == "-" hash) {
        kind = "deployment"; name = substr(name, 1, length(name) - length(hash) - 1)
      }
      count[$1 "\t" kind "/" name "\t" $3 "\t" $4]++
    }
    END { for (k in count) print k "\t" count[k] }
  ' "$TK_ROWS_FILE" | LC_ALL=C sort
  return 0
}
TK_TPL_DEPLOY_IMAGES='{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{range $i, $c := .spec.template.spec.containers}}{{if eq $i 0}}{{$c.image}}{{end}}{{end}}{{"\n"}}{{end}}'
# The awk functions that compare image names. norm() drops the registry, the
# tag and the digest ("docker.io/library/postgres:18.7" -> "postgres"); a
# registry with a path (REGISTRY_HOST of the profile) is dropped as a whole.
TK_AWK_IMAGE='
  function norm(r,   s, first, n, seg, last, c) {
    sub(/@.*/, "", r)
    if (REG != "" && index(r, REG "/") == 1) r = substr(r, length(REG) + 2)
    else {
      s = index(r, "/")
      if (s > 0) { first = substr(r, 1, s - 1); if (first == "localhost" || first ~ /[.:]/) r = substr(r, s + 1) }
    }
    n = split(r, seg, "/"); last = seg[n]; c = index(last, ":")
    if (c > 0) r = substr(r, 1, length(r) - length(last) + c - 1)
    sub(/^library\//, "", r)
    return r
  }
  function tagof(r,   n, seg, last, c) {
    sub(/@.*/, "", r)
    n = split(r, seg, "/"); last = seg[n]; c = index(last, ":")
    return (c > 0 ? substr(last, c + 1) : "")
  }'
# tk_images_compare [NAMESPACE] : the image list next to what runs. Rows:
# service, namespace, listed image, running image, state. Applications are
# compared with their Deployment, pinned platform images with the pods that
# run the same image name. Without a namespace all namespaces are read.
tk_images_compare() {
  local only="${1:-}" scope="--all-namespaces" name ns reg deps runs apps pins
  tk__images_need_file || return "$TK_RC"
  [ -n "$only" ] && scope="--namespace=${only}"
  tk__tpl_rows "$TK_TPL_DEPLOY_IMAGES" deployments "$scope" || return "$TK_RC"
  deps="$TK_ROWS_FILE"
  tk_tmpfile imgruns; runs="$TK_TMPFILE"
  tk_images_running "$only" > "$runs" || return "$TK_RC"
  tk_tmpfile imgapps; apps="$TK_TMPFILE"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    ns="$(tk_images_get "$name" namespace)"
    if [ -n "$only" ] && [ "$ns" != "$only" ]; then continue; fi
    printf '%s\t%s\t%s\n' "$name" "$ns" "$(tk_images_get "$name" ref)" >> "$apps"
  done <<EOF
$(tk_yaml2_sections "$TK_IMAGES_FILE")
EOF
  tk_tmpfile imgpins; pins="$TK_TMPFILE"
  tk_images_rows | awk -F '\t' '$2 == "platform" || $2 == "helper" { print $1 "\t" $3 ":" $4 }' > "$pins"
  reg="$(tk_cfg REGISTRY_HOST)"
  awk -F '\t' -v REG="${reg%/}" -v SUF="$TK_LANE_SUFFIX" "$TK_AWK_IMAGE"'
    FILENAME == ARGV[1] { dep[$1 "\t" $2] = $3; next }
    FILENAME == ARGV[2] { n++; rns[n] = $1; rimg[n] = $4; next }
    FILENAME == ARGV[3] {
      run = dep[$2 "\t" $1]; cand = dep[$2 "\t" $1 SUF]
      if (cand != "") state = "UPGRADE IN PROGRESS (" tagof(cand) ")"
      else if (run == "") state = "NOT DEPLOYED"
      else if (norm(run) == norm($3) && tagof(run) == tagof($3)) state = "SAME"
      else state = "DIFFERENT"
      print $1 "\t" $2 "\t" $3 "\t" (run == "" ? "-" : run) "\t" state
      next
    }
    {
      found = 0; delete seen
      for (i = 1; i <= n; i++) {
        if (norm(rimg[i]) != norm($2)) continue
        key = rns[i] "\t" rimg[i]
        if (key in seen) continue
        seen[key] = 1; found = 1
        if (tagof(rimg[i]) == "") state = "CANNOT COMPARE (no tag)"
        else state = (tagof(rimg[i]) == tagof($2) ? "SAME" : "DIFFERENT")
        print $1 "\t" rns[i] "\t" $2 "\t" rimg[i] "\t" state
      }
      if (!found) print $1 "\t-\t" $2 "\t-\tNOT RUNNING"
    }
  ' "$deps" "$runs" "$apps" "$pins"
  TK_RC=0
  return 0
}

# --- Two lanes: routes and weights --------------------------------------------------
TK_TPL_LANE_ROUTES='{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{$own := ""}}{{if .metadata.labels}}{{$own = index .metadata.labels "tk.toolkit/image-upgrade"}}{{end}}{{$g := ""}}{{range .spec.gateways}}{{$g = printf "%s%s," $g .}}{{end}}{{$hs := ""}}{{range .spec.hosts}}{{$hs = printf "%s%s," $hs .}}{{end}}{{range $i, $h := .spec.http}}{{range $h.route}}{{$rk := ""}}{{range $k, $v := .}}{{$rk = printf "%s%s," $rk $k}}{{end}}{{$dk := ""}}{{range $k, $v := .destination}}{{$dk = printf "%s%s," $dk $k}}{{end}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{$i}}{{"\t"}}g:{{$g}}{{"\t"}}h:{{$hs}}{{"\t"}}{{.destination.host}}{{"\t"}}p:{{if .destination.port}}{{.destination.port.number}}{{end}}{{"\t"}}w:{{.weight}}{{"\t"}}{{$rk}}{{"\t"}}{{$dk}}{{"\t"}}o:{{$own}}{{"\n"}}{{end}}{{end}}{{end}}'
# tk__lane_rows SERVICE : find every HTTP route that sends requests to the
# service or to its new-version lane. Leaves TK_LANE_ROWS, a file with rows
#   1 namespace  2 VirtualService  3 route number  4 applies to (gateways or
#   "mesh")  5 host of the current lane as the route writes it  6 port or "-"
#   7 share of the current lane  8 share of the new version  9 kind
#   10 covers  11 lanes  12 own
# kind:   simple = at most the two lanes as plain destinations: the toolkit
#                  may change it
#         custom = other destinations, subsets or per-destination settings
# covers: yes when the VirtualService speaks for the service inside the mesh
# lanes:  current, candidate or both - which lanes the route names now
# own:    yes when the toolkit wrote the VirtualService for this upgrade
tk__lane_rows() {
  local svc="$1" ns dom
  ns="$(tk_effective_namespace)"; dom="$(tk_cfg CLUSTER_DNS_DOMAIN cluster.local)"
  if ! tk__tpl_rows "$TK_TPL_LANE_ROUTES" virtualservices.networking.istio.io --all-namespaces; then
    # An account that may only work in the namespace of the service still
    # gets the routes of that namespace. It is told so: routes elsewhere
    # (for example at a gateway in another namespace) are not moved.
    [ "$TK_CLASS" = "$E_PERM" ] || return "$TK_RC"
    tk__tpl_rows "$TK_TPL_LANE_ROUTES" virtualservices.networking.istio.io "--namespace=${ns}" || return "$TK_RC"
    if [ -z "${TK_LANE_SCOPE_TOLD:-}" ]; then
      TK_LANE_SCOPE_TOLD=1
      tk_warn "Your account may not read VirtualServices in all namespaces. Only routes in namespace ${ns} are looked at; routes in other namespaces keep sending their requests to the main lane."
    fi
  fi
  TK_LANE_ROWS="${TK_ROWS_FILE}.lanes"
  awk -F '\t' -v S="$svc" -v C="${svc}${TK_LANE_SUFFIX}" -v N="$ns" -v D="$dom" '
    function role(h, vns) {
      if (vns == N && h == S) return "s"
      if (vns == N && h == C) return "c"
      if (h == S "." N || h == S "." N ".svc" || h == S "." N ".svc." D) return "s"
      if (h == C "." N || h == C "." N ".svc" || h == C "." N ".svc." D) return "c"
      return "o"
    }
    NF >= 11 {
      key = $1 "\t" $2 "\t" $3
      if (!(key in seen)) { seen[key] = 1; order[++n] = key }
      g = substr($4, 3); port = substr($7, 3); w = substr($8, 3)
      if (w !~ /^[0-9]+$/) w = ""
      gw[key] = g; hosts[key] = substr($5, 3); vns[key] = $1; own[key] = (substr($11, 3) == "route" ? "yes" : "no")
      r = role($6, $1)
      if (r == "s") { hs_[key] = 1; sh[key] = $6; sp[key] = port; sw[key] = w }
      else if (r == "c") { hc_[key] = 1; ch[key] = $6; cp[key] = port; cw[key] = w }
      else other[key]++
      if ($9 != "destination," && $9 != "destination,weight,") custom[key] = 1
      if ($10 != "host," && $10 != "host,port,") custom[key] = 1
    }
    END {
      for (i = 1; i <= n; i++) {
        key = order[i]
        if (!hs_[key] && !hc_[key]) continue
        kind = (other[key] > 0 || custom[key]) ? "custom" : "simple"
        host = sh[key]; port = sp[key]
        if (host == "") { host = S substr(ch[key], length(C) + 1); port = cp[key] }
        if (!hc_[key]) { c = 0; s = (sw[key] == "" ? 100 : sw[key]); lanes = "current" }
        else {
          c = (cw[key] == "" ? 100 : cw[key])
          if (hs_[key]) { s = (sw[key] == "" ? 100 - c : sw[key]); lanes = "both" } else { s = 0; lanes = "candidate" }
        }
        g = gw[key]; mesh = (g == "" || index("," g, ",mesh,") > 0)
        bind = (g == "" ? "mesh" : substr(g, 1, length(g) - 1))
        covers = "no"
        if (mesh) {
          m = split(hosts[key], hh, ",")
          for (j = 1; j <= m; j++) if (hh[j] != "" && role(hh[j], vns[key]) == "s") covers = "yes"
        }
        print key "\t" bind "\t" host "\t" (port == "" ? "-" : port) "\t" s "\t" c "\t" kind "\t" covers "\t" lanes "\t" own[key]
      }
    }
  ' "$TK_ROWS_FILE" > "$TK_LANE_ROWS"
  TK_RC=0
  return 0
}
# tk_lane_routes SERVICE : the routes to a service, for people. Rows:
# VirtualService, route number, applies to, main lane %, new lane %, who
# changes it.
tk_lane_routes() {
  tk__lane_rows "$1" || return "$TK_RC"
  awk -F '\t' '{ plain = ($9 == "simple")
    printf "%s/%s\t%s\t%s\t%s\t%s\t%s\n", $1, $2, $3, $4, (plain ? $7 : "-"), (plain ? $8 : "-"), (plain ? ($12 == "yes" ? "toolkit (written for this upgrade)" : "toolkit") : "you (not a plain route)") }' "$TK_LANE_ROWS"
  return 0
}
# tk_lane_weight SERVICE : the share of requests the new version gets: a
# number when all routes the toolkit manages agree, "mixed" when they do not.
tk_lane_weight() {
  tk__lane_rows "$1" || return "$TK_RC"
  tk__lane_share
  return 0
}
# tk__lane_share : the same, from the rows that tk__lane_rows just wrote.
tk__lane_share() {
  awk -F '\t' '$9 == "simple" { if (!($8 in seen)) { seen[$8] = 1; n++; v = $8 } }
    END { if (n == 0) print 0; else if (n == 1) print v; else print "mixed" }' "$TK_LANE_ROWS"
}
TK_TPL_HTTP_PORTS='{{range .spec.ports}}{{.port}}{{"\t"}}n:{{.name}}{{"\t"}}a:{{if .appProtocol}}{{.appProtocol}}{{end}}{{"\n"}}{{end}}'
# tk__lane_http_ports SERVICE : the HTTP ports of a Service, one per line
# (ports named http, http2, grpc or grpc-web, with or without a suffix, or
# with such an appProtocol). Istio reads the protocol from these names.
tk__lane_http_ports() {
  tk__tpl_rows "$TK_TPL_HTTP_PORTS" service "$1" "--namespace=$(tk_effective_namespace)" || return "$TK_RC"
  awk -F '\t' '{ n = substr($2, 3); a = substr($3, 3)
    if (n ~ /^(http|http2|grpc|grpc-web)(-.*)?$/ || a ~ /^(http|http2|grpc|grpc-web|kubernetes\.io\/h2c)$/) print $1 }' "$TK_ROWS_FILE"
  return 0
}
# tk__lane_apply SERVICE PERCENT : write the share on every route. Never
# stops the script: a failure is returned with TK_RC, TK_ERR and TK_CLASS so
# that the caller can still put the routes back. TK_LANE_CHANGED and
# TK_LANE_SKIPPED count what happened.
tk__lane_apply() {
  local svc="$1" w="$2" ns rest pf mf vns vs idx bind host port sw cw kind covers lanes own chost portj covered=no dry="" p ports mine=no
  ns="$(tk_effective_namespace)"; rest=$((100 - w))
  TK_LANE_CHANGED=0; TK_LANE_SKIPPED=0
  [ "${OPT_DRY_RUN:-}" = true ] && dry="--dry-run=server"
  if ! tk__lane_rows "$svc"; then
    case "$TK_ERR" in
      *"doesn't have a resource type"*|*"no matches for kind"*)
        TK_ERR="This cluster has no Istio VirtualServices, so requests cannot be moved between two versions. Install Istio first (install-istio-base, install-istiod), or use the strategy 'rolling' for this service in the image list."
        TK_CLASS="$E_UNSUPPORTED" ;;
    esac
    return "$TK_RC"
  fi
  if [ "$w" -gt 0 ] && ! tk__kube_exec 1 0 0 get service "${svc}${TK_LANE_SUFFIX}" -o name > /dev/null; then
    case "$TK_ERR" in *NotFound*|*"not found"*)
      TK_ERR="The new version of ${svc} is not deployed in namespace ${ns} (there is no Service ${svc}${TK_LANE_SUFFIX}). Run start-image-upgrade first."
      TK_CLASS="$E_NOTFOUND" ;;
    esac
    return "$TK_RC"
  fi
  while IFS="$TK_TAB" read -r vns vs idx bind host port sw cw kind covers lanes own; do
    [ -n "$vs" ] || continue
    [ "$covers" = yes ] && covered=yes
    if [ "$kind" != simple ]; then
      tk_warn "VirtualService ${vns}/${vs}, route ${idx}: not changed. It is not a plain route (it has other destinations, subsets or settings per destination). Set its weights by hand."
      TK_LANE_SKIPPED=$((TK_LANE_SKIPPED + 1)); continue
    fi
    if [ "$w" -eq 0 ] && [ "$own" = yes ]; then mine=yes; continue; fi
    if [ "$w" -eq 0 ] && [ "$lanes" = current ]; then continue; fi
    if [ "$w" -gt 0 ] && [ "$lanes" = both ] && [ "$cw" = "$w" ] && [ "$sw" = "$rest" ]; then continue; fi
    chost="${svc}${TK_LANE_SUFFIX}${host#"$svc"}"
    if [ "$port" = "-" ]; then portj=""; else portj=",\"port\":{\"number\":${port}}"; fi
    tk_tmpfile lanepatch; pf="$TK_TMPFILE"
    if [ "$w" -eq 0 ]; then
      printf '[{"op":"replace","path":"/spec/http/%s/route","value":[{"destination":{"host":"%s"%s}}]}]\n' "$idx" "$host" "$portj" > "$pf"
    else
      printf '[{"op":"replace","path":"/spec/http/%s/route","value":[{"destination":{"host":"%s"%s},"weight":%s},{"destination":{"host":"%s"%s},"weight":%s}]}]\n' \
        "$idx" "$host" "$portj" "$rest" "$chost" "$portj" "$w" > "$pf"
    fi
    # shellcheck disable=SC2086
    tk__kube_exec 0 0 0 patch virtualservices.networking.istio.io "$vs" "--namespace=${vns}" --type=json "--patch-file=${pf}" $dry > /dev/null || return "$TK_RC"
    tk_note "  ${vns}/${vs}, route ${idx} (${bind}): main lane ${rest}%, new lane ${w}%"
    TK_LANE_CHANGED=$((TK_LANE_CHANGED + 1))
  done < "$TK_LANE_ROWS"
  if [ "$w" -gt 0 ] && [ "$covered" = no ]; then
    ports="$(tk__lane_http_ports "$svc")" || return "$TK_RC"
    if [ -z "$ports" ]; then
      tk_warn "Service ${svc} has no port named http, http2 or grpc, so no route for callers inside the mesh was written. Callers inside the mesh keep using the main lane."
    else
      tk_tmpfile lanevs; mf="${TK_TMPFILE}.yaml"
      {
        printf 'apiVersion: networking.istio.io/v1\nkind: VirtualService\nmetadata:\n  name: %s-lanes\n  namespace: %s\n  labels:\n' "$svc" "$ns"
        printf '    app.kubernetes.io/managed-by: k8s-platform-toolkit\n    app.kubernetes.io/name: %s\n    %s: route\n' "$svc" "$TK_LANE_LABEL"
        printf 'spec:\n  hosts:\n    - %s\n  gateways:\n    - mesh\n  http:\n' "$svc"
        for p in $ports; do
          printf '    - name: lanes-%s\n      match:\n        - port: %s\n      route:\n' "$p" "$p"
          printf '        - destination:\n            host: %s\n            port:\n              number: %s\n          weight: %s\n' "$svc" "$p" "$rest"
          printf '        - destination:\n            host: %s%s\n            port:\n              number: %s\n          weight: %s\n' "$svc" "$TK_LANE_SUFFIX" "$p" "$w"
        done
      } > "$mf"
      # shellcheck disable=SC2086
      tk__kube_exec 0 0 0 apply -f "$mf" --field-manager=k8s-platform-toolkit $dry > /dev/null || return "$TK_RC"
      tk_note "  ${ns}/${svc}-lanes (mesh): main lane ${rest}%, new lane ${w}% - a route for callers inside the mesh, written for this upgrade"
      TK_LANE_CHANGED=$((TK_LANE_CHANGED + 1))
    fi
  fi
  if [ "$w" -eq 0 ] && [ "$mine" = yes ]; then
    # shellcheck disable=SC2086
    tk__kube_exec 1 0 0 delete virtualservices.networking.istio.io "--selector=${TK_LANE_LABEL}=route,app.kubernetes.io/name=${svc}" --ignore-not-found $dry > /dev/null || return "$TK_RC"
    tk_note "  ${ns}/${svc}-lanes (mesh): removed - callers inside the mesh use the Service ${svc} directly again"
    TK_LANE_CHANGED=$((TK_LANE_CHANGED + 1))
  fi
  TK_RC=0
  return 0
}
tk__lane_percent() {
  case "$1" in ''|*[!0-9]*) tk_die "$E_ARGS" "The share must be a whole number from 0 to 100, not '${1}'." ;; esac
  if [ "${#1}" -gt 3 ] || [ "$1" -gt 100 ]; then tk_die "$E_ARGS" "The share must be a whole number from 0 to 100, not '${1}'."; fi
  return 0
}
tk__lane_summary() { # SERVICE PERCENT
  if [ "$TK_LANE_CHANGED" -eq 0 ] && [ "$2" -eq 0 ]; then
    tk_note "No route has to be changed: every request for ${1} goes to the main lane already."
  elif [ "$TK_LANE_CHANGED" -eq 0 ]; then
    tk_note "No route has to be changed: ${2}% of the requests for ${1} go to the new lane already."
  elif [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "DRY RUN: the API server checked ${TK_LANE_CHANGED} route change(s). Nothing was changed."
  elif [ "$2" -eq 0 ]; then
    tk_note "Done: ${TK_LANE_CHANGED} route(s) put back. Every request for ${1} goes to the main lane again."
  else
    tk_note "Done: ${TK_LANE_CHANGED} route(s) changed. ${2}% of the requests for ${1} go to the new lane."
  fi
  [ "$TK_LANE_SKIPPED" -eq 0 ] || tk_note "${TK_LANE_SKIPPED} route(s) were left alone (see the warnings above)."
  return 0
}
tk__lane_fail() { # SERVICE : a route change failed part of the way
  [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
  case "$TK_CLASS" in "$E_UNSUPPORTED"|"$E_NOTFOUND") exit "$TK_CLASS" ;; esac
  tk_kube_hint "$TK_CLASS"
  if [ "${TK_LANE_CHANGED:-0}" -eq 0 ]; then tk_note "No route was changed."
  else tk_note "HINT: ${TK_LANE_CHANGED} route(s) were changed before the failure. Put all of them back with: rollback-image-upgrade --name ${1}"; fi
  exit "$TK_CLASS"
}
TK_TPL_DEPLOY_READY='{{.spec.replicas}}{{"\t"}}{{if .status.readyReplicas}}{{.status.readyReplicas}}{{else}}0{{end}}'
# tk__lane_ready DEPLOYMENT : how many pods a lane wants and how many are
# Ready. Sets TK_LANE_FOUND (yes or no), TK_LANE_WANT and TK_LANE_READY.
# Returns non-zero only when the cluster could not be asked.
tk__lane_ready() {
  local line
  TK_LANE_FOUND=no; TK_LANE_WANT=0; TK_LANE_READY=0
  tk__tpl_rows "$TK_TPL_DEPLOY_READY" deployment "$1" "--namespace=$(tk_effective_namespace)" --ignore-not-found || return "$TK_RC"
  line="$(head -n 1 "$TK_ROWS_FILE")"
  [ -n "$line" ] || return 0
  TK_LANE_FOUND=yes
  TK_LANE_WANT="${line%%"$TK_TAB"*}"; TK_LANE_READY="${line##*"$TK_TAB"}"
  case "$TK_LANE_WANT" in ''|*[!0-9]*) TK_LANE_WANT=0 ;; esac
  case "$TK_LANE_READY" in ''|*[!0-9]*) TK_LANE_READY=0 ;; esac
  return 0
}
# tk__lane_guard SERVICE PERCENT : look at the pods of the main lane before
# requests are sent (back) to it. Returns 1 - and nothing may be changed -
# when the main lane has no Ready pod, the new lane has, and the change would
# send MORE requests to the main lane: they would all fail, and the new lane
# is the only one that answers. --force goes on anyway. Warns when the main
# lane is smaller than the new lane (an autoscaler shrank it while it had no
# requests). A cluster that cannot be asked is left to the route change
# itself, which reports it.
tk__lane_guard() {
  local svc="$1" w="$2" mwant mready cready cur
  [ "$w" -lt 100 ] || return 0
  tk__lane_ready "$svc" || return 0
  [ "$TK_LANE_FOUND" = yes ] || return 0
  mwant="$TK_LANE_WANT"; mready="$TK_LANE_READY"
  tk__lane_ready "${svc}${TK_LANE_SUFFIX}" || return 0
  [ "$TK_LANE_FOUND" = yes ] || return 0
  cready="$TK_LANE_READY"
  if [ "$mready" -ge 1 ]; then
    if [ "$w" -eq 0 ] && [ "$mready" -lt "$cready" ]; then
      tk_warn "The main lane of ${svc} has ${mready} Ready pod(s); the new lane ran with ${cready}. If an autoscaler made the main lane smaller while it had no requests, it has to grow again now."
    fi
    return 0
  fi
  [ "$cready" -ge 1 ] || return 0
  tk__lane_rows "$svc" || return 0
  cur="$(tk__lane_share)"
  case "$cur" in ''|*[!0-9]*) ;; *) [ "$w" -lt "$cur" ] || return 0 ;; esac
  if [ "${OPT_FORCE:-}" = true ]; then
    tk_warn "The main lane of ${svc} has no Ready pod (${mready} Ready, ${mwant} wanted). --force: the requests are sent there anyway and fail until a pod is Ready."
    return 0
  fi
  TK_ERR="The main lane of ${svc} has no Ready pod (${mready} Ready, ${mwant} wanted), and the new lane is the only one that answers. Requests sent to the main lane now would fail, so no route was changed. Start the main lane first - scale-deployment --name ${svc} --replicas 2, or let its autoscaler start it (resume-scaled-object, update-hpa) - then run this script again. To send the requests there anyway: rollback-image-upgrade --force, or set-image-traffic --force."
  TK_CLASS="$E_HEALTH"; TK_RC=1
  return 1
}
# tk__lane_main_hint SERVICE : after the requests went back by themselves,
# say so when the main lane has no Ready pod to answer them.
tk__lane_main_hint() {
  tk__lane_ready "$1" || return 0
  if [ "$TK_LANE_FOUND" = yes ] && [ "$TK_LANE_READY" -lt 1 ]; then
    tk_warn "The main lane of ${1} has no Ready pod (${TK_LANE_READY} Ready, ${TK_LANE_WANT} wanted). Start it now: scale-deployment --name ${1} --replicas 2, or let its autoscaler start it."
  fi
  return 0
}
# tk_lane_weights SERVICE PERCENT : send PERCENT of the requests for a service
# to its new version and the rest to the current one - on every route that
# leads to the service. 0 puts every route back to how it was.
tk_lane_weights() {
  local svc="$1" w="$2"
  tk__lane_percent "$w"
  w=$((10#$w))
  if [ "$w" -eq 0 ]; then tk_banner "Put the routes for ${svc} back: every request goes to the main lane" 1 0
  else tk_banner "Send ${w}% of the requests for ${svc} to the new lane, $((100 - w))% to the main lane" 1 0; fi
  tk__lane_guard "$svc" "$w" || tk_die "$E_HEALTH" "$TK_ERR"
  tk__lane_apply "$svc" "$w" || tk__lane_fail "$svc"
  tk__lane_summary "$svc" "$w"
  return 0
}
TK_TPL_POD_RESTARTS='{{range .items}}{{range .status.containerStatuses}}{{.restartCount}}{{"\n"}}{{end}}{{end}}'
# tk_lane_gate SERVICE : is the new version healthy? Rows: state, check,
# detail. State is OK, PROBLEM or NOT CHECKED. Checked: every pod Ready, no
# container restart, and the share of failed requests (HTTP 5xx) of the last
# minute as Prometheus reports it (--max-error-rate, "off" skips it). A check
# that could not be made says so - it is never shown as passed.
tk_lane_gate() {
  local svc="$1" ns cand line want ready restarts max rate rc q
  ns="$(tk_effective_namespace)"; cand="${svc}${TK_LANE_SUFFIX}"
  tk__tpl_rows "$TK_TPL_DEPLOY_READY" deployment "$cand" "--namespace=${ns}" --ignore-not-found || return "$TK_RC"
  line="$(head -n 1 "$TK_ROWS_FILE")"
  if [ -z "$line" ]; then
    printf 'PROBLEM\tThe new version is deployed\tthere is no Deployment %s in namespace %s\n' "$cand" "$ns"
    return 0
  fi
  want="${line%%"$TK_TAB"*}"; ready="${line##*"$TK_TAB"}"
  case "$want" in ''|*[!0-9]*) want=0 ;; esac
  case "$ready" in ''|*[!0-9]*) ready=0 ;; esac
  if [ "$want" -lt 1 ] || [ "$ready" -lt "$want" ]; then
    printf 'PROBLEM\tEvery pod of the new version is Ready\t%s of %s\n' "$ready" "$want"
  else
    printf 'OK\tEvery pod of the new version is Ready\t%s of %s\n' "$ready" "$want"
  fi
  tk__tpl_rows "$TK_TPL_POD_RESTARTS" pods "--namespace=${ns}" "--selector=app.kubernetes.io/instance=${cand}" || return "$TK_RC"
  restarts="$(awk '{ s += $1 } END { print s + 0 }' "$TK_ROWS_FILE")"
  if [ "$restarts" -eq 0 ]; then printf 'OK\tNo container of the new version restarted\t0 restarts\n'
  else printf 'PROBLEM\tNo container of the new version restarted\t%s restart(s)\n' "$restarts"; fi
  max="${OPT_MAX_ERROR_RATE:-5}"
  case "$max" in
    off) ;;
    ''|*[!0-9.]*|*.*.*) printf 'PROBLEM\tFailed requests (HTTP 5xx) in the last minute\t--max-error-rate must be a number or "off", not "%s"\n' "$max" ;;
    *)
      q="sum(rate(istio_requests_total{destination_service_name=\"${cand}\",destination_service_namespace=\"${ns}\",response_code=~\"5..\"}[1m])) / sum(rate(istio_requests_total{destination_service_name=\"${cand}\",destination_service_namespace=\"${ns}\"}[1m])) * 100"
      rate="$(tk_prom_value "$q" 2> /dev/null)"; rc=$?
      if [ "$rc" -ne 0 ]; then
        printf 'NOT CHECKED\tFailed requests (HTTP 5xx) in the last minute\tPrometheus could not be asked\n'
      else
        case "$rate" in
          ''|NaN|*[!0-9.eE+-]*) printf 'NOT CHECKED\tFailed requests (HTTP 5xx) in the last minute\tPrometheus has no request numbers for the new version yet\n' ;;
          *) if awk -v r="$rate" -v m="$max" 'BEGIN { exit !(r + 0 > m + 0) }'; then
               printf 'PROBLEM\tFailed requests (HTTP 5xx) in the last minute\t%s%% (limit %s%%)\n' "$(awk -v r="$rate" 'BEGIN { printf "%.1f", r }')" "$max"
             else
               printf 'OK\tFailed requests (HTTP 5xx) in the last minute\t%s%% (limit %s%%)\n' "$(awk -v r="$rate" 'BEGIN { printf "%.1f", r }')" "$max"
             fi ;;
        esac
      fi ;;
  esac
  TK_RC=0; TK_ERR=""
  return 0
}
# tk_lane_rollout SERVICE STEPS SECONDS : move the requests to the new version
# step by step (STEPS such as 10,50,100). After each step wait SECONDS and
# look at the new version. At the first problem every request goes back to
# the current version and the script stops with exit code 15.
tk_lane_rollout() {
  local svc="$1" steps="$2" pause="${3:-0}" step gate code
  case "$steps" in ''|*[!0-9,]*|,*|*,|*,,*) tk_die "$E_ARGS" "The steps must be numbers from 1 to 100 with commas between them, for example 10,50,100 - not '${steps}'." ;; esac
  case "$pause" in ''|*[!0-9]*) tk_die "$E_ARGS" "The pause must be a number of seconds, not '${pause}'." ;; esac
  for step in $(printf '%s' "$steps" | tr ',' ' '); do
    if [ "${#step}" -gt 3 ] || [ "$step" -lt 1 ] || [ "$step" -gt 100 ]; then tk_die "$E_ARGS" "A step must be between 1 and 100, not ${step}."; fi
  done
  tk_banner "Move the requests for ${svc} to the new lane in steps (${steps}%)" 1 0
  tk_tmpfile lanegate; gate="$TK_TMPFILE"
  for step in $(printf '%s' "$steps" | tr ',' ' '); do
    step=$((10#$step))
    tk_note "Step ${step}%:"
    tk__lane_guard "$svc" "$step" || tk_die "$E_HEALTH" "$TK_ERR"
    if ! tk__lane_apply "$svc" "$step"; then
      [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
      case "$TK_CLASS" in "$E_UNSUPPORTED"|"$E_NOTFOUND") exit "$TK_CLASS" ;; esac
      code="$TK_CLASS"
      tk_note "A route could not be changed. All requests go back to the main lane."
      tk__lane_apply "$svc" 0 || tk_note "HINT: the routes could not be put back either. Run rollback-image-upgrade --name ${svc} as soon as the cluster answers again."
      exit "$code"
    fi
    [ "$TK_LANE_CHANGED" -ne 0 ] || tk_note "  the routes are at ${step}% already."
    [ "${OPT_DRY_RUN:-}" = true ] && continue
    if [ "$pause" -gt 0 ]; then
      tk_note "  watching the new version for ${pause} second(s) ..."
      sleep "$pause"
    fi
    tk_lane_gate "$svc" > "$gate" || tk_die "$TK_CLASS" "The new version could not be checked: ${TK_ERR}"
    awk -F '\t' '$1 == "NOT CHECKED" { printf "  not checked: %s (%s)\n", $2, $3 }' "$gate" >&2
    if grep '^PROBLEM' "$gate" > /dev/null; then
      awk -F '\t' '$1 == "PROBLEM" { printf "  PROBLEM: %s: %s\n", $2, $3 }' "$gate" >&2
      tk_note "The new version is not healthy. All requests go back to the main lane."
      tk__lane_apply "$svc" 0 || tk__lane_fail "$svc"
      tk__lane_main_hint "$svc"
      tk_die "$E_HEALTH" "The upgrade of ${svc} was stopped at ${step}% and every request goes to the main lane again. The new version still runs, without requests, so that you can look at it (get-image-upgrade-status). Remove it with rollback-image-upgrade."
    fi
    tk_note "  the new version is healthy at ${step}%."
  done
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "DRY RUN: the API server checked the route changes of every step. Nothing was changed."
  else
    tk_note "Done: ${step}% of the requests for ${svc} go to the new lane."
  fi
  return 0
}
TK_TPL_FIRST_IMAGE='{{range $i, $c := .spec.template.spec.containers}}{{if eq $i 0}}{{$c.image}}{{end}}{{end}}'
# tk_lane_tag SERVICE [LANE] : the version (image tag) a lane runs; LANE is
# current or candidate. Prints nothing when the lane is not deployed.
tk_lane_tag() {
  local svc="$1" lane="${2:-current}" dep img last
  dep="$svc"; [ "$lane" = candidate ] && dep="${svc}${TK_LANE_SUFFIX}"
  tk__tpl_rows "$TK_TPL_FIRST_IMAGE" deployment "$dep" "--namespace=$(tk_effective_namespace)" --ignore-not-found || return "$TK_RC"
  img="$(head -n 1 "$TK_ROWS_FILE")"; img="${img%%@*}"; last="${img##*/}"
  case "$last" in *:*) printf '%s\n' "${last##*:}" ;; esac
  return 0
}
# tk_lane_exists SERVICE : true while an upgrade is in progress, that is while
# the Helm release or the Deployment of the new-version lane exists.
tk_lane_exists() {
  local cand="${1}${TK_LANE_SUFFIX}" ns
  ns="$(tk_effective_namespace)"
  tk__helm_exec 0 status "$cand" "--namespace=${ns}" > /dev/null && return 0
  if [ "$TK_CLASS" != "$E_NOTFOUND" ]; then return "$TK_RC"; fi
  tk__tpl_rows '{{.metadata.name}}' deployment "$cand" "--namespace=${ns}" --ignore-not-found || return "$TK_RC"
  if [ -s "$TK_ROWS_FILE" ]; then TK_RC=0; return 0; fi
  TK_ERR=""; TK_CLASS="$E_NOTFOUND"; TK_RC=1
  return 1
}
TK_TPL_HPAS='{{range .items}}{{.metadata.name}}{{"\t"}}{{.spec.scaleTargetRef.kind}}{{"\t"}}{{.spec.scaleTargetRef.name}}{{"\t"}}{{if .spec.minReplicas}}{{.spec.minReplicas}}{{else}}1{{end}}{{"\t"}}{{.spec.maxReplicas}}{{"\n"}}{{end}}'
# tk_lane_autoscalers SERVICE : the HorizontalPodAutoscalers that scale the
# main lane of a service, one line each, for people. KEDA makes such an
# autoscaler for every ScaledObject, so those are found too.
tk_lane_autoscalers() {
  tk__tpl_rows "$TK_TPL_HPAS" horizontalpodautoscalers.autoscaling "--namespace=$(tk_effective_namespace)" || return "$TK_RC"
  awk -F '\t' -v s="$1" '$2 == "Deployment" && $3 == s { printf "HorizontalPodAutoscaler %s keeps %s between %s and %s pod(s)\n", $1, s, $4, $5 }' "$TK_ROWS_FILE"
  TK_RC=0
  return 0
}
TK_TPL_REPLICAS='{{if .spec.replicas}}{{.spec.replicas}}{{else}}0{{end}}'
# tk_lane_replicas SERVICE : how many pods the new-version lane gets: as many
# as the current lane wants, and never fewer than two.
tk_lane_replicas() {
  local n
  tk__tpl_rows "$TK_TPL_REPLICAS" deployment "$1" "--namespace=$(tk_effective_namespace)" || return "$TK_RC"
  n="$(head -n 1 "$TK_ROWS_FILE")"
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  [ "$n" -ge 2 ] || n=2
  printf '%s\n' "$n"
  return 0
}
# tk_helm_values_file RELEASE : write the values a release was installed with
# into a private temporary file; print its path (also left in TK_VALUES_FILE).
tk_helm_values_file() {
  local rel="$1"
  tk_tmpfile "values-${rel}"; TK_VALUES_FILE="${TK_TMPFILE}.yaml"
  ( umask 077; : > "$TK_VALUES_FILE" )
  tk__helm_exec 0 get values "$rel" "--namespace=$(tk_effective_namespace)" -o yaml > "$TK_VALUES_FILE" || return "$TK_RC"
  # A release installed without any value prints the word null.
  if [ "$(tr -d ' \r\n' < "$TK_VALUES_FILE")" = null ]; then printf '{}\n' > "$TK_VALUES_FILE"; fi
  printf '%s\n' "$TK_VALUES_FILE"
  return 0
}
TK_TPL_LANE_SOURCE='{{if .metadata.labels}}{{index .metadata.labels "helm.sh/chart"}}{{end}}{{"\t"}}{{if .spec.template.metadata.labels}}{{index .spec.template.metadata.labels "app.kubernetes.io/name"}}{{end}}{{"\t"}}{{.spec.template.spec.serviceAccountName}}'
# tk_lane_start SERVICE TAG : deploy the new version next to the current one
# as its own Helm release SERVICE-candidate. It gets every setting of the
# current release, the new image, the same service account and at least two
# pods. Nothing is routed to it yet.
tk_lane_start() {
  local svc="$1" tag="$2" ns cand line chart appname sa n cf saved image
  ns="$(tk_effective_namespace)"; cand="${svc}${TK_LANE_SUFFIX}"
  tk__images_tag_ok "$tag" || tk_die "$E_ARGS" "'${tag}' is not a version. Give a fixed image tag such as 1.0.1 (never 'latest')."
  tk__images_need_file || tk_die "$TK_CLASS" "$TK_ERR"
  image="$(tk_images_get "$svc" image)"
  if ! tk__tpl_rows "$TK_TPL_LANE_SOURCE" deployment "$svc" "--namespace=${ns}"; then
    case "$TK_ERR" in *NotFound*|*"not found"*) tk_die "$E_NOTFOUND" "${svc} is not deployed in namespace ${ns} (no Deployment ${svc}). Deploy it first; an upgrade needs a running version." ;; esac
    [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
    tk_kube_hint "$TK_CLASS"
    exit "$TK_CLASS"
  fi
  line="$(sed 's/<no value>//g' "$TK_ROWS_FILE" | head -n 1)"
  chart="$(printf '%s' "$line" | cut -f1)"; appname="$(printf '%s' "$line" | cut -f2)"; sa="$(printf '%s' "$line" | cut -f3)"
  case "$chart" in
    "${TK_LANE_CHART}"-*) ;;
    *) tk_die "$E_UNSUPPORTED" "${svc} was not installed with the chart helm/${TK_LANE_CHART} (its label helm.sh/chart is '${chart}'). The upgrade with two lanes copies a release of that chart; other workloads need their own upgrade." ;;
  esac
  [ -n "$appname" ] || appname="$svc"
  [ -n "$sa" ] || sa=default
  if ! tk_helm_values_file "$svc" > /dev/null; then
    [ "$TK_CLASS" = "$E_NOTFOUND" ] && tk_die "$E_NOTFOUND" "There is no Helm release ${svc} in namespace ${ns}. The upgrade copies the settings of that release."
    [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
    exit "$TK_CLASS"
  fi
  n="${OPT_REPLICAS:-}"
  if [ -z "$n" ]; then n="$(tk_lane_replicas "$svc")" || tk_die "$TK_CLASS" "$TK_ERR"; fi
  [ "$n" -ge 2 ] || tk_warn "The new version runs with one pod only (--replicas ${n}): it is not highly available while it takes requests."
  tk_tmpfile "lane-${svc}"; cf="${TK_TMPFILE}.yaml"
  {
    printf '# Written by start-image-upgrade: what makes this release the new-version lane.\n'
    printf 'nameOverride: "%s"\nfullnameOverride: "%s"\n' "$appname" "$cand"
    printf 'image:\n  repository: "%s"\n  tag: "%s"\n  digest: ""\n' "$image" "$tag"
    printf 'replicaCount: %s\nautoscaling:\n  enabled: false\n' "$n"
    printf 'serviceAccount:\n  create: false\n  name: "%s"\n' "$sa"
    printf 'podLabels:\n  tk.toolkit/lane: candidate\n'
  } > "$cf"
  tk_note "New version: ${image}:${tag} with ${n} pod(s), next to the current version of ${svc}. It gets no requests yet."
  saved="${OPT_VALUES:-}"
  if [ -n "$saved" ]; then OPT_VALUES="${TK_VALUES_FILE}
${saved}"; else OPT_VALUES="$TK_VALUES_FILE"; fi
  tk_helm_install "$cand" "${TK_ROOT}/helm/${TK_LANE_CHART}" "$ns" "" "--values=${cf}"
  OPT_VALUES="$saved"
  return 0
}
# tk_lane_promote SERVICE TAG : upgrade the main Helm release of a service to
# the image version TAG and keep all its other settings. Kubernetes replaces
# the pods one by one; when the new pods do not become Ready in time, Helm
# puts the old version back by itself.
tk_lane_promote() {
  local svc="$1" tag="$2" image saved_values saved_undo
  tk__images_tag_ok "$tag" || tk_die "$E_ARGS" "'${tag}' is not a version. Give a fixed image tag such as 1.0.1 (never 'latest')."
  tk__images_need_file || tk_die "$TK_CLASS" "$TK_ERR"
  image="$(tk_images_get "$svc" image)"
  saved_values="${OPT_VALUES:-}"; saved_undo="${OPT_ROLLBACK_ON_FAILURE:-}"
  OPT_VALUES=""; OPT_ROLLBACK_ON_FAILURE=true
  tk_helm_install "$svc" "${TK_ROOT}/helm/${TK_LANE_CHART}" "$(tk_effective_namespace)" "" --reuse-values \
    "--set-string=image.repository=${image}" "--set-string=image.tag=${tag}" "--set-string=image.digest="
  OPT_VALUES="$saved_values"; OPT_ROLLBACK_ON_FAILURE="$saved_undo"
  return 0
}
# tk_lane_remove SERVICE [SECONDS] : remove the new-version lane (its Helm
# release with Deployment, Service and pods). First wait SECONDS so that
# requests that are on their way can finish.
tk_lane_remove() {
  local svc="$1" wait="${2:-0}" ns cand
  ns="$(tk_effective_namespace)"; cand="${svc}${TK_LANE_SUFFIX}"
  case "$wait" in ''|*[!0-9]*) tk_die "$E_ARGS" "The waiting time must be a number of seconds, not '${wait}'." ;; esac
  if ! tk__helm_exec 0 status "$cand" "--namespace=${ns}" > /dev/null; then
    if [ "$TK_CLASS" != "$E_NOTFOUND" ]; then
      [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
      tk_kube_hint "$TK_CLASS"
      exit "$TK_CLASS"
    fi
    tk_note "There is no new-version lane of ${svc} in namespace ${ns} (no Helm release ${cand}). Nothing to remove."
    return 0
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "DRY RUN: would remove the Helm release ${cand} (the Deployment, Service and pods of the new-version lane). Nothing was removed."
    return 0
  fi
  if [ "$wait" -gt 0 ]; then
    tk_note "Waiting ${wait} second(s) so that requests on their way to ${cand} can finish ..."
    sleep "$wait"
  fi
  tk_helm uninstall "$cand" "--namespace=${ns}" --wait "--timeout=${OPT_TIMEOUT:-300}s" > /dev/null
  tk_note "Removed the new-version lane ${cand} (Helm release, Deployment, Service and pods)."
  return 0
}
