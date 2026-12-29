# backup-secret-names.jq - what Secrets exist, WITHOUT their values:
# name, type, key names. Helm's own release records and service-account
# tokens are left out (they belong to the cluster, not to the application).
# Arguments: --arg name NAME   keep only the Secret with this name ("" = all)
.items[]
| select($name == "" or .metadata.name == $name)
| select(.type != "helm.sh/release.v1" and .type != "kubernetes.io/service-account-token")
| [.metadata.name, .type, ((.data // {}) | keys | join(","))]
| @tsv
