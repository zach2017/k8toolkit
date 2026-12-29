# backup-dependencies.jq - what each workload needs in order to start:
# service account, ConfigMaps, Secrets and volume claims named in its pod
# template. Output: owner, needed object (Kind/name).
def podspec:
  if .kind == "CronJob" then .spec.jobTemplate.spec.template.spec else .spec.template.spec end;
[ .items[]
  | select(.kind == "Deployment" or .kind == "StatefulSet" or .kind == "DaemonSet" or .kind == "CronJob")
  | (.kind + "/" + .metadata.name) as $owner
  | (podspec // {}) as $p
  | (
      ($p.serviceAccountName // empty | "ServiceAccount/" + .),
      ($p.imagePullSecrets[]? | .name // empty | "Secret/" + .),
      ($p.volumes[]?
        | (.configMap.name // empty | "ConfigMap/" + .),
          (.secret.secretName // empty | "Secret/" + .),
          (.persistentVolumeClaim.claimName // empty | "PersistentVolumeClaim/" + .),
          (.projected.sources[]? | (.configMap.name // empty | "ConfigMap/" + .), (.secret.name // empty | "Secret/" + .))),
      (($p.containers // []) + ($p.initContainers // []) | .[]
        | (.envFrom[]? | (.configMapRef.name // empty | "ConfigMap/" + .), (.secretRef.name // empty | "Secret/" + .)),
          (.env[]? | .valueFrom // {} | (.configMapKeyRef.name // empty | "ConfigMap/" + .), (.secretKeyRef.name // empty | "Secret/" + .)))
    )
  | [$owner, .]
] | unique | .[] | @tsv
