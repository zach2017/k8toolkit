# restore-names.jq - the objects of a List: kind, name.
.items[] | [.kind, .metadata.name] | @tsv
