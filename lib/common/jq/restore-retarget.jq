# restore-retarget.jq - prepare a backed-up List for the target namespace.
#
# Arguments:
#   --arg src NAMESPACE     namespace the backup was taken from
#   --arg dst NAMESPACE     namespace to restore into
#   --rawfile skip FILE     names (kind/name, one per line, lower-case kind as
#                           "kubectl get -o name" prints them) to leave out
#
# Only one kind of reference is rewritten: service accounts named as subjects
# of RoleBindings. Host names and principals inside Istio objects are NOT
# changed; the restore script lists them so that you can review them.
($skip | split("\n") | map(select(. != ""))) as $skipped
| .items |= [
    .[]
    | select(((.metadata.name) as $n | $skipped | map(select(endswith("/" + $n))) | length) == 0)
    | if .kind == "RoleBinding" and $src != $dst
      then .subjects |= [ (. // [])[] | if .kind == "ServiceAccount" and .namespace == $src then .namespace = $dst else . end ]
      else . end
  ]
