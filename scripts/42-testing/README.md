# 42-testing - Testing and Script Catalog

Tests of the toolkit itself and of a platform installed with it, and the
tools around the script catalog.

Every test ends with one of four results:

  PASS      it ran and succeeded
  WARNING   it ran and succeeded with warnings
  FAIL      it ran and failed
  NOT RUN   it could not be carried out here - a tool is missing, the
            cluster does not answer, the part under test is not installed.
            NOT RUN is never counted as passed.
  N/A       it does not apply to this platform (a Windows-only test on
            Linux, a Bash-only check in PowerShell). The run on the other
            platform covers it; it does not change the result.

Suites that need no cluster: run-unit-tests, run-helm-tests,
run-cross-platform-tests, run-java-tests. Suites for an installed
demonstration (they only read, unless the help says otherwise):
run-integration-tests, run-security-tests, run-sso-tests, run-mtls-tests,
run-keda-tests. run-all-tests runs them in order; generate-test-report
prints what was recorded in output/test-results/.

One suite changes the cluster on purpose and is never part of
run-all-tests: run-image-upgrade-tests upgrades a service to another image
version with two lanes and brings it back (a drill for upgrade and
rollback).

Never point the cluster suites at a production cluster: use Kind, Docker
Desktop or a dedicated test cluster.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `run-unit-tests` | Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster. | No | `./run-unit-tests.sh ` |
| `run-helm-tests` | Check every Helm chart of the toolkit - lint, rendering with default and example values, unit tests, schema validation - without a cluster. | No | `./run-helm-tests.sh ` |
| `run-java-tests` | Run the tests of the Java applications - JUnit, Spring Security, mock JWT, role and certificate tests - with the Maven Wrapper. | No | `./run-java-tests.sh ` |
| `run-cross-platform-tests` | Check that every script prints complete help without a cluster and that the Bash and PowerShell versions agree. | No | `./run-cross-platform-tests.sh --category 07-pods` |
| `run-integration-tests` | Test an installed demonstration from the outside in - cluster, DNS, workloads, routing configuration, the applications - reading only. | No | `./run-integration-tests.sh --namespace demo` |
| `run-security-tests` | Test the security of an installed demonstration - namespace hardening, policies, token checks at the mesh and at the API. | No | `./run-security-tests.sh --namespace demo` |
| `run-sso-tests` | Test sign-in from end to end - discovery, issuer, keys, public page, protected page, login, single sign-on, logout, session end, API tokens, service accounts. | No | `./run-sso-tests.sh --namespace demo` |
| `run-mtls-tests` | Test mutual TLS - in the mesh (sidecars) and in the Java applications (their own certificates). | No | `./run-mtls-tests.sh --namespace demo` |
| `run-keda-tests` | Test event-driven autoscaling - KEDA is installed, its metrics API answers, the scaler of a Deployment is ready and nothing competes with it. | No | `./run-keda-tests.sh --namespace demo` |
| `run-image-upgrade-tests` | Test the image upgrade from end to end on a TEST cluster - upgrade a service with two lanes, go back in the middle, upgrade completely and return to the first version. | Yes | `./run-image-upgrade-tests.sh --namespace demo --tag 1.0.1 --dry-run` |
| `run-all-tests` | Run the test suites in order - always the ones without a cluster, and with --with-cluster also the ones for an installed demonstration. | No | `./run-all-tests.sh --category 07-pods` |
| `generate-test-report` | Print the recorded test results - one line per suite, or with --details one line per test. | No | `./generate-test-report.sh ` |
| `list-scripts` | List the scripts of the toolkit with their purpose - all of them or one category. | No | `./list-scripts.sh --category pods` |
| `search-scripts` | Find scripts by words in their name or purpose. | No | `./search-scripts.sh --text certificate` |
| `get-script-help` | Show the help of any script without knowing its folder. | No | `./get-script-help.sh --name get-pods` |
| `generate-script-index` | Regenerate the scripts and the catalog (SCRIPT-INDEX.md, .html, .json, .csv) from the registry. | No | `./generate-script-index.sh --dry-run` |
| `validate-script-index` | Check the catalog - every script exists as .sh, .ps1 and .bat, nothing is missing from the catalog, and the files match the registry. | No | `./validate-script-index.sh ` |
| `validate-script-help` | Check that every script prints complete help - all sections present - without a cluster, credentials or other tools. | No | `./validate-script-help.sh --category 07-pods` |
| `validate-script-parity` | Check that the Bash and the PowerShell version of every script print exactly the same help. | No | `./validate-script-parity.sh --category 07-pods` |

More: [docs/37-Testing-Guide.md](../../docs/37-Testing-Guide.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>
- <https://helm.sh/docs/helm/helm_lint/>
- <https://playwright.dev/docs/intro>
