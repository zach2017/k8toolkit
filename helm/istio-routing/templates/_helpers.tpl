{{- define "istio-routing.labels" -}}
app.kubernetes.io/name: istio-routing
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: k8s-platform-toolkit
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{/* Fail when two simple routes claim the same host. */}}
{{- define "istio-routing.validate" -}}
{{- $seen := dict -}}
{{- range .Values.routes -}}
{{- if hasKey $seen .host -}}
{{- fail (printf "routes: host %s is used by both '%s' and '%s'. One VirtualService per host: competing routes are unpredictable." .host (get $seen .host) .name) -}}
{{- end -}}
{{- if eq .host "*" -}}
{{- fail (printf "route %s: host '*' is not allowed" .name) -}}
{{- end -}}
{{- $_ := set $seen .host .name -}}
{{- end -}}
{{- end -}}
