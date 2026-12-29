# Kafka example (optional component)

`kafka-single-node.yaml` creates a one-node Kafka cluster named `demo-kafka`
with the Strimzi operator. It is the official Strimzi 1.4.0 single-node
example with other names and a smaller volume.

| Step | Script |
|---|---|
| Install the operator | `install-strimzi` |
| Create the Kafka cluster | `install-kafka` |
| Look at it | `get-kafka-status` |
| Remove the cluster | `uninstall-kafka` |

Inside the cluster Kafka answers at
`demo-kafka-kafka-bootstrap.kafka.svc.cluster.local:9092` (plain text) and
`:9093` (TLS). A KEDA `kafka` trigger uses that address as `bootstrapServers`
(`create-scaled-object --type kafka ...`).

One node means no redundancy. Use three or more nodes, TLS and
authentication for anything that matters; see the Strimzi documentation:
https://strimzi.io/documentation/
