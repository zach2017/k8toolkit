# Kubectl Command Reference

> Which `kubectl` commands the scripts run for you, and what each of them means.

This guide has 18 parts, always in the same order. New to the topic? Read parts 1 to 6. In a hurry? Go to part 10.

| | | |
|---|---|---|
| [1. What it is](#1-what-it-is) | [2. Why it matters](#2-why-it-matters) | [3. How it works](#3-how-it-works) |
| [4. Grocery store analogy](#4-grocery-store-analogy) | [5. School analogy](#5-school-analogy) | [6. Architecture diagram](#6-architecture-diagram) |
| [7. Prerequisites](#7-prerequisites) | [8. Installation steps](#8-installation-steps) | [9. Configuration](#9-configuration) |
| [10. Commands](#10-commands) | [11. Explanation of every command](#11-explanation-of-every-command) | [12. Expected output](#12-expected-output) |
| [13. Verification](#13-verification) | [14. Common mistakes](#14-common-mistakes) | [15. Troubleshooting](#15-troubleshooting) |
| [16. Security considerations](#16-security-considerations) | [17. Cleanup](#17-cleanup) | [18. Official links](#18-official-links) |

## 1. What it is

`kubectl` is the command-line program for Kubernetes. Every script in this toolkit that talks to a cluster does it through `kubectl`. This guide lists those commands, so you can learn them or run them yourself.

## 2. Why it matters

A script should never be a black box. If you know which `kubectl` command it runs, you can check it, explain it to a colleague, and do the same thing by hand when you have to.

## 3. How it works

Every script shows its commands in `--help` under WHAT IT RUNS, and prints the exact command lines with `--debug`. Reading scripts ask for exactly the fields they display, so their output is stable.

Changing scripts send manifests with `kubectl apply` and mark them with a field manager name, so that you can see later what the toolkit wrote.

## 4. Grocery store analogy

A cluster is like the whole grocery store: many departments working together under one roof.

## 5. School analogy

A cluster is like the whole school: many buildings and classrooms run as one place.

## 6. Architecture diagram

**Kubernetes architecture**

```mermaid
flowchart TB
  subgraph CP["Control plane"]
    API["API server"]
    ETCD[("etcd")]
    SCH["Scheduler"]
    CM["Controller manager"]
    API --- ETCD
    SCH --> API
    CM --> API
  end
  subgraph N1["Worker node 1"]
    K1["kubelet"]
    P1["Pod"]
    P2["Pod"]
  end
  subgraph N2["Worker node 2"]
    K2["kubelet"]
    P3["Pod"]
  end
  U["kubectl and this toolkit"] --> API
  API --> K1
  API --> K2
  K1 --> P1
  K1 --> P2
  K2 --> P3
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` within one minor version of your cluster.
- A kubeconfig with at least read permissions.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Install `kubectl` from the official page (see the tool guide).
2. Check it: `check-kubectl`.
3. Check who you are and what you may do: `check-current-user` and `get-effective-permissions`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check that kubectl is installed and new enough | `./scripts/00-prerequisites/check-kubectl.sh` | `scripts\00-prerequisites\check-kubectl.bat` |
| Print the context that toolkit scripts will use right now | `./scripts/03-contexts/get-current-context.sh` | `scripts\03-contexts\get-current-context.bat` |
| List every context in the kubeconfig and mark the current one | `./scripts/03-contexts/list-contexts.sh` | `scripts\03-contexts\list-contexts.bat` |
| Show who the cluster thinks you are and what you may do | `./scripts/15-rbac/check-current-user.sh --namespace demo` | `scripts\15-rbac\check-current-user.bat --namespace demo` |
| List everything you (or an impersonated user or service account) may do in a namespace | `./scripts/15-rbac/get-effective-permissions.sh --namespace demo` | `scripts\15-rbac\get-effective-permissions.bat --namespace demo` |
| List every resource type the cluster serves (built-in and custom) | `./scripts/02-cluster/get-cluster-api-resources.sh` | `scripts\02-cluster\get-cluster-api-resources.bat` |
| List pods with readiness, status, restarts, node and age | `./scripts/07-pods/get-pods.sh --namespace demo` | `scripts\07-pods\get-pods.bat --namespace demo` |
| Print the full kubectl description of one pod, including recent events | `./scripts/07-pods/describe-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` | `scripts\07-pods\describe-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| Print the live YAML of one pod | `./scripts/07-pods/get-pod-yaml.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` | `scripts\07-pods\get-pod-yaml.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |

### Every kubectl command the toolkit runs

This list is made from the scripts themselves. `<name>` stands for a value you give, `[...]` for an optional part.

### `kubectl annotate`

Adds, changes or removes an annotation.

Used by 3 script(s). Typical forms:

- `kubectl annotate configmap grafana-dashboard-<name> grafana_folder=<folder> --overwrite (adds --dry-run=server with --dry-run)` - for example in `import-grafana-dashboard`
- `kubectl annotate scaledobjects.keda.sh <name> autoscaling.keda.sh/paused- autoscaling.keda.sh/paused-replicas- (adds --dry-run=server with --dry-run)` - for example in `resume-scaled-object`
- `kubectl annotate scaledobjects.keda.sh <name> autoscaling.keda.sh/paused-replicas=<replicas> autoscaling.keda.sh/paused- --overwrite (adds --dry-run=server with --dry-run)` - for example in `pause-scaled-object`
- `kubectl annotate scaledobjects.keda.sh <name> autoscaling.keda.sh/paused=true autoscaling.keda.sh/paused-replicas- --overwrite (adds --dry-run=server with --dry-run)` - for example in `pause-scaled-object`

### `kubectl api-resources`

Lists the kinds of objects the cluster knows.

Used by 1 script(s). Typical forms:

- `kubectl api-resources [--api-group=<api-group>] [--namespaced=true] --sort-by=name` - for example in `get-cluster-api-resources`

### `kubectl api-versions`

Lists the API versions the cluster serves.

Used by 1 script(s). Typical forms:

- `kubectl api-versions` - for example in `get-cluster-api-versions`

### `kubectl apply`

Creates an object or updates it to match a manifest. Running it twice is safe. With `--dry-run=server` the API server only checks the manifest.

Used by 78 script(s). Typical forms:

- `kubectl apply -f <generated manifest: AuthorizationPolicy>` - for example in `allow-http-method` and 9 more
- `kubectl apply -f <generated manifest: VirtualService>` - for example in `configure-gateway-authentication` and 8 more
- `kubectl apply -f <generated manifest: DestinationRule>` - for example in `configure-circuit-breaker` and 6 more
- `kubectl apply -f <generated manifest: Pod>` - for example in `deploy-curl-test-pod` and 5 more
- `kubectl apply -f <generated manifest: PeerAuthentication>` - for example in `allow-keycloak-jwks` and 4 more

### `kubectl auth can-i`

Asks the API server what an account may do (`can-i`, `whoami`).

Used by 10 script(s). Typical forms:

- `kubectl auth can-i list pods` - for example in `check-aks-connectivity` and 3 more
- `kubectl auth can-i create customresourcedefinitions.apiextensions.k8s.io` - for example in `check-istio-prerequisites` and 2 more
- `kubectl auth can-i create deployments.apps` - for example in `check-current-user` and 1 more
- `kubectl auth can-i create mutatingwebhookconfigurations.admissionregistration.k8s.io` - for example in `check-istio-prerequisites` and 1 more
- `kubectl auth can-i list namespaces` - for example in `check-cluster-access` and 1 more

### `kubectl auth whoami`

Asks the API server what an account may do (`can-i`, `whoami`).

Used by 5 script(s). Typical forms:

- `kubectl auth whoami -o jsonpath={.status.userInfo.username}` - for example in `check-cluster-access` and 3 more
- `kubectl auth whoami -o go-template=<fields>` - for example in `check-current-user`
- `kubectl auth whoami -o jsonpath={.status.userInfo.groups}` - for example in `check-cluster-permissions`

### `kubectl cluster-info`

Prints the addresses of the control plane.

Used by 1 script(s). Typical forms:

- `kubectl cluster-info` - for example in `get-cluster-info`

### `kubectl config get-contexts`

Reads or changes the kubeconfig file on this computer. Only the context scripts change it.

Used by 2 script(s). Typical forms:

- `kubectl config get-contexts -o name` - for example in `check-kubeconfig`
- `kubectl config get-contexts <name> -o name` - for example in `switch-context`

### `kubectl config set-context`

Reads or changes the kubeconfig file on this computer. Only the context scripts change it.

Used by 1 script(s). Typical forms:

- `kubectl config set-context <ctx> --namespace=<namespace> [--kubeconfig=<kubeconfig>]` - for example in `switch-namespace`

### `kubectl config use-context`

Reads or changes the kubeconfig file on this computer. Only the context scripts change it.

Used by 1 script(s). Typical forms:

- `kubectl config use-context <name> [--kubeconfig=<kubeconfig>]` - for example in `switch-context`

### `kubectl config view`

Reads or changes the kubeconfig file on this computer. Only the context scripts change it.

Used by 5 script(s). Typical forms:

- `kubectl config view -o go-template=<fields>` - for example in `list-clusters` and 1 more
- `kubectl config view --context=<name> --minify` - for example in `describe-context`
- `kubectl config view --minify -o go-template=<fields>` - for example in `get-current-context`
- `kubectl config view -o name` - for example in `check-kubeconfig`

### `kubectl cordon`

Marks a node so that no new pods are placed on it.

Used by 1 script(s). Typical forms:

- `kubectl cordon <node> (adds --dry-run=server with --dry-run)` - for example in `cordon-node`

### `kubectl cp`

Copies a file to or from a container.

Used by 2 script(s). Typical forms:

- `kubectl cp <local-path> <ns>/<pod>:<remote-path> [--container=<container>]` - for example in `copy-file-to-pod`
- `kubectl cp <ns>/<pod>:<remote-path> <local-path> [--container=<container>]` - for example in `copy-file-from-pod`

### `kubectl create clusterrole`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 1 script(s). Typical forms:

- `kubectl create clusterrole <name> [--verb=<_>] [--resource=<_>] [--resource-name=<_>] [--non-resource-url=<_>] --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-cluster-role`

### `kubectl create clusterrolebinding`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 1 script(s). Typical forms:

- `kubectl create clusterrolebinding <name> --clusterrole=<cluster-role> [--user=<_>] [--group=<_>] [--serviceaccount=<_>] --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-cluster-role-binding`

### `kubectl create configmap`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 3 script(s). Typical forms:

- `kubectl create configmap <name> [--from-file=<_>] [--from-env-file=<env-file>] --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-configmap-from-file`
- `kubectl create configmap <name> [--from-literal=<_>] --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-configmap`
- `kubectl create configmap grafana-dashboard-<name> --from-file=<name>.json=<file> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `import-grafana-dashboard`

### `kubectl create job`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 1 script(s). Typical forms:

- `kubectl create job <job-name> --from=cronjob/<name> (adds --dry-run=server with --dry-run)` - for example in `run-cronjob`

### `kubectl create namespace`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 23 script(s). Typical forms:

- `kubectl create namespace <namespace> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `install-argocd` and 9 more
- `kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `install-grafana` and 3 more
- `kubectl create namespace <ns> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-grafana-admin-secret` and 2 more
- `kubectl create namespace <cert_manager_namespace> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `install-cert-manager`
- `kubectl create namespace <istio_gateway_namespace> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `install-istio-gateway`

### `kubectl create role`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 1 script(s). Typical forms:

- `kubectl create role <name> [--verb=<_>] [--resource=<_>] [--resource-name=<_>] --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-role`

### `kubectl create rolebinding`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 1 script(s). Typical forms:

- `kubectl create rolebinding <name> [--role=<role>] [--clusterrole=<cluster-role>] [--user=<_>] [--group=<_>] [--serviceaccount=<_>] --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-role-binding`

### `kubectl create secret`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 14 script(s). Typical forms:

- `kubectl create secret generic <name> --type=kubernetes.io/tls --from-file=tls.crt=<cert-file> --from-file=tls.key=<key-file> [--from-file=ca.crt=<ca-file>] --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-gateway-tls-secret` and 1 more
- `kubectl create secret generic <name> --from-env-file=<tmp>/secret.env --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-secret-from-env`
- `kubectl create secret generic <name> --from-literal=admin-user=<username> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-grafana-admin-secret`
- `kubectl create secret generic <name> --from-literal=client-id=<client> --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-keycloak-client-secret`
- `kubectl create secret generic <name> --from-literal=purpose=demonstration-user-passwords --dry-run=client -o yaml \| kubectl apply -f -` - for example in `create-keycloak-demo-users-secret`

### `kubectl create token`

Creates an object. The toolkit mostly uses it with `--dry-run=client -o yaml` to build a manifest that is then sent with `apply`.

Used by 1 script(s). Typical forms:

- `kubectl create token <service-account> --duration=<secs>s` - for example in `get-kiali-login-token`

### `kubectl delete`

Deletes objects. Every script that uses it asks for `--yes` and refuses protected namespaces.

Used by 31 script(s). Typical forms:

- `kubectl delete virtualservices.networking.istio.io --selector=tk.toolkit/image-upgrade=route,app.kubernetes.io/name=<name> --ignore-not-found   (at 0%: the route written for the upgrade)` - for example in `promote-image-upgrade` and 3 more
- `kubectl delete pods --selector=tk.toolkit/test-pod=true --wait=false (adds --dry-run=server with --dry-run)` - for example in `cleanup-test-pods` and 1 more
- `kubectl delete <_> (adds --dry-run=server with --dry-run)` - for example in `uninstall-istio-base`
- `kubectl delete authorizationpolicies.security.istio.io <name> (adds --dry-run=server with --dry-run)` - for example in `delete-authorization-policy`
- `kubectl delete configmap <configmap> (adds --dry-run=server with --dry-run)` - for example in `delete-configmap`

### `kubectl describe`

Prints the long, human-readable description of one object, including its recent events.

Used by 11 script(s). Typical forms:

- `kubectl describe certificates.cert-manager.io <name>` - for example in `describe-certificate`
- `kubectl describe configmap <configmap>` - for example in `describe-configmap`
- `kubectl describe deployment <name>` - for example in `describe-deployment`
- `kubectl describe horizontalpodautoscaler <name>` - for example in `describe-hpa`
- `kubectl describe ingress <name>` - for example in `describe-ingress`

### `kubectl drain`

Moves the pods off a node, respecting PodDisruptionBudgets.

Used by 1 script(s). Typical forms:

- `kubectl drain <node> [--ignore-daemonsets] [--delete-emptydir-data] [--force] [--grace-period=<grace-period>] --timeout=<timeout>s (adds --dry-run=server with --dry-run)` - for example in `drain-node`

### `kubectl exec`

Runs a command inside a container. The test scripts use it to call services from inside the cluster.

Used by 11 script(s). Typical forms:

- `kubectl exec <from-pod> -- sh -c getent hosts $0 \|\| nslookup $0 <host>` - for example in `check-dns-resolution` and 1 more
- `kubectl exec <from-pod> -- cat /etc/resolv.conf` - for example in `check-dns-resolution`
- `kubectl exec <from-pod> -- curl --silent --max-time 60 <base>/call/all` - for example in `test-java-mtls`
- `kubectl exec <from-pod> -- curl --silent --max-time <max-time> <base>` - for example in `check-java-health`
- `kubectl exec <from-pod> -- curl -sS -o /dev/null -m <max-time> -X <method> [--insecure] [--resolve] [<resolve>] -w %{http_code} <url>` - for example in `check-http-endpoint`

### `kubectl get`

Reads objects and prints them. It never changes anything. The toolkit asks for exactly the fields it shows (`-o go-template`), so the output is the same on every platform.

Used by 512 script(s). Typical forms:

- `kubectl get pods -o go-template=<fields>` - for example in `check-istio-injection` and 36 more
- `kubectl get pod <from-pod> -o go-template=<fields>` - for example in `check-dns-resolution` and 27 more
- `kubectl get services --namespace=<namespace> -o go-template=<fields>` - for example in `get-argocd-status` and 19 more
- `kubectl get pods [--selector=<selector>] -o go-template=<columns>` - for example in `get-crashloop-pods` and 14 more
- `kubectl get namespace <ns> -o go-template=<fields>` - for example in `check-istio-injection` and 13 more

### `kubectl label`

Adds, changes or removes a label.

Used by 11 script(s). Typical forms:

- `kubectl label --dry-run=server --overwrite namespace <ns> pod-security.kubernetes.io/enforce=<level>` - for example in `check-pod-security-standards`
- `kubectl label configmap grafana-dashboard-<name> grafana_dashboard=1 app.kubernetes.io/managed-by=k8s-platform-toolkit --overwrite (adds --dry-run=server with --dry-run)` - for example in `import-grafana-dashboard`
- `kubectl label namespace <istio_gateway_namespace> istio-injection=enabled --overwrite (adds --dry-run=server with --dry-run)` - for example in `install-istio-gateway`
- `kubectl label namespace <istio_gateway_namespace> istio.io/rev=<revision> istio-injection- --overwrite (adds --dry-run=server with --dry-run)` - for example in `install-istio-gateway`
- `kubectl label namespace <namespace> <key>- (adds --dry-run=server with --dry-run)` - for example in `remove-namespace-label`

### `kubectl logs`

Prints what a container wrote to its output.

Used by 47 script(s). Typical forms:

- `kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]` - for example in `export-logs` and 32 more
- `kubectl logs <pod> [--since --tail --previous --timestamps -c <container>]` - for example in `export-logs` and 8 more
- `kubectl logs <each pod> [--since --tail --previous --timestamps -c <container>]` - for example in `export-logs` and 4 more
- `kubectl logs --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> --since=<since> --tail=2000` - for example in `get-istio-errors`
- `kubectl logs --namespace=<istio_namespace> --selector=app=istiod --since=<since> --tail=2000 --prefix` - for example in `get-istio-errors`

### `kubectl patch`

Changes a few fields of an object.

Used by 29 script(s). Typical forms:

- `kubectl patch virtualservices.networking.istio.io <route> --namespace=<its namespace> --type=json --patch-file=<destinations and weights>   (adds --dry-run=server with --dry-run)` - for example in `promote-image-upgrade` and 3 more
- `kubectl patch destinationrules.networking.istio.io <name> --type=merge --patch-file=<tmp>/patch.json (adds --dry-run=server with --dry-run)` - for example in `configure-circuit-breaker` and 2 more
- `kubectl patch certificates.cert-manager.io <name> --subresource=status --type=json --patch-file=<tmp>/renew.json (adds --dry-run=server with --dry-run)` - for example in `renew-certificate` and 1 more
- `kubectl patch certificates.cert-manager.io <name> --type=merge --patch-file=<tmp>/rotation.json (adds --dry-run=server with --dry-run)` - for example in `renew-certificate` and 1 more
- `kubectl patch secret <name> --type=merge --patch-file=<tmp>/admin-password.json (adds --dry-run=server with --dry-run)` - for example in `create-grafana-admin-secret` and 1 more

### `kubectl port-forward`

Opens a local port that leads to a pod or Service. It ends when you press Ctrl+C.

Used by 9 script(s). Typical forms:

- `kubectl port-forward --namespace=<istio_gateway_namespace> --address=<address> service/<svc> <http-port>:80 <https-port>:443` - for example in `port-forward-ingress-gateway`
- `kubectl port-forward --namespace=<ns> --address=<address> <dep> <local-port>:16686` - for example in `port-forward-jaeger`
- `kubectl port-forward --namespace=<ns> --address=<address> <svc> <local-port>:20001` - for example in `port-forward-kiali`
- `kubectl port-forward --namespace=<ns> --address=<address> <svc> <local-port>:<port>` - for example in `port-forward-grafana`
- `kubectl port-forward --namespace=<ns> --address=<address> service/keycloak <local-port>:8080` - for example in `port-forward-keycloak`

### `kubectl rollout history`

Controls a rolling update: status, history, restart, undo, pause, resume.

Used by 1 script(s). Typical forms:

- `kubectl rollout history deployment/<name> [--revision=<revision>]` - for example in `get-deployment-history`

### `kubectl rollout pause`

Controls a rolling update: status, history, restart, undo, pause, resume.

Used by 1 script(s). Typical forms:

- `kubectl rollout pause deployment/<name>` - for example in `pause-deployment`

### `kubectl rollout restart`

Controls a rolling update: status, history, restart, undo, pause, resume.

Used by 6 script(s). Typical forms:

- `kubectl rollout restart deployment/<name>` - for example in `restart-deployment` and 1 more
- `kubectl rollout restart daemonset/<name>` - for example in `restart-daemonset`
- `kubectl rollout restart deployment` - for example in `restart-injected-deployment`
- `kubectl rollout restart deployment/<deployment>` - for example in `restart-injected-deployment`
- `kubectl rollout restart statefulset/<name>` - for example in `restart-statefulset`

### `kubectl rollout resume`

Controls a rolling update: status, history, restart, undo, pause, resume.

Used by 1 script(s). Typical forms:

- `kubectl rollout resume deployment/<name>` - for example in `resume-deployment`

### `kubectl rollout status`

Controls a rolling update: status, history, restart, undo, pause, resume.

Used by 13 script(s). Typical forms:

- `kubectl rollout status deployment/<name> --timeout=<timeout>s` - for example in `create-deployment` and 7 more
- `kubectl rollout status daemonset/<name> --timeout=<timeout>s` - for example in `restart-daemonset`
- `kubectl rollout status deployment/<deployment> --timeout=<timeout>s` - for example in `restart-injected-deployment`
- `kubectl rollout status deployment/rabbitmq --timeout=<timeout>s` - for example in `install-rabbitmq`
- `kubectl rollout status statefulset/<name> --timeout=<timeout>s` - for example in `restart-statefulset`

### `kubectl rollout undo`

Controls a rolling update: status, history, restart, undo, pause, resume.

Used by 1 script(s). Typical forms:

- `kubectl rollout undo deployment/<name> [--to-revision=<to-revision>] (adds --dry-run=server with --dry-run)` - for example in `rollback-deployment`

### `kubectl scale`

Sets the number of replicas.

Used by 2 script(s). Typical forms:

- `kubectl scale deployment/<name> --replicas=<replicas> (adds --dry-run=server with --dry-run)` - for example in `scale-deployment`
- `kubectl scale statefulset/<sts> --replicas=<replicas> (adds --dry-run=server with --dry-run)` - for example in `scale-keycloak`

### `kubectl set`

Changes one field of a workload, for example the image.

Used by 1 script(s). Typical forms:

- `kubectl set image deployment/<name> *=<image>:<tag> (adds --dry-run=server with --dry-run)` - for example in `update-deployment-image`
- `kubectl set image deployment/<name> <container>=<image>:<tag> (adds --dry-run=server with --dry-run)` - for example in `update-deployment-image`

### `kubectl taint`

Adds or removes a taint on a node.

Used by 2 script(s). Typical forms:

- `kubectl taint node <node> <key>- (adds --dry-run=server with --dry-run)` - for example in `remove-node-taint`
- `kubectl taint node <node> <key>:<effect> --overwrite (adds --dry-run=server with --dry-run)` - for example in `taint-node`
- `kubectl taint node <node> <key>:<effect>- (adds --dry-run=server with --dry-run)` - for example in `remove-node-taint`
- `kubectl taint node <node> <key>=<value>:<effect> --overwrite (adds --dry-run=server with --dry-run)` - for example in `taint-node`

### `kubectl top node`

Shows CPU and memory use. Needs metrics-server.

Used by 1 script(s). Typical forms:

- `kubectl top node [<node>]` - for example in `get-node-usage`

### `kubectl top nodes`

Shows CPU and memory use. Needs metrics-server.

Used by 7 script(s). Typical forms:

- `kubectl top nodes` - for example in `check-metrics-api` and 4 more
- `kubectl top nodes --sort-by=cpu` - for example in `get-node-cpu`
- `kubectl top nodes --sort-by=memory` - for example in `get-node-memory`

### `kubectl top pod`

Shows CPU and memory use. Needs metrics-server.

Used by 3 script(s). Typical forms:

- `kubectl top pod --sort-by=cpu [--selector=<selector>]` - for example in `get-pod-cpu`
- `kubectl top pod --sort-by=memory [--selector=<selector>]` - for example in `get-pod-memory`
- `kubectl top pod [<pod>] [--containers]` - for example in `get-pod-resource-usage`

### `kubectl top pods`

Shows CPU and memory use. Needs metrics-server.

Used by 3 script(s). Typical forms:

- `kubectl top pods` - for example in `check-metrics-api`
- `kubectl top pods [--containers]` - for example in `get-namespace-usage`
- `kubectl top pods [--containers] [--sort-by=<sort-by>]` - for example in `get-resource-metrics`

### `kubectl uncordon`

Allows new pods on a node again.

Used by 1 script(s). Typical forms:

- `kubectl uncordon <node> (adds --dry-run=server with --dry-run)` - for example in `uncordon-node`

### `kubectl version`

Prints the version of kubectl and of the cluster.

Used by 1 script(s). Typical forms:

- `kubectl version --client` - for example in `check-kubectl`

### `kubectl wait`

Waits until an object reaches a condition, with a time limit.

Used by 12 script(s). Typical forms:

- `kubectl wait --for=condition=Ready pod/<name> --timeout=<timeout>s` - for example in `deploy-curl-test-pod` and 5 more
- `kubectl wait --for=<for> pod/<pod> --timeout=<timeout>s` - for example in `wait-for-pod`
- `kubectl wait --for=condition=Available -f <file> --timeout=<timeout>s` - for example in `apply-deployment`
- `kubectl wait --for=condition=Ready scaledobject.keda.sh/java-api-server --namespace=<ns> --timeout=<timeout>s` - for example in `run-keda-demo`
- `kubectl wait --for=condition=Ready scaledobject.keda.sh/queue-worker --namespace=<ns> --timeout=<timeout>s` - for example in `run-keda-demo`

## 11. Explanation of every command

### `check-kubectl`

Check that kubectl is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: kubectl is the Kubernetes command-line client; every cluster script uses it. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl version --client`
- **Another example:** `./scripts/00-prerequisites/check-kubectl.sh --output json`

### `get-current-context`

Print the context that toolkit scripts will use right now.

A context is like the key ring for one particular store: it says which store you are talking to and who you are there. This script reads the current contexts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl config view --minify -o go-template=<fields>`
- **Another example:** `./scripts/03-contexts/get-current-context.sh --output json`

### `list-contexts`

List every context in the kubeconfig and mark the current one.

A context is like the key ring for one particular store: it says which store you are talking to and who you are there. This script lists the contexts that exist right now.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl config view -o go-template=<fields>`
- **Another example:** `./scripts/03-contexts/list-contexts.sh --output json`

### `check-current-user`

Show who the cluster thinks you are and what you may do.

RBAC is like the job descriptions of the store: a cashier may open the till, only the manager may open the safe. This script inspects the permission rules and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl auth whoami -o go-template=<fields>`
  - `kubectl auth can-i list pods`
  - `kubectl auth can-i get pods/log`
  - `kubectl auth can-i create pods/exec`
  - `kubectl auth can-i create deployments.apps`
  - `kubectl auth can-i get secrets`
  - ... and 5 more (see `--help`)
- **Another example:** `./scripts/15-rbac/check-current-user.sh --namespace demo --output json`

### `get-effective-permissions`

List everything you (or an impersonated user or service account) may do in a namespace.

RBAC is like the job descriptions of the store: a cashier may open the till, only the manager may open the safe. This script reads the current permission rules and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl auth can-i --list --as=<as-sa>`
  - `kubectl auth can-i --list [--as=<user>] [--as-group=<_>]`
- **Another example:** `./scripts/15-rbac/get-effective-permissions.sh --namespace demo --user jane@example.com`

### `get-cluster-api-resources`

List every resource type the cluster serves (built-in and custom).

A cluster is like the whole grocery store: many departments working together under one roof. This script reads the current cluster parts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl api-resources [--api-group=<api-group>] [--namespaced=true] --sort-by=name`
- **Another example:** `./scripts/02-cluster/get-cluster-api-resources.sh --api-group networking.istio.io`

### `get-pods`

List pods with readiness, status, restarts, node and age.

A pod is like one employee at a workstation: the place where the work actually happens. This script reads the current pods and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] [--field-selector=<field-selector>] -o go-template=<columns>`
- **Another example:** `./scripts/07-pods/get-pods.sh --namespace demo --output json`

### `describe-pod`

Print the full kubectl description of one pod, including recent events.

A pod is like one employee at a workstation: the place where the work actually happens. This script prints the full details of one pod, including recent events, so you can read its whole story.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl describe pod <pod>`

### `get-pod-yaml`

Print the live YAML of one pod.

A pod is like one employee at a workstation: the place where the work actually happens. This script reads the current pods and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <pod> -o yaml`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-kubectl` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-current-context` | The requested information on standard output. Progress and hints go to standard error. |
| `list-contexts` | The requested information on standard output. Progress and hints go to standard error. |
| `check-current-user` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-effective-permissions` | The table printed by 'kubectl auth can-i --list': resources, non-resource URLs, resource names and verbs. |
| `get-cluster-api-resources` | One row per resource type: name, short names, API version, namespaced or not, kind. |
| `get-pods` | A table with one row per item. Columns: NAMESPACE, NAME, READY, STATUS, RESTARTS, NODE, IP, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `describe-pod` | The requested information on standard output. Progress and hints go to standard error. |
| `get-pod-yaml` | The pod manifest as stored by the API server, in YAML. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/00-prerequisites/check-kubectl.sh` - Check that kubectl is installed and new enough.
- `./scripts/00-prerequisites/check-cluster-access.sh --namespace demo` - Check that the cluster answers, who you are signed in as, and that basic reads work.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Using `kubectl delete` to restart something. | Use `restart-deployment`: a rolling restart keeps the service up. |
| Using `kubectl edit` on objects a chart owns. | The next Helm upgrade overwrites it. Change the values and upgrade. |
| Forgetting `-n` and working in `default`. | Scripts take the namespace from the profile or from `--namespace`. |
| Using `--force --grace-period=0` out of habit. | It skips clean shutdown and can lose data. The toolkit never does it for you. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| "Unable to connect to the server". | `check-cluster-connectivity` |
| "Forbidden". | `check-user-permission` |
| "the server doesn't have a resource type". | `get-cluster-api-resources` |
| "context was not found". | `list-contexts` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- `kubectl get secret -o yaml` shows secret values (base64 is not encryption). The toolkit's secret scripts show names and keys only.
- Only the context scripts change your kubeconfig, and only when you start them.
- Prefer `--dry-run=server` before any change.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

This guide creates nothing.

## 18. Official links

- <https://kubernetes.io/docs/reference/kubectl/quick-reference/>
- <https://kubernetes.io/docs/reference/kubectl/>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/>
- <https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/>
- <https://kubernetes.io/docs/reference/access-authn-authz/rbac/>
- <https://kubernetes.io/docs/reference/access-authn-authz/authorization/>
- <https://kubernetes.io/docs/concepts/security/rbac-good-practices/>
- <https://kubernetes.io/docs/concepts/overview/components/>

---

Next: [Helm Command Reference](12-Helm-Command-Reference.md) - Back to the [list of guides](README.md).
