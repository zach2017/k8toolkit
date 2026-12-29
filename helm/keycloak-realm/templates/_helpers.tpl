{{- define "keycloak-realm.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "keycloak-realm.labels" -}}
app.kubernetes.io/name: keycloak-realm
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/part-of: k8s-platform-toolkit
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{/* "true" when the client has a secret. */}}
{{- define "keycloak-realm.isConfidential" -}}
{{- if eq (default "confidential" .type) "confidential" -}}true{{- end -}}
{{- end -}}

{{/* Reject wildcard redirect URIs and password grants early, with a clear message. */}}
{{- define "keycloak-realm.validateClient" -}}
{{- range (concat (default (list) .redirectUris) (default (list) .postLogoutRedirectUris) (default (list) .webOrigins)) -}}
{{- if contains "*" . -}}
{{- fail (printf "client %s: wildcard address '%s' is not allowed. List the exact redirect URIs and origins." $.clientId .) -}}
{{- end -}}
{{- end -}}
{{- if and (include "keycloak-realm.isConfidential" .) (not .secretName) -}}
{{- fail (printf "client %s: confidential clients need secretName (a Kubernetes Secret with the key client-secret)." .clientId) -}}
{{- end -}}
{{- end -}}

{{/* Protocol mappers of a client as a list of dicts. Arguments: client, claims. */}}
{{- define "keycloak-realm.mappers" -}}
{{- $mappers := list -}}
{{- range (default (list) .client.audiences) -}}
{{- $mappers = append $mappers (dict "name" (printf "audience-%s" .) "protocol" "openid-connect" "protocolMapper" "oidc-audience-mapper" "config" (dict "included.client.audience" . "access.token.claim" "true" "id.token.claim" "false" "introspection.token.claim" "true")) -}}
{{- end -}}
{{- if eq (default "" .client.flow) "authorization-code" -}}
{{- if .claims.groups -}}
{{- $mappers = append $mappers (dict "name" "groups" "protocol" "openid-connect" "protocolMapper" "oidc-group-membership-mapper" "config" (dict "claim.name" "groups" "full.path" "false" "access.token.claim" "true" "id.token.claim" "true" "userinfo.token.claim" "true")) -}}
{{- end -}}
{{- end -}}
{{- if and .claims.roles (ne (default "" .client.type) "bearer-only-api") -}}
{{- $mappers = append $mappers (dict "name" "roles" "protocol" "openid-connect" "protocolMapper" "oidc-usermodel-realm-role-mapper" "config" (dict "claim.name" "roles" "multivalued" "true" "jsonType.label" "String" "access.token.claim" "true" "id.token.claim" "true" "userinfo.token.claim" "true")) -}}
{{- end -}}
{{- toJson $mappers -}}
{{- end -}}

{{/*
Client representation as JSON. Arguments: client, claims, withSecret, withMappers.
Password grant (directAccessGrantsEnabled) and the implicit flow are always off.
*/}}
{{- define "keycloak-realm.client" -}}
{{- $c := .client -}}
{{- $type := default "confidential" $c.type -}}
{{- $flow := default "" $c.flow -}}
{{- $attrs := dict -}}
{{- if eq $flow "authorization-code" -}}
{{- $_ := set $attrs "pkce.code.challenge.method" "S256" -}}
{{- if $c.postLogoutRedirectUris -}}
{{- $_ := set $attrs "post.logout.redirect.uris" (join "##" $c.postLogoutRedirectUris) -}}
{{- end -}}
{{- end -}}
{{- $rep := dict
    "clientId" $c.clientId
    "name" (default $c.clientId $c.name)
    "enabled" true
    "protocol" "openid-connect"
    "publicClient" (eq $type "public")
    "bearerOnly" (eq $type "bearer-only-api")
    "standardFlowEnabled" (eq $flow "authorization-code")
    "implicitFlowEnabled" false
    "directAccessGrantsEnabled" false
    "serviceAccountsEnabled" (eq $flow "client-credentials")
    "frontchannelLogout" false
    "redirectUris" (default (list) $c.redirectUris)
    "webOrigins" (default (list) $c.webOrigins)
    "attributes" $attrs -}}
{{- if $c.rootUrl -}}
{{- $_ := set $rep "rootUrl" $c.rootUrl -}}
{{- $_ := set $rep "baseUrl" "/" -}}
{{- end -}}
{{- if and .withSecret (eq $type "confidential") -}}
{{- $_ := set $rep "clientAuthenticatorType" "client-secret" -}}
{{- $_ := set $rep "secret" (printf "@@CLIENT_SECRET:%s@@" $c.clientId) -}}
{{- end -}}
{{- if .withMappers -}}
{{- $_ := set $rep "protocolMappers" (include "keycloak-realm.mappers" (dict "client" $c "claims" .claims) | fromJsonArray) -}}
{{- end -}}
{{- toPrettyJson $rep -}}
{{- end -}}
