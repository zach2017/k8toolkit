# tests

Tests of the toolkit itself. Start them through the suites in
`scripts/42-testing` - they record every result in `output/test-results/`.

| Folder | What | Needs | Start |
|---|---|---|---|
| `bats/` | Behaviour of the Bash scripts: help, arguments, exit codes, dry run, confirmations, paths with spaces | bats | `run-unit-tests` or `bats tests/bats` |
| `pester/` | The same cases for the PowerShell scripts, and the `.bat` entry points on Windows | PowerShell; Pester 5 is used when installed, a small built-in runner otherwise | `run-unit-tests` or `pwsh tests/pester/run.ps1 pester` |
| `mocks/bin/`, `mocks/win/` | Stand-ins for `kubectl`, `helm`, `docker` and `az` that record what a script asked for | nothing | used by the two folders above |
| `mocks/*.py`, `mocks/*.sh` | Stand-ins for a pod, Keycloak's sign-in pages, Keycloak's admin tool, PostgreSQL and Prometheus | python3 | used by the developers of the toolkit, see below |
| `parity/` | Bash and PowerShell must print the same help (`help-parity.sh`) and the same results (`smoke.sh`, `compare.sh`) | bash and pwsh | `run-cross-platform-tests`, `validate-script-parity` |
| `integration/` | A Kubernetes control plane without nodes for quick tests against a real API server | kube-apiserver, etcd | see the comments in `control-plane.sh` |
| `e2e/` | Browser tests of the complete demonstration | Node.js, Playwright, a running demonstration | see `e2e/README.md` |
| `learn/` | Browser tests of the tutorial and the quiz in `learn/`: no network request, the score after a reload, the 75% line for the certificate, print and download, hints, links | Node.js, Playwright with Chromium; python3 with PyYAML for the build check | `node tests/learn/browser-test.js` (add `--record` to write `results/suites/learn.tsv`) |
| `results/` | Results recorded before delivery | - | read `TEST-RESULTS.md` in the project root |

## The stand-in tools

Put `tests/mocks/bin` (Windows: `tests\mocks\win`) first in `PATH` and the
scripts talk to the stand-ins instead of a real cluster, registry or cloud:

```bash
export TK_MOCK_LOG=/tmp/calls.log
PATH="$PWD/tests/mocks/bin:$PATH" ./scripts/04-namespaces/delete-namespace.sh --namespace demo
cat /tmp/calls.log      # what the script would have run - here: no delete, because --yes was missing
```

`TK_MOCK_MODE` makes the stand-ins answer like a broken world: `refused`,
`forbidden`, `notfound`, `timeout`, `unauthorized`. That is how the tests prove
that an unreachable cluster gives exit code 4 and a missing permission exit
code 5 - without a cluster.

`TK_MOCK_STDOUT` is the text that every successful call prints. When two
calls of one script must get different answers, write the answers into a
file and name it in `TK_MOCK_RULES`: one rule per line - a piece of the
call, a tab, the answer (`\t` and `\n` stand for a tab and a new line). The
first rule whose piece is found in the call answers it. The image tests use
this to give the main lane and the new lane different numbers of Ready pods.

## Comparing the two shells against a test cluster

`parity/smoke.sh CATEGORY` runs the first example of every script of a category
in Bash and in PowerShell and compares exit codes and output. Scripts that
change something are only run when their example has `--dry-run`. It needs a
**test** cluster in `KUBECONFIG`:

```bash
tests/parity/smoke.sh 07-pods
tests/parity/compare.sh get-pods --namespace demo --output json
```

What `smoke.sh` does to keep the result honest:

- It closes the door to outside hosts: every proxy variable points to a local
  port where nobody listens, so a script that tries to reach the internet fails
  at once. Scripts that need a chart repository or Maven Central are not started.
- "Both shells agree" is not "correct". The output of every run is searched for
  messages that show a mistake in the script itself, such as `unknown flag` or
  a template error. Such a run is recorded as `TOOLERR` or `TPLERR`.
- A run that stops at its first check (exit code 2: the example's file is not
  there; exit code 3: a tool is not installed) is not counted as tested.

After a run:

```bash
python3 tools/build-script-status.py     # one status per script -> tests/results/script-status.tsv
python3 tools/generate.py                # copies the status into the script catalog
python3 tools/build-test-results.py      # writes TEST-RESULTS.md from tests/results/
```

To start the simulated cluster that these tools expect:

```bash
tests/integration/control-plane.sh start --dir /tmp/cp      # API server, etcd, controller manager, scheduler
export KUBECONFIG=/tmp/cp/admin.kubeconfig TK_CP_DIR=/tmp/cp
tests/integration/fake-kubelet.sh --nodes 2 &               # marks pods as running; no container ever runs
tests/integration/fixtures.sh apply                         # sample workloads, healthy and broken
export TK_TEST_PEXEC="$PWD/tests/mocks/pexec.sh"            # answers commands that scripts send into pods
```

## The image list and the image upgrade

| What | Where | Needs |
|---|---|---|
| The image list is read and written correctly, bad entries are refused, wrong shares and steps are refused, a route change is a server-side dry run with `--dry-run`, missing rights give exit code 5, requests are not sent back to a main lane without a Ready pod (exit code 15, `--force` goes on), an autoscaler of the main lane is named | `bats/images.bats`, `pester/Images.Tests.ps1` (the same 23 cases) | the stand-in tools |
| The second lane of the chart: own Deployment, Service and budget, same application name, same service account, never selected by the main Service | `helm/java-application/tests/lanes_test.yaml` | helm-unittest |
| A complete upgrade and rollback: hold and go back, upgrade completely, return to the first version, nothing left behind | `scripts/42-testing/run-image-upgrade-tests` | a **test** cluster with Istio and the demonstration |

The suite can also run on the simulated cluster. Then the routes really
change in the API server, but nothing carries a request:

```bash
# once: the resource definitions of Istio (the chart "base" of the pinned Istio release holds them)
kubectl apply -f crd-all.gen.yaml
./scripts/21-istio-routing/install-istio-routing.sh --namespace demo
./scripts/11-networking/deploy-curl-test-pod.sh --namespace demo
./scripts/42-testing/run-image-upgrade-tests.sh --namespace demo --tag 1.0.1 --pause 1 --yes
```

On the simulated cluster no image is pulled, so any tag "exists". To see a
new version turn unhealthy there, set the status of its pods by hand
(`kubectl patch pod ... --subresource=status`); `shift-image-traffic` must
then send every request back and end with exit code 15.

A test must never change `config/images.yaml`. Pass `--image-list` with a
copy, as the suite and the unit tests do.

## The tutorial and the quiz

`tests/learn/browser-test.js` opens `learn/quiz.html` and `learn/tutorial.html`
as files in a headless Chromium. It needs no cluster and no web server.

```bash
python3 tools/build-learn.py --check --verify-tools   # content rules; kubectl, helm and docker lines against the help of the installed tools
node tests/learn/browser-test.js                      # 29 checks
node tests/learn/browser-test.js --screenshots /tmp/learn-pictures
```

The test installs nothing. Without the Node.js package `playwright` (or its
Chromium) the browser checks are reported as NOT RUN and the exit code stays 0;
`--verify-tools` reports NOT CHECKED for a tool that is not installed.

To decide what a round should score, the test clicks the option with
`data-index="0"`: in the content files the first option is the right one, and
the page keeps that number when it shuffles the options.

## Rules for new tests

- A test never needs a production cluster, cloud credentials or paid resources.
- A test that cannot run reports NOT RUN, never PASS.
- Test both sides: what must work, and what must be refused.
- Never write a real password, token or private key into a test.
