{{- define "istio-gateway-config.labels" -}}
app.kubernetes.io/name: istio-gateway-config
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: k8s-platform-toolkit
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "istio-gateway-config.validate" -}}
{{- range (concat .Values.hosts .Values.passthrough.hosts) -}}
{{- if eq . "*" -}}
{{- fail "hosts must not contain '*': a gateway that accepts every host name answers for names you never meant to publish" -}}
{{- end -}}
{{- end -}}
{{- if and .Values.https.enabled (not .Values.https.credentialName) -}}
{{- fail "https.credentialName is required when https.enabled is true" -}}
{{- end -}}
{{- end -}}
