# backup-inventory.jq - one line per object of a List: kind, name.
.items[] | [.kind, .metadata.name] | @tsv
