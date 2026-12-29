{{- define "keda-scaling.labels" -}}
app.kubernetes.io/name: keda-scaling
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: k8s-platform-toolkit
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{/* One workload must not be the target of two ScaledObjects. */}}
{{- define "keda-scaling.validate" -}}
{{- $seen := dict -}}
{{- range .Values.scaledObjects -}}
{{- $key := printf "%s/%s" (default "Deployment" .target.kind) .target.name -}}
{{- if hasKey $seen $key -}}
{{- fail (printf "scaledObjects: %s is the target of both '%s' and '%s'. One autoscaler per workload." $key (get $seen $key) .name) -}}
{{- end -}}
{{- $_ := set $seen $key .name -}}
{{- if lt (int .maxReplicas) (int (default 0 .minReplicas)) -}}
{{- fail (printf "scaledObject %s: maxReplicas is smaller than minReplicas" .name) -}}
{{- end -}}
{{- if not .triggers -}}
{{- fail (printf "scaledObject %s: at least one trigger is required" .name) -}}
{{- end -}}
{{- end -}}
{{- end -}}
