# istio-gateway-config

Tells the shared Istio ingress gateway which host names to serve, on which
ports, and with which TLS certificate.

**In simple words:** the ingress gateway is the front door of the store. This
chart writes the sign on the door: which shop names are behind it, that the
door only opens for secure (HTTPS) visitors, and which ID card (certificate)
the doorman shows.

| Value | Default | Meaning |
|---|---|---|
| `api` | `istio` | `istio` = Istio `Gateway`; `gateway-api` = Kubernetes Gateway API `Gateway` |
| `gatewayName` | `demo-gateway` | routes refer to it as `NAMESPACE/NAME` |
| `selector` | `istio: ingressgateway` | labels of the gateway pods (AKS add-on: `istio: aks-istio-ingressgateway-external`) |
| `hosts` | the five `*.demo.local` names | real host names only; `*` is refused |
| `https.credentialName` | `demo-tls` | TLS Secret in the gateway namespace |
| `http.redirectToHttps` | `true` | plain HTTP is answered with a redirect |
| `passthrough.hosts` | none | hosts whose TLS is passed to the backend untouched |

Install it into the namespace of the gateway pods:

```bash
scripts/21-istio-routing/install-gateway-config.sh --profile kind
```

The gateway *pods* are installed separately (`install-istio-gateway`), or
managed by AKS. With `api: gateway-api` Istio creates a dedicated gateway
Deployment for this Gateway object by itself.

| Symptom | Likely cause | Check with |
|---|---|---|
| browser: connection reset on 443 | the TLS Secret is missing or in another namespace | `check-secret-exists --secret demo-tls`, `get-ingress-logs` |
| HTTP 404 from the gateway | no route for that host and path | `check-gateway-routes`, `diagnose-404` |
| certificate warning | certificate not trusted or wrong name | `validate-tls-endpoint`, `diagnose-certificate` |
