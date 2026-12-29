# Security

How the toolkit protects you from the two things that go wrong most often:
a secret that leaks, and a change in the wrong place.

**Picture it:** a school caretaker has many keys. Good habits keep that safe:
keys are never left in doors, the key cupboard is locked, and before a wall is
knocked down, someone asks twice which wall.

## What the scripts never do

- **Install software or change your operating system** on their own.
  `install-local-tool` prints the official steps; it runs a package manager
  only with `--run` and a yes from you.
- **Print secret values.** Secret scripts show names and keys. Tokens are
  written to private files (`get-access-token`), never to the screen. Reports,
  diagnostics and debug output are masked.
- **Take a password as a command-line option.** Options are visible in the
  process list and in the shell history. Passwords are generated, or read from
  a prompt or a protected file, and stored only as Kubernetes Secrets.
- **Delete without a clear yes.** Namespaces, deployments, volumes, databases,
  realms, secrets, Helm releases, node drains, CA replacement and restores over
  existing data all need `--yes` (or an interactive confirmation).
- **Touch protected places.** Namespaces in `PROTECTED_NAMESPACES` (the system
  namespaces by default) are never deleted or cleaned; destructive scripts
  refuse to run in a context listed in `PROTECTED_CONTEXTS`.
- **Change your kubeconfig** unless you start a context script
  (`switch-context`, `get-aks-credentials` ...).
- **Create, change or delete Azure infrastructure**, subscriptions, identities,
  role assignments or node pools. Scripts that can lead to charges say so.
- **Apply a fix during a diagnosis.** Diagnose scripts only read. They keep
  confirmed findings apart from possible causes.
- **Claim a dry run that did not happen.** Where the API server can check a
  change, `--dry-run` uses that. Where it cannot, the output says
  `PREVIEW ONLY`.
- **Bypass a PodDisruptionBudget** or delete local workload data when draining.
- **Use `latest`.** Component versions and images are pinned in
  `config/versions.yaml`, the versions of your services in
  `config/images.yaml`. The upgrade scripts refuse the tag `latest`.
- **Send users to a version that was not looked at.** `upgrade-image` starts a
  new version next to the running one, tests it, and moves requests to it
  only afterwards, in steps. At the first problem every request goes back.
- **Send requests back to a version that cannot answer.** Before requests
  return to the main lane the scripts count its Ready pods. With none, while
  the new lane still answers, they stop and change nothing - unless you say
  `--force`.

## Secrets

- Kubernetes Secrets are base64-**encoded**, not encrypted. Limit who may read
  them, switch on encryption at rest in your cluster, or use an external
  store. Azure Key Vault and the External Secrets Operator are supported
  (`scripts/48-optional-components`, `scripts/19-azure-aks`).
- No real secret and no private key is part of this project. The folders
  `secrets/`, `certificates/`, `backups/` and `output/` are ignored by git.
  `run-unit-tests` checks that no private key is stored in the project files.
- Backups leave Secret values out. If you include them
  (`--include-secrets`), they are encrypted with a passphrase from a protected
  file.
- Client secrets and user passwords in Keycloak are created once and kept. An
  upgrade never resets a password or rotates a client secret; rotation is its
  own script.

## Sign-in and tokens

- Browser login uses the Authorization Code flow with PKCE; programs use
  Client Credentials. The password grant is disabled.
- Redirect addresses are exact. No wildcards.
- Istio `RequestAuthentication` validates tokens; it is **not** a login. Login
  is done by Spring Security, or by a login proxy with external authorization.
- APIs answer 401 or 403. They never redirect a program to an HTML login page.
- Certificate validation and host name verification are never switched off.
- A single successful request is never taken as proof of mutual TLS; the tests
  compare a call that must work with calls that must fail.

## How input is handled

- Every argument is validated before any tool is called: Kubernetes names,
  numbers, enumerations, file paths.
- Arguments are always quoted. Nothing from input or from a configuration file
  is evaluated as shell code. Profile files are read as data.
- The image list (`config/images.yaml`) is read as data as well. Its values
  are checked before use - a version, a number, a `PORT/PATH` - and a broken
  entry stops the script with exit code 14 before the cluster is asked. The
  list holds names and versions only, never a password.
- Temporary files are created with private permissions and removed when the
  script ends, also after Ctrl+C.
- Network calls have connection and operation timeouts; retries are bounded.

## Windows execution policy

The `.bat` files start PowerShell with `-ExecutionPolicy Bypass` **for that one
process**. The policy of your user and of the computer is not changed. This is
what lets the scripts run from an unpacked archive.

If your organisation requires signed scripts:

1. Sign the `.ps1` files with your code-signing certificate.
2. Set the environment variable `TK_PS_EXECUTION_POLICY=AllSigned` (or
   `RemoteSigned`). The wrappers then use that policy instead.

`TK_PSEXE` chooses the PowerShell executable (`powershell.exe` or `pwsh.exe`).

## Demonstration material

The demonstration users (`admin`, `developer`, `user1`, `viewer`), the
demonstration certificate authority and the local registry without sign-in are
for learning. Do not use them outside a test cluster. Administration consoles
(Keycloak admin, Grafana, Prometheus, Kiali, Jaeger) are not published through
the gateway by default; reach them with the `port-forward-*` scripts.

## Checks you can run

```bash
./scripts/41-security/check-namespace-security.sh --namespace demo
./scripts/41-security/generate-security-report.sh --output html --output-file ./reports/security-report.html
./scripts/42-testing/run-security-tests.sh --namespace demo
./scripts/49-image-upgrades/compare-images.sh          # does every service run the version the image list says?
```

## Reporting a problem

If you find a security problem in the toolkit, do not open a public issue
with the details. Tell the maintainers of the repository you got it from
privately, with: what you ran, what happened, and what you expected. Never
include real secrets, tokens or kubeconfig files in a report.

## More

[docs/32-Security-Best-Practices.md](docs/32-Security-Best-Practices.md) and
[docs/36-Production-Readiness.md](docs/36-Production-Readiness.md).
