#!/usr/bin/env bash
# =============================================================================
# tk-backup.sh - backup and restore of Kubernetes objects (Bash).
#
# A backup is a folder:
#   backup.json                 what, from where, when
#   inventory.tsv               kind, name, file           (one line per object)
#   dependencies.tsv            owner, needs, state        (what a workload needs)
#   resources/NN-KIND.json      portable List per kind; NN is the restore order
#   secrets/secrets-inventory.tsv   name, type, keys       (never the values)
#   secrets/secrets.json.enc    the Secrets, encrypted     (only on request)
#   helm/RELEASE/...            chart version and values of a Helm release
#   checksums.sha256            SHA-256 of every file above
#   README.txt                  how to use it
#
# Rules kept by this file:
#   - Secret values are left out unless --include-secrets is given, and then
#     they are stored encrypted (AES-256, key derived from a passphrase).
#   - The passphrase comes from a file or a hidden prompt, never from a
#     command line. Plain-text secrets are never written to disk.
#   - Generated fields (uid, resourceVersion, status, namespace ...) are
#     removed, so a backup can be restored into another namespace or cluster.
#   - A restore first looks for objects that already exist and stops unless
#     told what to do with them (--if-exists skip|overwrite).
# Needs: jq (and openssl for encrypted secrets).
# =============================================================================

TK_JQ_DIR="${TK_COMMON_DIR}/jq"
TK_ENC_ITER=200000

# tk__backup_group NAME : the kinds of a group as "ORDER:RESOURCE" words.
tk__backup_group() {
  case "$1" in
    core) printf '%s ' 10:serviceaccounts 12:roles.rbac.authorization.k8s.io 13:rolebindings.rbac.authorization.k8s.io 20:configmaps 25:persistentvolumeclaims 30:services 40:deployments.apps 41:statefulsets.apps 42:daemonsets.apps 46:cronjobs.batch 50:horizontalpodautoscalers.autoscaling 55:poddisruptionbudgets.policy 60:networkpolicies.networking.k8s.io 65:ingresses.networking.k8s.io ;;
    rbac) printf '%s ' 10:serviceaccounts 12:roles.rbac.authorization.k8s.io 13:rolebindings.rbac.authorization.k8s.io ;;
    clusterrbac) printf '%s ' 05:clusterroles.rbac.authorization.k8s.io 06:clusterrolebindings.rbac.authorization.k8s.io ;;
    istio) printf '%s ' 70:gateways.networking.istio.io 71:virtualservices.networking.istio.io 72:destinationrules.networking.istio.io 73:serviceentries.networking.istio.io 74:sidecars.networking.istio.io 75:peerauthentications.security.istio.io 76:requestauthentications.security.istio.io 77:authorizationpolicies.security.istio.io 78:telemetries.telemetry.istio.io 79:httproutes.gateway.networking.k8s.io ;;
    keda) printf '%s ' 80:triggerauthentications.keda.sh 81:scaledobjects.keda.sh 82:scaledjobs.keda.sh ;;
    monitoring) printf '%s ' 85:servicemonitors.monitoring.coreos.com 86:podmonitors.monitoring.coreos.com 87:prometheusrules.monitoring.coreos.com ;;
    certs) printf '%s ' 90:issuers.cert-manager.io 91:certificates.cert-manager.io ;;
    none|helm|'') ;;
    [0-9][0-9]:*) printf '%s ' "$1" ;;
    *) tk_die "$E_GENERAL" "Library error: unknown backup group '$1'." ;;
  esac
}
# tk__backup_kinds GROUPS : expand a comma-separated list of groups.
tk__backup_kinds() {
  local rest="$1" g
  while [ -n "$rest" ]; do
    g="${rest%%,*}"
    tk__backup_group "$g"
    case "$rest" in *,*) rest="${rest#*,}" ;; *) rest="" ;; esac
  done
}
tk__need_jq() {
  tk_has jq || tk_die "$E_DEP" "jq is needed for backups and restores. Install it (install-local-tool --tool jq) and try again."
}
# tk__passphrase_file : put the passphrase into a private temporary file and
# leave its path in TK_TMPFILE. Source: --passphrase-file, or a hidden prompt.
tk__passphrase_file() {
  local pf="${OPT_PASSPHRASE_FILE:-}"
  if [ -n "$pf" ] && [ ! -f "$pf" ]; then tk_die "$E_ARGS" "Passphrase file not found: ${pf}"; fi
  tk__secret_to_file "$pf" "" "" "Passphrase for the encrypted Secrets (it is not shown)"
  [ -s "$TK_TMPFILE" ] || tk_die "$E_ARGS" "The passphrase is empty."
}
# tk__checksums DIR : write checksums.sha256 for every file in the backup.
tk__checksums() {
  local dir="$1" f
  ( cd "$dir" && find . -type f ! -name checksums.sha256 | LC_ALL=C sort ) | while IFS= read -r f; do
    f="${f#./}"
    printf '%s  %s\n' "$(tk_sha256 "${dir}/${f}")" "$f"
  done > "${dir}/checksums.sha256"
}
# tk__backup_meta DIR LABEL GROUPS SELECTOR NAME SECRETS : write backup.json and README.txt.
tk__backup_meta() {
  local dir="$1" label="$2" groups="$3" selector="$4" name="$5" secrets="$6" objects=0
  [ -f "${dir}/inventory.tsv" ] && objects="$(grep -c . "${dir}/inventory.tsv" || true)"
  jq -n \
    --arg tool "k8s-platform-toolkit" --arg version "${TK_VERSION:-}" --arg created "$(tk_now_iso)" \
    --arg context "$(tk_context_name)" --arg server "$(tk_server_url)" --arg kubernetes "$(tk_k8s_server_version 2>/dev/null || true)" \
    --arg namespace "${OPT_NAMESPACE:-}" --arg label "$label" --arg groups "$groups" --arg selector "$selector" --arg name "$name" \
    --arg secrets "$secrets" --argjson objects "${objects:-0}" \
    '{tool: $tool, toolVersion: $version, formatVersion: 1, created: $created, source: {context: $context, server: $server, kubernetes: $kubernetes, namespace: $namespace}, selection: {label: $label, groups: $groups, selector: $selector, name: $name}, objects: $objects, secrets: $secrets}' \
    > "${dir}/backup.json"
  cat > "${dir}/README.txt" <<EOF
Kubernetes Platform Toolkit backup
==================================
Taken:      $(tk_now_iso)
Namespace:  ${OPT_NAMESPACE:-}   (context: $(tk_context_name))
Selection:  ${label}

What is in this folder
  backup.json         where this backup comes from
  inventory.tsv       every saved object (kind, name, file)
  dependencies.tsv    what each workload needs (ConfigMaps, Secrets, volumes)
  resources/          the objects, cleaned of cluster-generated fields
  secrets/            names of the Secrets; their values only if you asked
                      for them (--include-secrets), and then encrypted
  checksums.sha256    fingerprints of all files

What is NOT in this folder
  - Data inside volumes and databases. Back those up with
    backup-keycloak-database, backup-postgresql or backup-persistent-data.
  - Secret values, unless secrets/secrets.json.enc exists.
  - Pods, ReplicaSets and other objects that Kubernetes recreates by itself.

Check it:    validate-backup --backup-dir THIS-FOLDER
Restore it:  restore-namespace --namespace TARGET --backup-dir THIS-FOLDER --dry-run
EOF
}

# tk_backup_run DIR LABEL GROUPS SELECTOR NAME SECRETS  (verb backup-run)
#   SECRETS: none | auto   (auto: names always, values when --include-secrets)
tk_backup_run() {
  local dir="$1" label="$2" groups="$3" selector="${4:-}" name="${5:-}" secmode="${6:-auto}"
  local ns="${OPT_NAMESPACE:-}" real="$1" spec order kind rawf outf n total=0 selarg=() secstate="none" pw depf line owner need state
  tk__need_jq
  [ -n "$ns" ] || tk_die "$E_ARGS" "A namespace is required."
  if [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
    tk_die "$E_CONFLICT" "The folder ${dir} already exists and is not empty. Backups never overwrite each other: choose another --output-dir."
  fi
  if [ "${OPT_INCLUDE_SECRETS:-}" = true ] && [ "$secmode" = none ]; then
    tk_die "$E_ARGS" "--include-secrets does not apply to this script."
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_tmpdir; dir="${TK_TMPDIR}/backup-preview"
  fi
  ( umask 077; mkdir -p "${dir}/resources" ) || tk_die "$E_GENERAL" "Cannot create the folder ${dir}."
  : > "${dir}/inventory.tsv"
  tk_tmpfile deps; depf="$TK_TMPFILE"; : > "$depf"
  [ -n "$selector" ] && selarg=("--selector=${selector}")
  for spec in $(tk__backup_kinds "$groups"); do
    order="${spec%%:*}"; kind="${spec#*:}"
    tk_tmpfile raw; rawf="$TK_TMPFILE"
    tk__kube_exec 0 0 0 get "$kind" "--namespace=${ns}" ${selarg[@]+"${selarg[@]}"} -o json > "$rawf"
    if [ "$TK_RC" -ne 0 ]; then
      case "$TK_ERR" in
        *"doesn't have a resource type"*|*"could not find the requested resource"*|*"no matches for kind"*)
          tk_debug "skip ${kind}: this cluster does not have it"; continue ;;
      esac
      [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
      tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"
    fi
    outf="${dir}/resources/${order}-${kind}.json"
    jq --arg name "$name" -f "${TK_JQ_DIR}/backup-sanitize.jq" "$rawf" > "$outf" || tk_die "$E_GENERAL" "Could not process the ${kind} of namespace ${ns}."
    n="$(jq '.items | length' "$outf")"
    if [ "${n:-0}" -eq 0 ]; then rm -f "$outf"; continue; fi
    jq -r -f "${TK_JQ_DIR}/backup-inventory.jq" "$outf" | while IFS= read -r line; do printf '%s\tresources/%s-%s.json\n' "$line" "$order" "$kind"; done >> "${dir}/inventory.tsv"
    jq -r -f "${TK_JQ_DIR}/backup-dependencies.jq" "$outf" >> "$depf"
    total=$((total + n))
    tk_note "  saved ${n} ${kind}"
  done
  # --- Secrets: names always, values only on request and only encrypted
  if [ "$secmode" != none ]; then
    tk_tmpfile secraw; rawf="$TK_TMPFILE"; : > "$rawf"; chmod 600 "$rawf"
    tk__kube_exec 0 0 0 get secrets "--namespace=${ns}" ${selarg[@]+"${selarg[@]}"} -o json > "$rawf"
    if [ "$TK_RC" -ne 0 ]; then
      : > "$rawf"
      if [ "$TK_CLASS" = "$E_PERM" ] && [ "${OPT_INCLUDE_SECRETS:-}" != true ]; then
        tk_warn "You may not read Secrets in namespace ${ns}; their names are missing from this backup."
      else
        [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
        tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"
      fi
    else
      ( umask 077; mkdir -p "${dir}/secrets" )
      jq -r --arg name "$name" -f "${TK_JQ_DIR}/backup-secret-names.jq" "$rawf" > "${dir}/secrets/secrets-inventory.tsv"
      n="$(grep -c . "${dir}/secrets/secrets-inventory.tsv" || true)"
      if [ "${n:-0}" -eq 0 ]; then
        rm -f "${dir}/secrets/secrets-inventory.tsv"; rmdir "${dir}/secrets" 2>/dev/null || true
      else
        secstate="names"
        tk_note "  noted ${n} secret name(s) - without values"
        if [ "${OPT_INCLUDE_SECRETS:-}" = true ]; then
          tk_has openssl || tk_die "$E_DEP" "openssl is needed to encrypt the Secrets."
          if [ "${OPT_DRY_RUN:-}" = true ]; then
            tk_note "  PREVIEW: the values of ${n} secret(s) would be stored encrypted (passphrase not asked in a dry run)"
          else
            tk__passphrase_file; pw="$TK_TMPFILE"
            jq --arg name "$name" -f "${TK_JQ_DIR}/backup-sanitize.jq" "$rawf" \
              | openssl enc -aes-256-cbc -pbkdf2 -iter "$TK_ENC_ITER" -md sha256 -salt -pass "file:${pw}" -out "${dir}/secrets/secrets.json.enc"
            if [ "${PIPESTATUS[0]}" -ne 0 ] || [ "${PIPESTATUS[1]}" -ne 0 ]; then
              : > "$rawf"; : > "$pw"; rm -f "${dir}/secrets/secrets.json.enc"
              tk_die "$E_GENERAL" "Encrypting the Secrets failed. Nothing with secret values was written."
            fi
            : > "$pw"
            secstate="encrypted"
            tk_note "  stored ${n} secret(s) ENCRYPTED in secrets/secrets.json.enc"
          fi
        fi
      fi
      : > "$rawf"
    fi
  fi
  # --- Dependencies with their state in this backup
  : > "${dir}/dependencies.tsv"
  LC_ALL=C sort -u "$depf" | while IFS="$(printf '\t')" read -r owner need; do
    [ -n "$owner" ] || continue
    state="NOT in this backup"
    case "$need" in
      Secret/*)
        if [ -f "${dir}/secrets/secrets-inventory.tsv" ] && cut -f1 "${dir}/secrets/secrets-inventory.tsv" | grep -x -F -- "${need#Secret/}" > /dev/null; then
          if [ "$secstate" = encrypted ]; then state="in this backup (encrypted)"; else state="name only - value NOT in this backup"; fi
        fi ;;
      *)
        if cut -f1,2 "${dir}/inventory.tsv" | tr '\t' '/' | grep -x -F -- "$need" > /dev/null; then state="in this backup"; fi ;;
    esac
    printf '%s\t%s\t%s\n' "$owner" "$need" "$state"
  done >> "${dir}/dependencies.tsv"
  if [ "$total" -eq 0 ] && [ "$secstate" = none ]; then
    # Remove only what this run created: two empty files and an empty folder.
    rm -f "${dir}/inventory.tsv" "${dir}/dependencies.tsv"
    rmdir "${dir}/resources" 2>/dev/null || true
    rmdir "$dir" 2>/dev/null || true
    tk_die "$E_NOTFOUND" "Nothing matched in namespace ${ns}: no backup was written. Check the namespace, the name and the --selector."
  fi
  tk__backup_meta "$dir" "$label" "$groups" "$selector" "$name" "$secstate"
  tk__checksums "$dir"
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "DRY RUN: this is what a backup would contain. Nothing was written to ${real}."
    printf 'KIND\tNAME\n'; cut -f1,2 "${dir}/inventory.tsv"
    return 0
  fi
  tk_note "Backup written: ${dir}"
  tk_note "  ${total} object(s); secrets: ${secstate}. Check it with: validate-backup --backup-dir ${dir}"
  if grep -q 'NOT in this backup' "${dir}/dependencies.tsv" 2>/dev/null; then
    tk_warn "Some workloads need objects whose content is not in this backup (see dependencies.tsv). A restore cannot recreate them."
  fi
  printf '%s\n' "$dir"
}

# tk_backup_helm DIR RELEASE  (verb backup-helm) : chart version and values of one release.
tk_backup_helm() {
  local dir="$1" rel="$2" ns="${OPT_NAMESPACE:-}" real="$1" hd lf vf pw state="masked"
  tk__need_jq
  if [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
    tk_die "$E_CONFLICT" "The folder ${dir} already exists and is not empty. Backups never overwrite each other: choose another --output-dir."
  fi
  tk_tmpfile hlist; lf="$TK_TMPFILE"
  tk__helm_exec 0 list "--namespace=${ns}" "--filter=^${rel}\$" --output=json > "$lf"
  if [ "$TK_RC" -ne 0 ]; then [ -n "$TK_ERR" ] && tk_note "$TK_ERR"; exit "$TK_CLASS"; fi
  if [ "$(jq 'length' "$lf" 2>/dev/null || echo 0)" -eq 0 ]; then
    tk_die "$E_NOTFOUND" "Helm release ${rel} was not found in namespace ${ns}."
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "DRY RUN: would save the chart version and values of release ${rel} to ${real}. Nothing was written."
    jq -r '.[0] | "release \(.name)  chart \(.chart)  app version \(.app_version)  revision \(.revision)  status \(.status)"' "$lf"
    return 0
  fi
  hd="${dir}/helm/${rel}"
  ( umask 077; mkdir -p "$hd" ) || tk_die "$E_GENERAL" "Cannot create the folder ${hd}."
  jq '.[0] | {name, namespace, revision, updated, status, chart, appVersion: .app_version, chartName: (.chart | sub("-[0-9][^-]*(-[A-Za-z0-9.]+)?$"; "")), chartVersion: (.chart | capture("-(?<v>[0-9][^-]*(-[A-Za-z0-9.]+)?)$").v)}' "$lf" > "${hd}/release.json"
  tk_tmpfile hval; vf="$TK_TMPFILE"; : > "$vf"; chmod 600 "$vf"
  tk__helm_exec 0 get values "$rel" "--namespace=${ns}" --output=yaml > "$vf"
  if [ "$TK_RC" -ne 0 ]; then : > "$vf"; [ -n "$TK_ERR" ] && tk_note "$TK_ERR"; exit "$TK_CLASS"; fi
  TK_L_SEARCH="" TK_L_EXCLUDE="" TK_L_LEVEL="" TK_L_MASK=1 TK_L_JSON=0 awk -f "${TK_COMMON_DIR}/tk-logfilter.awk" < "$vf" > "${hd}/values.masked.yaml"
  if cmp -s "$vf" "${hd}/values.masked.yaml"; then
    mv "${hd}/values.masked.yaml" "${hd}/values.yaml"; state="complete"
  fi
  if [ "${OPT_INCLUDE_SECRETS:-}" = true ] && [ "$state" = masked ]; then
    tk_has openssl || tk_die "$E_DEP" "openssl is needed to encrypt the values."
    tk__passphrase_file; pw="$TK_TMPFILE"
    openssl enc -aes-256-cbc -pbkdf2 -iter "$TK_ENC_ITER" -md sha256 -salt -pass "file:${pw}" -in "$vf" -out "${hd}/values.yaml.enc" || { : > "$vf"; : > "$pw"; tk_die "$E_GENERAL" "Encrypting the values failed."; }
    : > "$pw"; state="encrypted"
  fi
  : > "$vf"
  : > "${dir}/inventory.tsv"; printf 'HelmRelease\t%s\thelm/%s/release.json\n' "$rel" "$rel" >> "${dir}/inventory.tsv"
  : > "${dir}/dependencies.tsv"
  tk__backup_meta "$dir" "helm release ${rel}" "helm" "" "$rel" "$state"
  tk__checksums "$dir"
  tk_note "Backup written: ${dir}"
  case "$state" in
    complete) tk_note "  Chart $(jq -r .chart "${hd}/release.json"); the values contain nothing that looks like a secret and were saved as they are." ;;
    masked) tk_warn "Values that look like passwords or keys were replaced by *** (values.masked.yaml). To be able to restore the release from this backup, run again with --include-secrets, or keep your own values file." ;;
    encrypted) tk_note "  Chart $(jq -r .chart "${hd}/release.json"); the full values are stored ENCRYPTED (values.yaml.enc), a masked copy is readable." ;;
  esac
  printf '%s\n' "$dir"
}

# tk__backup_dir_ok DIR : stop unless DIR looks like a backup.
tk__backup_dir_ok() {
  [ -d "$1" ] || tk_die "$E_NOTFOUND" "Backup folder not found: $1"
  [ -f "$1/backup.json" ] || tk_die "$E_VALIDATION" "$1 is not a backup made by this toolkit (backup.json is missing)."
}
# tk_backup_validate DIR : print one line per problem; nothing when all is well.
tk_backup_validate() {
  local dir="$1" hash path f seen
  TK_RC=0; TK_ERR=""
  if [ ! -d "$dir" ]; then printf 'the folder does not exist: %s\n' "$dir"; return 0; fi
  if ! tk_has jq; then TK_ERR="jq: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  if [ ! -f "${dir}/backup.json" ]; then printf 'backup.json is missing\n'
  elif ! jq -e '.formatVersion == 1 and (.source.namespace | type) == "string"' "${dir}/backup.json" > /dev/null 2>&1; then printf 'backup.json is damaged or has an unknown format\n'; fi
  if [ ! -f "${dir}/checksums.sha256" ]; then
    printf 'checksums.sha256 is missing: the files cannot be verified\n'
  else
    tk_tmpfile seen; seen="$TK_TMPFILE"; : > "$seen"
    while read -r hash path; do
      [ -n "$path" ] || continue
      printf '%s\n' "$path" >> "$seen"
      if [ ! -f "${dir}/${path}" ]; then printf 'missing file: %s\n' "$path"
      elif [ "$(tk_sha256 "${dir}/${path}")" != "$hash" ]; then printf 'changed since the backup was taken: %s\n' "$path"; fi
    done < "${dir}/checksums.sha256"
    ( cd "$dir" && find . -type f ! -name checksums.sha256 | LC_ALL=C sort ) | while IFS= read -r f; do
      f="${f#./}"
      grep -q -x -F -- "$f" "$seen" || printf 'file not covered by the checksums (added later?): %s\n' "$f"
    done
  fi
  for f in "${dir}"/resources/*.json; do
    [ -f "$f" ] || continue
    jq -e '.kind == "List" and (.items | type) == "array"' "$f" > /dev/null 2>&1 || printf 'not a readable object list: resources/%s\n' "${f##*/}"
  done
  return 0
}
# tk_backup_summary DIR : facts about a backup as "label<TAB>value" rows.
tk_backup_summary() {
  local dir="$1" n
  TK_RC=0
  if ! tk_has jq; then TK_ERR="jq: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  [ -f "${dir}/backup.json" ] || { TK_ERR="backup.json is missing in ${dir}"; TK_CLASS="$E_VALIDATION"; TK_RC=1; return 1; }
  jq -r '["Taken", .created], ["Source context", .source.context], ["Source server", .source.server], ["Source namespace", .source.namespace], ["Kubernetes version", .source.kubernetes], ["Selection", .selection.label], ["Selector", (if .selection.selector == "" then "(none)" else .selection.selector end)], ["Objects", (.objects | tostring)], ["Secrets", (if .secrets == "none" then "none" elif .secrets == "names" then "names only - values are NOT in the backup" elif .secrets == "encrypted" then "values included, ENCRYPTED" else .secrets end)] | @tsv' "${dir}/backup.json"
  if [ -s "${dir}/inventory.tsv" ]; then
    printf 'Kinds\t%s\n' "$(cut -f1 "${dir}/inventory.tsv" | LC_ALL=C sort | uniq -c | awk '{printf "%s%s %s", (NR > 1 ? ", " : ""), $1, $2}')"
  fi
  if [ -f "${dir}/secrets/secrets-inventory.tsv" ]; then
    n="$(grep -c . "${dir}/secrets/secrets-inventory.tsv" || true)"
    printf 'Secret names noted\t%s\n' "$n"
  fi
  return 0
}
# tk_backup_field DIR JQ-PATH : one value from backup.json, for example .source.namespace
tk_backup_field() {
  TK_RC=0
  if ! tk_has jq; then TK_ERR="jq: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  [ -f "$1/backup.json" ] || { TK_ERR="backup.json is missing in $1"; TK_CLASS="$E_VALIDATION"; TK_RC=1; return 1; }
  jq -r "$2 // empty" "$1/backup.json"
}
# tk__restore_files DIR FILTER : the resource files to restore, in order.
# FILTER is "all" or an extended regular expression matched against file names.
tk__restore_files() {
  local dir="$1" filter="$2" f
  for f in "${dir}"/resources/*.json; do
    [ -f "$f" ] || continue
    if [ "$filter" = all ] || printf '%s\n' "${f##*/}" | grep -E -q -- "$filter"; then printf '%s\n' "$f"; fi
  done
}
# tk_restore_conflicts DIR NAMESPACE [FILTER] : objects of the backup that
# already exist in the namespace, one "kind/name" per line.
tk_restore_conflicts() {
  local dir="$1" ns="$2" filter="${3:-all}" f listf
  TK_RC=0; TK_ERR=""
  tk_tmpfile rlist; listf="$TK_TMPFILE"
  tk__restore_files "$dir" "$filter" > "$listf"
  while IFS= read -r f <&3; do
    tk__kube_exec 0 0 0 get -f "$f" "--namespace=${ns}" -o name --ignore-not-found
    [ "$TK_RC" -eq 0 ] || return "$TK_RC"
  done 3< "$listf"
  return 0
}
# tk_restore_missing DIR NAMESPACE [FILTER] : objects of the backup that do
# NOT exist in the namespace, one "Kind/name" per line.
tk_restore_missing() {
  local dir="$1" ns="$2" filter="${3:-all}" f have kind name listf
  TK_RC=0; TK_ERR=""
  if ! tk_has jq; then TK_ERR="jq: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  tk_tmpfile have; have="$TK_TMPFILE"
  tk_tmpfile rlist; listf="$TK_TMPFILE"
  tk__restore_files "$dir" "$filter" > "$listf"
  while IFS= read -r f <&3; do
    tk__kube_exec 0 0 0 get -f "$f" "--namespace=${ns}" -o name --ignore-not-found > "$have"
    [ "$TK_RC" -eq 0 ] || return "$TK_RC"
    jq -r -f "${TK_JQ_DIR}/restore-names.jq" "$f" | while IFS="$(printf '\t')" read -r kind name; do
      grep -q -- "/${name}\$" "$have" || printf '%s/%s\n' "$kind" "$name"
    done
  done 3< "$listf"
  return 0
}
# tk_restore_run DIR FILTER  (verb restore-run)
#   Options used: --namespace (target), --if-exists fail|skip|overwrite,
#   --include-secrets with --passphrase-file, --dry-run.
tk_restore_run() {
  local dir="$1" filter="${2:-all}" ns="${OPT_NAMESPACE:-}" mode="${OPT_IF_EXISTS:-fail}"
  local src problems listf f exf allex tmpf n applied=0 pw rc hits verb sname
  tk__need_jq
  tk_tmpdir
  tk__backup_dir_ok "$dir"
  [ -n "$ns" ] || tk_die "$E_ARGS" "A target namespace is required."
  problems="$(tk_backup_validate "$dir")"
  if [ -n "$problems" ]; then
    printf '%s\n' "$problems" >&2
    tk_die "$E_VALIDATION" "The backup failed its integrity check (see above). Nothing was restored."
  fi
  src="$(jq -r '.source.namespace' "${dir}/backup.json")"
  tk_tmpfile rlist; listf="$TK_TMPFILE"
  tk__restore_files "$dir" "$filter" > "$listf"
  if [ ! -s "$listf" ] && [ "${OPT_INCLUDE_SECRETS:-}" != true ]; then
    tk_die "$E_NOTFOUND" "This backup holds nothing of the requested kind."
  fi
  tk__kube_exec 0 0 0 get namespace "$ns" -o name > /dev/null
  if [ "$TK_RC" -ne 0 ]; then
    tk_die "$E_NOTFOUND" "The target namespace ${ns} does not exist. Create it first (create-namespace), with the labels it needs - for example for sidecar injection."
  fi
  # --- pass 1: what already exists? is every kind known to this cluster?
  tk_tmpfile allex; allex="$TK_TMPFILE"; : > "$allex"
  while IFS= read -r f <&3; do
    exf="${TK_TMPDIR}/exists-${f##*/}.txt"
    tk__kube_exec 0 0 0 get -f "$f" "--namespace=${ns}" -o name --ignore-not-found > "$exf"
    if [ "$TK_RC" -ne 0 ]; then
      case "$TK_ERR" in
        *"no matches for kind"*|*"resource mapping not found"*|*"doesn't have a resource type"*)
          tk_die "$E_UNSUPPORTED" "The target cluster does not know the kind in ${f##*/} (its CRDs are not installed). Install the component first, or leave this kind out. Nothing was restored." ;;
      esac
      [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
      tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"
    fi
    cat "$exf" >> "$allex"
  done 3< "$listf"
  if [ "${OPT_INCLUDE_SECRETS:-}" = true ] && [ -f "${dir}/secrets/secrets-inventory.tsv" ]; then
    while IFS="$(printf '\t')" read -r sname _ <&3; do
      [ -n "$sname" ] || continue
      tk__kube_exec 0 0 0 get secret "$sname" "--namespace=${ns}" -o name --ignore-not-found >> "$allex"
      if [ "$TK_RC" -ne 0 ]; then [ -n "$TK_ERR" ] && tk_note "$TK_ERR"; tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"; fi
    done 3< "${dir}/secrets/secrets-inventory.tsv"
  fi
  n="$(grep -c . "$allex" || true)"
  if [ "${n:-0}" -gt 0 ]; then
    case "$mode" in
      fail)
        tk_note "These objects already exist in namespace ${ns}:"
        sed 's/^/  /' "$allex" >&2
        tk_die "$E_CONFLICT" "${n} object(s) of the backup already exist. Nothing was restored. Choose --if-exists skip (keep what is there) or --if-exists overwrite (replace it with the backup)." ;;
      skip) tk_note "${n} existing object(s) are kept as they are (--if-exists skip)." ;;
      overwrite) tk_warn "${n} existing object(s) will be replaced by the backup (--if-exists overwrite)." ;;
    esac
  fi
  if [ "$src" != "$ns" ]; then
    tk_note "Restoring into ANOTHER namespace: backup from '${src}', target '${ns}'."
    hits=""
    while IFS= read -r f <&3; do
      if grep -q -E "ns/${src}/|\\.${src}\\.svc|\"namespace\": *\"${src}\"|\"${src}/[a-z0-9*.-]+\"" "$f" 2>/dev/null; then hits="${hits}${f##*/} "; fi
    done 3< "$listf"
    if [ -n "$hits" ]; then
      tk_warn "These files still name the old namespace '${src}' inside the objects (host names, principals, references): ${hits}- review them after the restore; they are not rewritten."
    fi
  fi
  [ "${OPT_DRY_RUN:-}" = true ] || tk_confirm "Restore from ${dir} into namespace ${ns} (${mode} existing objects)."
  # --- pass 2: apply in restore order
  while IFS= read -r f <&3; do
    exf="${TK_TMPDIR}/exists-${f##*/}.txt"
    tmpf="${TK_TMPDIR}/apply-${f##*/}"
    if [ "$mode" = skip ]; then
      jq --arg src "$src" --arg dst "$ns" --rawfile skip "$exf" -f "${TK_JQ_DIR}/restore-retarget.jq" "$f" > "$tmpf"
    else
      jq --arg src "$src" --arg dst "$ns" --arg skip "" -f "${TK_JQ_DIR}/restore-retarget.jq" "$f" > "$tmpf"
    fi
    n="$(jq '.items | length' "$tmpf")"
    if [ "${n:-0}" -eq 0 ]; then continue; fi
    if [ "${OPT_DRY_RUN:-}" = true ]; then
      tk__kube_exec 0 0 0 apply "--namespace=${ns}" -f "$tmpf" --dry-run=server
    else
      tk__kube_exec 0 2 0 apply "--namespace=${ns}" -f "$tmpf"
    fi
    if [ "$TK_RC" -ne 0 ]; then
      [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
      if [ "$applied" -gt 0 ] && [ "${OPT_DRY_RUN:-}" != true ]; then
        tk_die "$E_PARTIAL" "The restore stopped at ${f##*/} after ${applied} file(s). Earlier files ARE applied. Fix the problem and run again with --if-exists skip."
      fi
      tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"
    fi
    applied=$((applied + 1))
  done 3< "$listf"
  # --- Secrets
  if [ "${OPT_INCLUDE_SECRETS:-}" = true ]; then
    [ -f "${dir}/secrets/secrets.json.enc" ] || tk_die "$E_NOTFOUND" "This backup holds no encrypted Secrets (it was taken without --include-secrets)."
    tk_has openssl || tk_die "$E_DEP" "openssl is needed to decrypt the Secrets."
    if [ "${OPT_DRY_RUN:-}" = true ]; then
      tk_note "PREVIEW: the encrypted Secrets would be decrypted in memory and applied (the passphrase is not asked in a dry run)."
    else
      tk__passphrase_file; pw="$TK_TMPFILE"
      # Decrypted data only ever travels through pipes, never through a file.
      if ! openssl enc -d -aes-256-cbc -pbkdf2 -iter "$TK_ENC_ITER" -md sha256 -pass "file:${pw}" -in "${dir}/secrets/secrets.json.enc" 2>/dev/null | jq -e '.kind == "List"' > /dev/null 2>&1; then
        : > "$pw"
        tk_die "$E_AUTH" "The Secrets could not be decrypted: wrong passphrase, or the file is damaged. No Secret was restored."
      fi
      # overwrite: apply replaces existing Secrets. Otherwise: create, which
      # leaves existing Secrets alone (they were reported above).
      verb=create; [ "$mode" = overwrite ] && verb=apply
      tk__kcmd 0 2 "$verb" "--namespace=${ns}" -f -
      tk_debug "run: ${TK_CMD[*]} (decrypted Secrets on standard input)"
      openssl enc -d -aes-256-cbc -pbkdf2 -iter "$TK_ENC_ITER" -md sha256 -pass "file:${pw}" -in "${dir}/secrets/secrets.json.enc" 2>/dev/null \
        | "${TK_CMD[@]}" > /dev/null 2> "${TK_TMPDIR}/secret-apply.err"; rc=$?
      if [ "$rc" -ne 0 ] && [ "$verb" = create ] && ! grep -v 'AlreadyExists' "${TK_TMPDIR}/secret-apply.err" | grep . > /dev/null; then
        rc=0
      fi
      : > "$pw"
      if [ "$rc" -ne 0 ]; then
        sed 's/data:.*/data: (hidden)/' "${TK_TMPDIR}/secret-apply.err" >&2
        tk_die "$E_PARTIAL" "Restoring the Secrets failed (see above). The other objects are restored."
      fi
      tk_note "Secrets restored from the encrypted file (values not shown)."
    fi
  elif [ -f "${dir}/secrets/secrets-inventory.tsv" ] && [ "$filter" = all ]; then
    n="$(grep -c . "${dir}/secrets/secrets-inventory.tsv" || true)"
    tk_warn "${n} Secret(s) of the backup were NOT restored: $(cut -f1 "${dir}/secrets/secrets-inventory.tsv" | tr '\n' ' ')"
    if [ -f "${dir}/secrets/secrets.json.enc" ]; then tk_note "  Their values are in the backup, encrypted: run again with --include-secrets and the passphrase."
    else tk_note "  Their values are not in the backup. Create them again (for example create-keycloak-client-secret, create-postgresql-secret, create-secret-from-file)."; fi
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "DRY RUN: the API server checked ${applied} file(s) for namespace ${ns}. Nothing was changed."
  else
    tk_note "Restored ${applied} file(s) into namespace ${ns}. Check the result: verify-restore --namespace ${ns} --backup-dir ${dir}"
  fi
  return 0
}
# tk_backup_decrypt_values DIR RELEASE OUTFILE : decrypt the Helm values of a
# release backup into a private file (verb backup-decrypt-values).
tk_backup_decrypt_values() {
  local dir="$1" rel="$2" out="$3" pw enc="$1/helm/$2/values.yaml.enc"
  [ -f "$enc" ] || tk_die "$E_NOTFOUND" "This backup holds no encrypted values for release ${rel}."
  tk_has openssl || tk_die "$E_DEP" "openssl is needed to decrypt the values."
  tk__passphrase_file; pw="$TK_TMPFILE"
  ( umask 077; : > "$out" ) || tk_die "$E_GENERAL" "Cannot write a temporary file."
  if ! openssl enc -d -aes-256-cbc -pbkdf2 -iter "$TK_ENC_ITER" -md sha256 -pass "file:${pw}" -in "$enc" -out "$out" 2>/dev/null; then
    : > "$pw"; : > "$out"
    tk_die "$E_AUTH" "The values could not be decrypted: wrong passphrase, or the file is damaged."
  fi
  : > "$pw"
}
