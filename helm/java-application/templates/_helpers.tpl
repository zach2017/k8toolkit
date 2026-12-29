{{/* Short name of the application. */}}
{{- define "java-application.name" -}}
{{- default .Release.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* Full name used for every object. */}}
{{- define "java-application.fullname" -}}
{{- default (include "java-application.name" .) .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* Labels that select the pods. Scripts rely on app.kubernetes.io/name. */}}
{{- define "java-application.selectorLabels" -}}
app.kubernetes.io/name: {{ include "java-application.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/* Labels for every object. */}}
{{- define "java-application.labels" -}}
{{ include "java-application.selectorLabels" . }}
app.kubernetes.io/version: {{ .Values.image.tag | default .Chart.AppVersion | quote }}
app.kubernetes.io/part-of: k8s-platform-toolkit
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "java-application.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{- default (include "java-application.fullname" .) .Values.serviceAccount.name -}}
{{- else -}}
{{- default "default" .Values.serviceAccount.name -}}
{{- end -}}
{{- end -}}

{{/* Image reference: digest wins over tag; "latest" is refused. */}}
{{- define "java-application.image" -}}
{{- $repo := required "image.repository is required (for example localhost:5001/java-api-server)" .Values.image.repository -}}
{{- if .Values.image.digest -}}
{{- printf "%s@%s" $repo .Values.image.digest -}}
{{- else -}}
{{- $tag := required "image.tag is required (a fixed version such as 1.0.0)" .Values.image.tag -}}
{{- if eq (toString $tag) "latest" -}}
{{- fail "image.tag must not be 'latest': use a fixed version so that rollbacks work" -}}
{{- end -}}
{{- printf "%s:%s" $repo (toString $tag) -}}
{{- end -}}
{{- end -}}

{{/*
"true" when the application is an mTLS server (java-mtls-server): its ONE
application port is HTTPS with a client certificate, so there is no plain
"http" port. Health probes and metrics stay on the plain management port.
*/}}
{{- define "java-application.mtlsServer" -}}
{{- if and .Values.mtls.enabled (eq .Values.mtls.role "server") -}}true{{- else -}}false{{- end -}}
{{- end -}}
