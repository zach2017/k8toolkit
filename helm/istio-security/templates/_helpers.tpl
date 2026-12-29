{{- define "istio-security.labels" -}}
app.kubernetes.io/name: istio-security
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: k8s-platform-toolkit
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "istio-security.validate" -}}
{{- if and .Values.stages.defaultDeny (not .Values.stages.authorization) -}}
{{- fail "stages.defaultDeny needs stages.authorization: a default deny without allow rules blocks every request in the namespace" -}}
{{- end -}}
{{- if and .Values.stages.jwt (not .Values.jwt.issuer) -}}
{{- fail "jwt.issuer is required when stages.jwt is true" -}}
{{- end -}}
{{- end -}}
