# Example configs, and how to make more

Every file here is a small, complete example with a comment block that explains it in plain words. They are for reading, copying and changing. The lab scripts do not need them.

## The recipe: copy, change, rehearse, apply, check

Use the same five moves for every new config. It is how a careful cook tries a new dish: read the recipe, change one ingredient, taste it in the kitchen, then serve it, then ask how it was.

| Move | What you do | Command |
|---|---|---|
| 1. Copy | Start from the closest example. Never from a blank page. | `cp examples/security/03-network-lock-in-and-out.yaml my-policy.yaml` |
| 2. Change | Change the few lines that make it yours: name, namespace, labels, ports. Change ONE idea at a time. | your editor |
| 3. Rehearse | Ask the cluster to pretend. Nothing is changed, but typos and broken rules are caught. | `kubectl apply --dry-run=server -f my-policy.yaml` |
| 4. Apply | See exactly what will change, then do it. | `kubectl diff -f my-policy.yaml` then `kubectl apply -f my-policy.yaml` |
| 5. Check | Prove it works, and prove nothing else broke. | `scripts/10-test-traffic.sh`, `security/33-knock-on-doors.sh`, `security/50-check-all.sh` |

For Istio files add one more rehearsal: `istioctl analyze -n school` after applying.

Set up the practice namespace the Pod examples use:

```bash
kubectl create namespace examples
```

## Node affinity

| File | The idea in one line |
|---|---|
| `node-affinity/01-must-have.yaml` | Required rule: the pod MUST be on `pool=apps`. |
| `node-affinity/02-nice-to-have.yaml` | Preferred rules with weights: wishes, not demands. |
| `node-affinity/03-stay-away.yaml` | `NotIn` and `DoesNotExist`: keep away from some nodes. |
| `node-affinity/04-and-or.yaml` | AND inside one term, OR between terms. |
| `node-affinity/05-reserved-room.yaml` | A truly reserved node: taint + toleration + affinity. |
| `node-affinity/06-spread-out.yaml` | Spread copies over nodes so one failure cannot take them all. |

**To make more:** pick the label on the door (`kubectl get nodes --show-labels`), pick the operator (`In`, `NotIn`, `Exists`, `DoesNotExist`, `Gt`, `Lt`), and decide: must-have (`required...`) or nice-to-have (`preferred...` with a weight). Before applying a must-have rule, always count the nodes that match: `kubectl get nodes -l pool=apps`. Zero matches means the pod will wait forever.

## Istio traffic

| File | The idea in one line |
|---|---|
| `istio/01-canary-split.yaml` | 90% to the old version, 10% to the new one. |
| `istio/02-preview-header.yaml` | Only requests with a special header reach the new version. |
| `istio/03-mirror-traffic.yaml` | Copy real traffic to the new version; shoppers never see its answers. |
| `istio/04-timeout-and-retry.yaml` | Stop waiting after 5 seconds; quietly retry a failed try. |
| `istio/05-rest-sick-pods.yaml` | Give a pod that keeps failing a 30-second break. |

**To make more:** a VirtualService is a list of rules read from top to bottom, and the first match wins. Each rule is "if the request looks like THIS (`match`), send it THERE (`route`), with these weights". Put the most specific rule first and a catch-all rule last. Every `subset` you name must exist in the DestinationRule first.

These examples use the same object names as the lab, so applying one replaces the lab's version. Any traffic script (for example `scripts/18-rollback-to-java21.sh`) puts the lab's own card back.

## Security

| File | The idea in one line |
|---|---|
| `security/01-safe-pod.yaml` | The seven lines that make a pod pass the strictest rule book. |
| `security/02-namespace-pod-security.yaml` | Make a whole namespace refuse unsafe pods. |
| `security/03-network-lock-in-and-out.yaml` | Lock traffic in both directions, but keep DNS working. |
| `security/04-network-allow-front-door.yaml` | Only the front door's namespace may reach the School Store. |
| `security/05-least-privilege-role.yaml` | A badge that may read ConfigMaps in one namespace, nothing else. |
| `security/06-resource-quota.yaml` | A total budget for a namespace. |
| `security/07-secret-as-file.yaml` | Read a Secret from a read-only file. |
| `security/08-guest-list-by-namespace.yaml` | Let a whole namespace call one path of an app. |
| `security/09-mtls-strict-mesh-wide.yaml` | Sealed envelopes for the entire mesh. |

The ready-to-apply fixes used by the lab are in `security/fixes/`. They are examples too: each one is a few lines with a comment that says which lines to change for another app.

**To make more:** every security rule answers the same three questions. Write the answers in a sentence first, then fill in the YAML.

1. **Who or what is protected?** (a selector: which pods, which namespace)
2. **Who is asking?** (a namespace, a label, a service account)
3. **What may they do?** (a port, a path, a verb)

Start from "nobody may do anything" and add the smallest rule that lets the real work happen. Then run the check that proves it.

## Make your own check script

Copy `security/check-template.sh`. Its comment block walks you through the five steps. A check named `check-NN-something.sh` is picked up by `security/50-check-all.sh` automatically.
