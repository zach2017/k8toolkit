# backup-sanitize.jq - turn "kubectl get -o json" output into a portable List.
#
# Removes what the cluster generated (identifiers, time stamps, status, the
# namespace) so that the objects can be applied again - also into another
# namespace or another cluster. Objects that a controller owns (for example
# the HPA that KEDA makes) are left out: their owner recreates them.
#
# Arguments: --arg name NAME   keep only the object with this name ("" = all)
def unwanted_annotations: [
  "kubectl.kubernetes.io/last-applied-configuration",
  "deployment.kubernetes.io/revision",
  "pv.kubernetes.io/bind-completed",
  "pv.kubernetes.io/bound-by-controller",
  "volume.kubernetes.io/selected-node",
  "volume.kubernetes.io/storage-provisioner",
  "volume.beta.kubernetes.io/storage-provisioner",
  "autoscaling.alpha.kubernetes.io/conditions",
  "autoscaling.alpha.kubernetes.io/current-metrics"
];
def strip_meta:
  .metadata |= (
    del(.uid, .resourceVersion, .creationTimestamp, .generation, .managedFields,
        .selfLink, .ownerReferences, .namespace, .finalizers, .deletionTimestamp,
        .deletionGracePeriodSeconds)
    | if (.annotations | type) == "object"
      then .annotations |= with_entries(select(.key as $k | (unwanted_annotations | index($k)) == null))
      else . end
    | if (.annotations // {}) == {} then del(.annotations) else . end)
  | del(.status);
def strip_kind:
  if .kind == "Service" then
    .spec |= del(.clusterIP, .clusterIPs, .ipFamilies, .ipFamilyPolicy, .healthCheckNodePort)
  elif .kind == "PersistentVolumeClaim" then
    .spec |= del(.volumeName)
  elif .kind == "ServiceAccount" then
    del(.secrets)
  else . end;
{
  apiVersion: "v1",
  kind: "List",
  items: [
    .items[]
    | select($name == "" or .metadata.name == $name)
    | select(((.metadata.ownerReferences // []) | map(select(.controller == true)) | length) == 0)
    | select(.kind != "ConfigMap" or (.metadata.name != "kube-root-ca.crt" and .metadata.name != "istio-ca-root-cert"))
    | select(.kind != "ServiceAccount" or .metadata.name != "default")
    | select(.kind != "Secret" or (.type != "helm.sh/release.v1" and .type != "kubernetes.io/service-account-token"))
    | strip_meta
    | strip_kind
  ]
}
