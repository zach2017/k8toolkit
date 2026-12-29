# 00-prerequisites - Prerequisites and Environment

Check that this computer has the tools the toolkit needs, in versions that
work together, and that it can reach the cluster. Nothing here installs
software unless you run install-local-tool and confirm.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `check-prerequisites` | Check the required tools, their versions and (optionally) access to the cluster. | No | `./check-prerequisites.sh ` |
| `check-operating-system` | Show the operating system, CPU architecture and shell, and say whether the combination is supported. | No | `./check-operating-system.sh ` |
| `check-powershell` | Check the PowerShell version available on this computer (needed for the Windows scripts). | No | `./check-powershell.sh ` |
| `check-kubeconfig` | Check that a kubeconfig exists, is readable and has a usable current context. | No | `./check-kubeconfig.sh ` |
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. | No | `./check-cluster-access.sh --namespace demo` |
| `check-required-permissions` | Check whether your account has the permissions the toolkit needs for a chosen level of work. | No | `./check-required-permissions.sh --namespace demo` |
| `check-internet-connectivity` | Check that this computer can reach the public registries and chart repositories the toolkit uses. | No | `./check-internet-connectivity.sh ` |
| `check-registry-access` | Check that a container registry answers on its /v2/ endpoint. | No | `./check-registry-access.sh ` |
| `check-available-memory` | Check that this computer has enough free memory for local clusters and Java builds. | No | `./check-available-memory.sh ` |
| `check-available-disk` | Check that the disk holding a folder has enough free space. | No | `./check-available-disk.sh ` |
| `check-version-compatibility` | Check that the installed tools and the cluster fit the pinned, tested versions. | No | `./check-version-compatibility.sh ` |
| `get-tool-versions` | List every tool the toolkit can use, with installed version, minimum version and status. | No | `./get-tool-versions.sh ` |
| `generate-prerequisite-report` | Write a full report of tools, versions, system resources and cluster access. | No | `./generate-prerequisite-report.sh ` |
| `install-local-tool` | Show the official installation commands for a tool, or run the package manager after you confirm. | No | `./install-local-tool.sh --tool kubectl` |
| `check-kubectl` | Check that kubectl is installed and new enough. | No | `./check-kubectl.sh ` |
| `check-helm` | Check that Helm is installed and new enough. | No | `./check-helm.sh ` |
| `check-docker` | Check that Docker is installed and new enough. | No | `./check-docker.sh ` |
| `check-kind` | Check that Kind is installed and new enough. | No | `./check-kind.sh ` |
| `check-azure-cli` | Check that Azure CLI is installed and new enough. | No | `./check-azure-cli.sh ` |
| `check-kubelogin` | Check that kubelogin is installed and new enough. | No | `./check-kubelogin.sh ` |
| `check-istioctl` | Check that istioctl is installed and new enough. | No | `./check-istioctl.sh ` |
| `check-java` | Check that Java is installed and new enough. | No | `./check-java.sh ` |
| `check-maven` | Check that Maven is installed and new enough. | No | `./check-maven.sh ` |
| `check-openssl` | Check that OpenSSL is installed and new enough. | No | `./check-openssl.sh ` |
| `check-jq` | Check that jq is installed and new enough. | No | `./check-jq.sh ` |
| `check-yq` | Check that yq is installed and new enough. | No | `./check-yq.sh ` |
| `check-curl` | Check that curl is installed and new enough. | No | `./check-curl.sh ` |
| `check-git` | Check that Git is installed and new enough. | No | `./check-git.sh ` |

More: [docs/03-Tool-Installation.md](../../docs/03-Tool-Installation.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
