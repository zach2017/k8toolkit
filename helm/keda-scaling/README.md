# keda-scaling

KEDA scaling rules for the demonstration workloads.

**In simple words:** KEDA is the shift manager who watches the queue at the
checkout. When the queue grows, more cashiers are called in; when the store is
quiet, they go home. A ScaledObject is the manager's rule sheet: what to
watch (the *trigger*), at which number to react (the *threshold*) and how many
cashiers there may be at least and at most.

| Value | Meaning |
|---|---|
| `scaledObjects[].target` | the Deployment (or StatefulSet) to scale |
| `minReplicas`, `maxReplicas` | the limits; `0` allows scale-to-zero |
| `pollingInterval`, `cooldownPeriod` | how often to look; how long to wait before scaling to zero |
| `triggers[]` | what to measure, in KEDA's own format (`prometheus`, `cpu`, `memory`, `cron`, `rabbitmq`, ...) |
| `fallback` | replicas to hold when a trigger cannot be read |
| `behavior` | how fast to scale up and down |
| `triggerAuthentications[]` | credentials for triggers, always from Secrets |
| `prometheusAddress` | Prometheus used by `prometheus` triggers |

## One autoscaler per workload

KEDA creates its own HorizontalPodAutoscaler (`keda-hpa-<name>`). A second,
hand-made HPA on the same Deployment fights with it. The chart refuses two
ScaledObjects for one target, and `scripts/43-troubleshooting/diagnose-keda.sh`
looks for stray HPAs. In `helm/java-application` keep
`autoscaling.enabled: false` and set `replicaCount: null`.

## Missing metrics are not good news

If Prometheus is down, a `prometheus` trigger cannot be read. That is **not**
"zero load". The `fallback` block keeps a safe number of replicas instead, and
`check-keda-scaler` reports the trigger as failing.

```bash
scripts/32-keda/install-keda-scaling.sh --namespace demo --profile kind
scripts/32-keda/check-keda-scaler.sh --namespace demo --name java-api-server
```

| Symptom | Likely cause | Check with |
|---|---|---|
| ScaledObject `READY False` | trigger cannot reach its source, or bad metadata | `check-keda-scaler`, `get-keda-logs` |
| never scales up | threshold too high, or the query returns nothing | `check-keda-metrics`, `query-prometheus` |
| replicas jump up and down | a second autoscaler, or no stabilization window | `diagnose-hpa`, `get-hpa` |
| does not scale to zero | `minReplicas` is not 0, or the trigger stays active | `verify-scale-to-zero` |
