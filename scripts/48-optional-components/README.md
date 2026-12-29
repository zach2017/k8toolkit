# 48-optional-components - Optional components

Extra building blocks that some demonstrations use and that you may want
around the platform: a message queue, secret managers, log and trace
stores, GitOps and CI tools, a directory server.

Nothing here is part of the base installation. Each component has the same
small set of scripts - install, status, verify, errors, upgrade, uninstall
(and logs, in the logs category) - and each can be removed again without
touching the rest.

Versions are pinned in config/versions.yaml. Components installed from
public Helm charts use the chart's own defaults unless a file
config/values/COMPONENT.yaml exists; review those defaults before you rely
on a component for more than a demonstration.

GitOps mode (Argo CD plus Jenkins): Jenkins builds, tests and publishes
images and writes the new image version into Git; Argo CD applies what is
in Git to the cluster. In that mode do not also install or upgrade the same
applications with the Helm scripts - two owners of one Deployment undo each
other's changes. The diagnostic scripts stay useful either way.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-optional-components` | Show which optional components this toolkit knows and which of them are installed in the cluster. | No | `./get-optional-components.sh ` |
| `install-gateway-api-crds` | Install the Kubernetes Gateway API CRDs (the standard channel) in the version that matches the pinned Istio. | Yes | `./install-gateway-api-crds.sh --dry-run` |
| `install-rabbitmq` | Install a small RabbitMQ (one pod, management plugin, no persistent storage) for the event-driven autoscaling demonstration. | Yes | `./install-rabbitmq.sh --dry-run` |
| `uninstall-rabbitmq` | Remove the demonstration RabbitMQ and its Secrets (all queued messages are lost). | Yes (asks first) | `./uninstall-rabbitmq.sh --dry-run` |
| `install-redis` | Install a small Redis (one pod, password required, no persistence) for demonstrations. | Yes | `./install-redis.sh --dry-run` |
| `uninstall-redis` | Remove the demonstration Redis and its Secret (all cached data is lost). | Yes (asks first) | `./uninstall-redis.sh --dry-run` |
| `install-kafka` | Create a single-node Kafka cluster with the Strimzi operator (the official Strimzi example, sized for a demonstration). | Yes | `./install-kafka.sh --dry-run` |
| `get-kafka-status` | Show the state of the Kafka clusters that Strimzi manages - readiness, version, listeners and pods. | No | `./get-kafka-status.sh ` |
| `uninstall-kafka` | Delete the demonstration Kafka cluster (its volume claim, and with it the data, is kept unless you delete it). | Yes (asks first) | `./uninstall-kafka.sh --dry-run` |
| `get-rabbitmq-status` | Show the state of the demonstration RabbitMQ - pod, image, Service and restarts. | No | `./get-rabbitmq-status.sh ` |
| `get-redis-status` | Show the state of the demonstration Redis - pod, image, Service and restarts. | No | `./get-redis-status.sh ` |
| `install-external-secrets` | Install the External Secrets Operator with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-external-secrets.sh --dry-run` |
| `upgrade-external-secrets` | Upgrade the External Secrets Operator to the pinned (or given) chart version. | Yes | `./upgrade-external-secrets.sh --dry-run` |
| `uninstall-external-secrets` | Remove the External Secrets Operator (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-external-secrets.sh --dry-run` |
| `get-external-secrets-status` | Show the state of the External Secrets Operator - Helm release, pods, images and Services. | No | `./get-external-secrets-status.sh ` |
| `verify-external-secrets` | Verify that the External Secrets Operator is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-external-secrets.sh ` |
| `get-external-secrets-errors` | Collect signs of trouble in the External Secrets Operator - unready pods, blocked containers, restarts and warning events. | No | `./get-external-secrets-errors.sh ` |
| `install-keyvault-csi-provider` | Install the Azure Key Vault provider for the Secrets Store CSI driver with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-keyvault-csi-provider.sh --dry-run` |
| `upgrade-keyvault-csi-provider` | Upgrade the Azure Key Vault provider for the Secrets Store CSI driver to the pinned (or given) chart version. | Yes | `./upgrade-keyvault-csi-provider.sh --dry-run` |
| `uninstall-keyvault-csi-provider` | Remove the Azure Key Vault provider for the Secrets Store CSI driver (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-keyvault-csi-provider.sh --dry-run` |
| `get-keyvault-csi-provider-status` | Show the state of the Azure Key Vault provider for the Secrets Store CSI driver - Helm release, pods, images and Services. | No | `./get-keyvault-csi-provider-status.sh ` |
| `verify-keyvault-csi-provider` | Verify that the Azure Key Vault provider for the Secrets Store CSI driver is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-keyvault-csi-provider.sh ` |
| `get-keyvault-csi-provider-errors` | Collect signs of trouble in the Azure Key Vault provider for the Secrets Store CSI driver - unready pods, blocked containers, restarts and warning events. | No | `./get-keyvault-csi-provider-errors.sh ` |
| `install-keda-http-addon` | Install the KEDA HTTP add-on with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-keda-http-addon.sh --dry-run` |
| `upgrade-keda-http-addon` | Upgrade the KEDA HTTP add-on to the pinned (or given) chart version. | Yes | `./upgrade-keda-http-addon.sh --dry-run` |
| `uninstall-keda-http-addon` | Remove the KEDA HTTP add-on (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-keda-http-addon.sh --dry-run` |
| `get-keda-http-addon-status` | Show the state of the KEDA HTTP add-on - Helm release, pods, images and Services. | No | `./get-keda-http-addon-status.sh ` |
| `verify-keda-http-addon` | Verify that the KEDA HTTP add-on is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-keda-http-addon.sh ` |
| `get-keda-http-addon-errors` | Collect signs of trouble in the KEDA HTTP add-on - unready pods, blocked containers, restarts and warning events. | No | `./get-keda-http-addon-errors.sh ` |
| `install-strimzi` | Install the Strimzi operator for Apache Kafka with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-strimzi.sh --dry-run` |
| `upgrade-strimzi` | Upgrade the Strimzi operator for Apache Kafka to the pinned (or given) chart version. | Yes | `./upgrade-strimzi.sh --dry-run` |
| `uninstall-strimzi` | Remove the Strimzi operator for Apache Kafka (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-strimzi.sh --dry-run` |
| `get-strimzi-status` | Show the state of the Strimzi operator for Apache Kafka - Helm release, pods, images and Services. | No | `./get-strimzi-status.sh ` |
| `verify-strimzi` | Verify that the Strimzi operator for Apache Kafka is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-strimzi.sh ` |
| `get-strimzi-errors` | Collect signs of trouble in the Strimzi operator for Apache Kafka - unready pods, blocked containers, restarts and warning events. | No | `./get-strimzi-errors.sh ` |
| `install-loki` | Install Grafana Loki (log storage) with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-loki.sh --dry-run` |
| `upgrade-loki` | Upgrade Grafana Loki (log storage) to the pinned (or given) chart version. | Yes | `./upgrade-loki.sh --dry-run` |
| `uninstall-loki` | Remove Grafana Loki (log storage) (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-loki.sh --dry-run` |
| `get-loki-status` | Show the state of Grafana Loki (log storage) - Helm release, pods, images and Services. | No | `./get-loki-status.sh ` |
| `verify-loki` | Verify that Grafana Loki (log storage) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-loki.sh ` |
| `get-loki-errors` | Collect signs of trouble in Grafana Loki (log storage) - unready pods, blocked containers, restarts and warning events. | No | `./get-loki-errors.sh ` |
| `install-tempo` | Install Grafana Tempo (trace storage) with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-tempo.sh --dry-run` |
| `upgrade-tempo` | Upgrade Grafana Tempo (trace storage) to the pinned (or given) chart version. | Yes | `./upgrade-tempo.sh --dry-run` |
| `uninstall-tempo` | Remove Grafana Tempo (trace storage) (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-tempo.sh --dry-run` |
| `get-tempo-status` | Show the state of Grafana Tempo (trace storage) - Helm release, pods, images and Services. | No | `./get-tempo-status.sh ` |
| `verify-tempo` | Verify that Grafana Tempo (trace storage) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-tempo.sh ` |
| `get-tempo-errors` | Collect signs of trouble in Grafana Tempo (trace storage) - unready pods, blocked containers, restarts and warning events. | No | `./get-tempo-errors.sh ` |
| `install-argocd` | Install Argo CD (GitOps deployment) with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-argocd.sh --dry-run` |
| `upgrade-argocd` | Upgrade Argo CD (GitOps deployment) to the pinned (or given) chart version. | Yes | `./upgrade-argocd.sh --dry-run` |
| `uninstall-argocd` | Remove Argo CD (GitOps deployment) (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-argocd.sh --dry-run` |
| `get-argocd-status` | Show the state of Argo CD (GitOps deployment) - Helm release, pods, images and Services. | No | `./get-argocd-status.sh ` |
| `verify-argocd` | Verify that Argo CD (GitOps deployment) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-argocd.sh ` |
| `get-argocd-errors` | Collect signs of trouble in Argo CD (GitOps deployment) - unready pods, blocked containers, restarts and warning events. | No | `./get-argocd-errors.sh ` |
| `install-jenkins` | Install Jenkins (build server) with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-jenkins.sh --dry-run` |
| `upgrade-jenkins` | Upgrade Jenkins (build server) to the pinned (or given) chart version. | Yes | `./upgrade-jenkins.sh --dry-run` |
| `uninstall-jenkins` | Remove Jenkins (build server) (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-jenkins.sh --dry-run` |
| `get-jenkins-status` | Show the state of Jenkins (build server) - Helm release, pods, images and Services. | No | `./get-jenkins-status.sh ` |
| `verify-jenkins` | Verify that Jenkins (build server) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-jenkins.sh ` |
| `get-jenkins-errors` | Collect signs of trouble in Jenkins (build server) - unready pods, blocked containers, restarts and warning events. | No | `./get-jenkins-errors.sh ` |
| `install-opensearch` | Install OpenSearch (search and log analytics) with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-opensearch.sh --dry-run` |
| `upgrade-opensearch` | Upgrade OpenSearch (search and log analytics) to the pinned (or given) chart version. | Yes | `./upgrade-opensearch.sh --dry-run` |
| `uninstall-opensearch` | Remove OpenSearch (search and log analytics) (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-opensearch.sh --dry-run` |
| `get-opensearch-status` | Show the state of OpenSearch (search and log analytics) - Helm release, pods, images and Services. | No | `./get-opensearch-status.sh ` |
| `verify-opensearch` | Verify that OpenSearch (search and log analytics) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-opensearch.sh ` |
| `get-opensearch-errors` | Collect signs of trouble in OpenSearch (search and log analytics) - unready pods, blocked containers, restarts and warning events. | No | `./get-opensearch-errors.sh ` |
| `install-openldap` | Install OpenLDAP (directory server) with its official Helm chart, pinned in config/versions.yaml. | Yes | `./install-openldap.sh --dry-run` |
| `upgrade-openldap` | Upgrade OpenLDAP (directory server) to the pinned (or given) chart version. | Yes | `./upgrade-openldap.sh --dry-run` |
| `uninstall-openldap` | Remove OpenLDAP (directory server) (its Helm release). CRDs and persistent volumes are kept. | Yes (asks first) | `./uninstall-openldap.sh --dry-run` |
| `get-openldap-status` | Show the state of OpenLDAP (directory server) - Helm release, pods, images and Services. | No | `./get-openldap-status.sh ` |
| `verify-openldap` | Verify that OpenLDAP (directory server) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. | No | `./verify-openldap.sh ` |
| `get-openldap-errors` | Collect signs of trouble in OpenLDAP (directory server) - unready pods, blocked containers, restarts and warning events. | No | `./get-openldap-errors.sh ` |

More: [docs/36-Production-Readiness.md](../../docs/36-Production-Readiness.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.rabbitmq.com/docs>
- <https://external-secrets.io/latest/>
- <https://strimzi.io/documentation/>
- <https://argo-cd.readthedocs.io/en/stable/>
- <https://gateway-api.sigs.k8s.io/guides/>
