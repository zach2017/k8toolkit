# Continuous integration

Three ready-made pipelines that run the same checks:

| File | For | How to use it |
|---|---|---|
| `github-actions/toolkit-ci.yml` | GitHub Actions | Copy to `.github/workflows/toolkit-ci.yml` |
| `azure-devops/azure-pipelines.yml` | Azure DevOps | New pipeline > Existing Azure Pipelines YAML file |
| `jenkins/Jenkinsfile` | Jenkins | Pipeline job > Pipeline script from SCM |

**Picture it:** before a grocery store opens each morning, the same checklist
is walked through - lights, tills, fridges. A pipeline is that checklist for
the toolkit, walked through at every change.

## The stages

| # | Stage | What runs |
|---|---|---|
| 1 | Validate repository structure | `tools/generate.py --check`, `tools/sync-applications.py --check`, `tools/build-examples.py --check`, `tools/build-docs.py --check`, `tools/build-images-doc.py --check` (the readable image list matches `config/images.yaml`), `tools/build-learn.py --check` (the tutorial and the quiz match `learn/content`, and their commands pass the content rules), `tools/check-links.py` (every relative link leads to a file) |
| 2 | Validate script metadata | `tools/check-references.py` (every script that is mentioned exists) |
| 3 | Validate shell scripts | `run-unit-tests`: Bash syntax, ShellCheck, Bats tests with stand-ins for kubectl, helm, docker and az |
| 4 | Validate Windows scripts | `run-unit-tests` on Windows: PowerShell syntax, PSScriptAnalyzer, PowerShell tests, `.bat` argument and exit-code tests - with PowerShell 7 and with Windows PowerShell 5.1 |
| 5 | Validate help output | `run-cross-platform-tests`: every script prints complete help without a cluster |
| 6 | Validate cross-platform parity | `run-cross-platform-tests`: Bash and PowerShell print the same help |
| 7 | Validate YAML | The generator and chart tests parse every registry, values and manifest file |
| 8 | Validate Helm charts | `run-helm-tests`: lint, render, unit tests, schema validation |
| 9 | Compile Java applications | `run-java-tests` (Maven Wrapper, JDK 25) |
| 10 | Run Java tests | `run-java-tests`: JUnit, Spring Security, mock JWT, role and certificate tests |
| 11 | Build container images | `build-java-docker-image` for the seven applications; nothing is pushed |
| 12 | Run security checks | Part of `run-unit-tests`: no private keys in the project, no `latest` image tags |
| 13 | Integration tests in an isolated cluster | Optional, started by hand: a Kind cluster inside the agent, `run-complete-demo`, `run-all-tests --with-cluster` |
| 14 | Generate test reports | `generate-test-report`, published with the logs in `output/test-results/` |
| 15 | Package the toolkit | `git archive` of the main branch |

## Rules the pipelines follow

- **No production access.** No pipeline needs a kubeconfig, a cloud login or a
  stored secret. The cluster-less stages use stand-ins for `kubectl`, `helm`,
  `docker` and `az` (`tests/mocks/`). The integration stage creates its own Kind
  cluster and throws it away.
- **Nothing that costs money or destroys something.** Tests that would need
  Azure credentials, destructive changes or paid cloud resources are not part
  of any pipeline.
- **NOT RUN is not PASS.** A suite ends with exit code 19 when a test could not
  run on the agent (for example ShellCheck is not installed). `ci/run-suite.sh`
  turns that into a visible warning instead of a silent success or a red build.
- **Pinned tools.** Install the versions listed in `config/versions.yaml` on
  your agents. For GitHub Actions, replace the action tags by commit SHAs of
  releases you have reviewed.

## What was checked before delivery

| File | Check | Result |
|---|---|---|
| `github-actions/toolkit-ci.yml` | `actionlint` (syntax and expression check) | no findings |
| `azure-devops/azure-pipelines.yml` | parsed as YAML | parses |
| `jenkins/Jenkinsfile` | none available here | not validated |
| all three | run on a real CI system | **not run** |

So treat the pipelines as a starting point: the first run on your CI system
will show what your agents still need (see `TEST-RESULTS.md`).
