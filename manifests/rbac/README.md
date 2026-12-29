# Least-privilege RBAC examples

Each file defines one **Role** (or ClusterRole) for a common job. A role by
itself gives nobody anything: you must *bind* it to a user, a group or a
service account.

```bash
# 1. Install the role into a namespace
scripts/15-rbac/apply-rbac-persona.sh --namespace demo --persona read-only-developer

# 2. Give it to a person, a group or a service account
scripts/15-rbac/create-role-binding.sh --namespace demo --name jane-read-only \
    --role tk-read-only-developer --user jane@example.com

# 3. Check the result
scripts/15-rbac/check-user-permission.sh --namespace demo --user jane@example.com --verb get --resource pods
scripts/15-rbac/check-user-permission.sh --namespace demo --user jane@example.com --verb get --resource secrets
```

| File | Role | For whom | May read Secrets? |
|---|---|---|---|
| `read-only-developer.yaml` | `tk-read-only-developer` | developers who look, but do not change | no |
| `application-operator.yaml` | `tk-application-operator` | people who restart, scale and roll back applications | no |
| `namespace-administrator.yaml` | `tk-namespace-administrator` | the owner of one namespace | yes (in that namespace) |
| `monitoring-service-account.yaml` | `tk-monitoring-reader` (ClusterRole) | Prometheus-style scrapers | no |
| `deployment-automation.yaml` | `tk-deployment-automation` | a CI/CD pipeline that deploys with Helm | yes (Helm stores releases in Secrets) |
| `keycloak-configuration-job.yaml` | `tk-keycloak-config-job` | the Job that configures the Keycloak realm | only the named Secrets |
| `diagnostic-workload.yaml` | `tk-diagnostic-workload` | toolkit test pods and diagnostic scripts | no |
| `backup-operator.yaml` | `tk-backup-operator` | backup scripts | yes (needed to back them up) |

## Kubernetes RBAC is not application security

Kubernetes RBAC decides **who may talk to the Kubernetes API** (list pods,
create Deployments, read Secrets). It says nothing about who may log in to the
demo applications. Application roles such as `demo-user` and `demo-admin` live
in **Keycloak** and travel inside login tokens; **Istio** AuthorizationPolicies
decide which workload may call which workload. Three separate layers:

| Layer | Question it answers | Where it is configured |
|---|---|---|
| Kubernetes RBAC | May this person or pod use the Kubernetes API? | Roles and RoleBindings (this folder) |
| Keycloak roles | May this logged-in user use this feature of the application? | Keycloak realm (helm/keycloak-realm) |
| Istio authorization | May this workload call that workload? | AuthorizationPolicy (helm/istio-security) |
