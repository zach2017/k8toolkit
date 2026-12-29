# 14-secrets - Secrets

List, inspect, create, rotate and delete Kubernetes Secrets without ever
printing a secret value. Values are read from protected files, environment
variables or a hidden prompt - never from command-line arguments, because
other users of a computer can read process listings.

IMPORTANT: a Kubernetes Secret is base64 ENCODED, not encrypted. Anyone who
may read the Secret can decode it. Protect Secrets with RBAC, enable
encryption at rest, and for production keep the real values in an external
secret manager (External Secrets Operator, Azure Key Vault CSI driver).

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-secrets` | List Secrets with type, key names and age (values are never shown). | No | `./get-secrets.sh --namespace demo` |
| `get-secret-metadata` | Show the type, labels, owner and key names of one Secret (values are never shown). | No | `./get-secret-metadata.sh --namespace demo --secret demo-credentials` |
| `get-secret-keys` | List the keys of one Secret with the size of each value in bytes (values are never shown). | No | `./get-secret-keys.sh --namespace demo --secret demo-credentials` |
| `check-secret-exists` | Check that a Secret exists and holds the keys an application needs, without reading the values. | No | `./check-secret-exists.sh --namespace demo --secret demo-credentials` |
| `create-secret-from-file` | Create or update a Secret from files; each file becomes one key and its content is never shown. | Yes | `./create-secret-from-file.sh --namespace demo --name demo-credentials --file password=./secrets/password.txt` |
| `create-secret-from-env` | Create or update a Secret from an env file or from environment variables, so values never appear on the command line. | Yes | `./create-secret-from-env.sh --namespace demo --name demo-credentials --env-file ./secrets/demo.env` |
| `create-tls-secret` | Create or update a TLS Secret from a certificate file and a private key file. | Yes | `./create-tls-secret.sh --namespace istio-ingress --name demo-tls --cert ./certificates/server.crt --key ./certificates/server.key` |
| `create-registry-secret` | Create or update an image pull Secret for a private container registry, without exposing the password. | Yes | `./create-registry-secret.sh --namespace demo --name registry-credentials --server myregistry.azurecr.io --username demo-pull --password-file ./secrets/registry-password.txt` |
| `rotate-secret` | Replace the value of one key of a Secret with a new value from a file, a hidden prompt or a random generator. | Yes | `./rotate-secret.sh --namespace demo --name demo-credentials --key password --value-file ./secrets/new-password.txt` |
| `delete-secret` | Delete a Secret after an explicit confirmation, warning when pods still use it. | Yes (asks first) | `./delete-secret.sh --namespace demo --secret demo-credentials --dry-run` |

More: [docs/32-Security-Best-Practices.md](../../docs/32-Security-Best-Practices.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/configuration/secret/>
- <https://kubernetes.io/docs/concepts/security/secrets-good-practices/>
- <https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/>
