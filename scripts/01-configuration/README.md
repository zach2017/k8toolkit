# 01-configuration - Configuration Profiles

Profiles hold the settings of one environment (kind, docker-desktop, aks,
generic, onprem, airgap). Precedence, highest first: command-line arguments,
environment variables (TK_<KEY>, then <KEY>), the selected profile file,
config/defaults.env. Values that look like credentials are masked when shown.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `list-config-profiles` | List the configuration profiles and show which one is active. | No | `./list-config-profiles.sh ` |
| `initialize-config` | Create your own profile files (config/NAME.env) from the examples. | No | `./initialize-config.sh ` |
| `select-config-profile` | Remember a profile as the default for later commands on this computer. | No | `./select-config-profile.sh --name kind` |
| `display-config` | Show every effective setting with its value and where the value came from. | No | `./display-config.sh ` |
| `get-config-value` | Print the effective value of one configuration key. | No | `./get-config-value.sh --key KEYCLOAK_NAMESPACE --profile kind` |
| `validate-config` | Check the effective configuration for missing or invalid values. | No | `./validate-config.sh ` |

More: [docs/04-Configuration-Profiles.md](../../docs/04-Configuration-Profiles.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/>
