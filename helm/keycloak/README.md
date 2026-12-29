# keycloak

Keycloak from the official image `quay.io/keycloak/keycloak`, with an external
PostgreSQL database, behind the Istio ingress gateway.

**In simple words:** Keycloak is the school office that checks who you are
and hands out hall passes (tokens). Applications do not ask for your password
themselves; they send you to the office, and the office gives them a pass that
says who you are and what you may do.

## What it creates

| Object | Purpose |
|---|---|
| StatefulSet | Keycloak pods (`start`, production mode), non-root |
| Service `keycloak` | `http` 8080 (application traffic), `http-management` 9000 (health, metrics), optional `https` 8443 |
| Service `keycloak-headless` | stable pod names and port 7800 for the shared cache |
| ConfigMap `keycloak-tools` | `kc-admin.sh`, the helper the toolkit's Keycloak scripts call with `kubectl exec` |
| PodDisruptionBudget | when more than one replica |
| ServiceMonitor, NetworkPolicy | optional |

Routing (Gateway, VirtualService) and mesh policies are in `helm/istio-gateway-config`,
`helm/istio-routing` and `helm/istio-security`. The realm, clients and users are
in `helm/keycloak-realm`.

## One issuer, two ways in

A token says who issued it (the `iss` claim), for example
`https://keycloak.demo.local/realms/demorealm`. Everyone must agree on that
text, character for character.

| Who | Reaches Keycloak at | Why |
|---|---|---|
| Browser | `https://keycloak.demo.local` through the gateway | the public name with a trusted certificate |
| Pods (token, JWKS, user-info calls) | `http://keycloak.identity.svc.cluster.local:8080` | short path inside the mesh, protected by Istio mTLS |

`hostname.url` fixes the public issuer; `hostname.backchannelDynamic: true`
lets pods use the internal address for back-channel calls while tokens keep
the public issuer. `proxyHeaders: xforwarded` makes Keycloak trust the
gateway's `X-Forwarded-*` headers, so it knows the browser used HTTPS and
sets secure cookies.

## Secrets (never in values)

| Secret | Keys | Create with |
|---|---|---|
| `keycloak-admin` | `username`, `password` | `scripts/24-keycloak/create-keycloak-admin-secret.sh` |
| `keycloak-db` | `username`, `password` | `scripts/28-postgresql/create-postgresql-secret.sh` |

The administrator account is created on the very first start. The same Secret
is mounted as files so that `kc-admin.sh` can sign in **inside the pod**; the
password never appears on a command line and is never printed.

## Install

```bash
scripts/24-keycloak/install-keycloak.sh --profile kind
```

## Important values

| Value | Default | Meaning |
|---|---|---|
| `hostname.url` | `https://keycloak.demo.local` | public address and token issuer base (must be https) |
| `hostname.adminUrl` | empty | separate address for the admin console (empty = not public) |
| `database.host`, `database.name` | in-cluster PostgreSQL, `keycloak` | where the data lives |
| `database.existingSecret`, `admin.existingSecret` | `keycloak-db`, `keycloak-admin` | Secrets with credentials |
| `replicaCount`, `cache.mode` | `1`, `ispn` | more than one pod needs `ispn` |
| `mode` | `production` | `development` runs `start-dev` for an isolated local demo only |
| `https.enabled`, `https.existingSecret` | `false` | HTTPS on 8443 inside the pod (end-to-end TLS, or `https://localhost:8443` via port-forward) |
| `metrics.enabled`, `health.enabled` | `true` | endpoints on the management port 9000 |

Environment files: `values-kind.yaml`, `values-docker-desktop.yaml`, `values-aks.yaml`.

## Local access without the gateway

`https://localhost:8443` works with `https.enabled: true` and a port-forward
(`scripts/10-services/port-forward-service.sh --namespace identity --service keycloak --local-port 8443 --remote-port 8443`).
Remember that tokens
still carry the issuer from `hostname.url`. For a purely local demo set
`hostname.url: https://localhost:8443` so that browser, tokens and
applications agree; a port-forward only reaches your own computer.

## Limits to know

* The first start takes minutes: Keycloak builds itself and creates its tables.
  For faster, read-only pods build an optimized image (`kc.sh build`) and start
  it with `--optimized`.
* Port 8080 is plain HTTP inside the pod. Protect it with Istio mTLS and the
  NetworkPolicy; do not expose the Service directly.
* Upgrades change the database schema. Back up first: `scripts/24-keycloak/backup-keycloak.sh`.

## Troubleshooting

| Symptom | Likely cause | Check with |
|---|---|---|
| pod restarts during the first start | startup probe too short, or database unreachable | `get-keycloak-logs`, `check-keycloak-database` |
| `password authentication failed` | `keycloak-db` differs from the database's real password | `diagnose-postgresql` |
| login page loads, then `invalid redirect_uri` | client allow-list does not contain the exact address | `check-oidc-redirect`, `configure-keycloak-redirect-uri` |
| token rejected: issuer mismatch | application or Istio expects another issuer text | `check-keycloak-issuer`, `check-oidc-issuer` |
| mixed-content or cookie problems | Keycloak does not see HTTPS (proxy headers) | `check-keycloak-hostname` |
