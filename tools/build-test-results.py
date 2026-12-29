#!/usr/bin/env python3
"""build-test-results.py - write TEST-RESULTS.md from the recorded test results.

Numbers in a test report must not be typed by hand. This tool reads

  tests/results/parity-*.tsv       two-shell regression pass (tests/parity/smoke.sh)
  tests/results/suites/*.status    result line of each test suite
  tests/results/suites/*.tsv       one row per test of each suite
  tests/results/environment.tsv    tool <tab> version of the test environment

and writes TEST-RESULTS.md in the project root. The explanations around the
numbers are part of this file, so they are reviewed together with the code.

Usage: python3 tools/build-test-results.py
"""
import collections
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from tkgen import teststatus as ts  # noqa: E402

SUITE_TITLES = [
    ('unit', 'Unit tests', 'run-unit-tests', 'Bash'),
    ('unit-powershell', 'Unit tests', 'run-unit-tests', 'PowerShell'),
    ('helm', 'Helm chart tests', 'run-helm-tests', 'Bash'),
    ('helm-powershell', 'Helm chart tests', 'run-helm-tests', 'PowerShell'),
    ('script-help', 'Complete help in every script', 'validate-script-help', 'Bash'),
    ('script-index', 'Script catalog', 'validate-script-index', 'Bash'),
    ('cross-platform', 'Cross-platform tests', 'run-cross-platform-tests', 'Bash'),
    ('integration', 'Integration tests', 'run-integration-tests', 'Bash'),
    ('security', 'Security tests', 'run-security-tests', 'Bash'),
    ('sso', 'Single sign-on tests', 'run-sso-tests', 'Bash'),
    ('mtls', 'Mutual TLS tests', 'run-mtls-tests', 'Bash'),
    ('keda', 'KEDA tests', 'run-keda-tests', 'Bash'),
    ('java', 'Java tests', 'run-java-tests', 'Bash'),
    ('all', 'All suites together', 'run-all-tests', 'Bash'),
]
CLUSTER_SUITES = ('integration', 'security', 'sso', 'mtls', 'keda')


def read_tsv(path):
    if not os.path.isfile(path):
        return []
    with open(path, encoding='utf-8') as fh:
        return [l.rstrip('\n').split('\t') for l in fh if l.strip() and not l.startswith('#')]


def cell(text):
    return str(text).replace('|', '\\|').replace('\n', ' ')


def table(head, rows):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '|'.join(['---'] * len(head)) + '|']
    for r in rows:
        out.append('| ' + ' | '.join(cell(c) for c in r) + ' |')
    return out


def main():
    rows = ts.load_rows(ROOT)
    names = ts.script_names(ROOT)
    total = len(names)
    buckets = collections.Counter()
    by_cat = collections.OrderedDict()
    codes = collections.Counter()
    problems, known = [], []
    for parts in names:
        name, folder = parts[0], parts[1]
        cat = folder.split('/', 1)[1]
        row = rows.get(name)
        b = ts.bucket(name, row)
        buckets[b] += 1
        by_cat.setdefault(cat, collections.Counter())[b] += 1
        if b in (ts.RAN, ts.RAN_DIFF):
            codes[row[3]] += 1
        if b == ts.RAN_DIFF:
            known.append((name, cat, ts.EXPECTED_DIFFERENCES[name]))
        if b in (ts.PROBLEM, ts.MISSING):
            problems.append((name, cat, 'no result' if not row else '%s (exit codes %s / %s, help %s)' % (row[5], row[3], row[4], row[6])))
    statuses = collections.Counter(ts.status(p[0], rows.get(p[0])) for p in names)
    helps_ok = sum(1 for p in names if rows.get(p[0]) and rows[p[0]][6] == 'ok')
    ran = buckets[ts.RAN] + buckets[ts.RAN_DIFF]
    env = read_tsv(os.path.join(ROOT, 'tests', 'results', 'environment.tsv'))
    suites = {}
    sdir = os.path.join(ROOT, 'tests', 'results', 'suites')
    for key, _title, _script, _shell in SUITE_TITLES:
        st = read_tsv(os.path.join(sdir, key + '.status'))
        if st:
            suites[key] = (st[0], read_tsv(os.path.join(sdir, key + '.tsv')))

    L = []
    A = L.append
    A('# Test Results')
    A('')
    A('This file is written by `tools/build-test-results.py` from the recorded results in `tests/results/`.')
    A('It says what was tested before delivery, how, and with which result - and, just as clearly, what was **not** tested.')
    A('')
    A('## 1. The short version')
    A('')
    A('- All **%d scripts** exist as `.sh`, `.ps1` and `.bat`. Every `.sh` and `.ps1` file parses, and for **%d of %d** scripts the help text is identical in Bash and PowerShell.' % (total, helps_ok, total))
    A('- **%d scripts** ran their example in both shells with the same exit code and output (status UNIT TESTED). **%d scripts** were only checked statically (status STATICALLY VALIDATED). **%d** are NOT TESTED.' % (
        statuses['UNIT TESTED'], statuses['STATICALLY VALIDATED'], statuses['NOT TESTED']))
    A('- The test cluster was **simulated**: a real Kubernetes API server with made-up nodes. Pods never really ran. Keycloak, Prometheus and commands inside pods were stand-ins.')
    A('- **Nothing was tested on a live cluster.** No Kind cluster, no AKS cluster, no Windows computer, no macOS computer and no real Istio, KEDA, Keycloak, PostgreSQL, Prometheus or Grafana was available. No script has the status INTEGRATION TESTED or LIVE CLUSTER VERIFIED.')
    A('- The seven **Java applications were not compiled** and their tests were not run: the test environment has no JDK 25 and cannot reach Maven Central.')
    A('- Charts of other projects (Istio, KEDA, cert-manager, Prometheus and so on) were **never downloaded**, so installing them is untested.')
    A('')
    A('Please read section 7 before you rely on a part of the toolkit, and run the suites in section 9 on your own system.')
    A('')
    A('## 2. Status words')
    A('')
    L.extend(table(['Status', 'Meaning in this report'], [
        ['IMPLEMENTED', 'The code or document exists and is complete. Nothing more is claimed.'],
        ['STATICALLY VALIDATED', 'Checked without doing the real work: it parses, a linter accepts it, its help is the same in both shells, or a chart renders.'],
        ['UNIT TESTED', 'It ran and gave the expected result in the test environment of section 3 - with a simulated cluster and stand-ins.'],
        ['INTEGRATION TESTED', 'It ran against the real component it is made for (a real Keycloak, a real mesh). **Not reached by anything in this delivery.**'],
        ['LIVE CLUSTER VERIFIED', 'It ran on a real cluster with real workloads. **Not reached by anything in this delivery.**'],
        ['NOT TESTED', 'It was not run. The reason is given.'],
        ['BLOCKED', 'It could not be run here because something it needs is missing in the test environment.'],
    ]))
    A('')
    A('## 3. The test environment')
    A('')
    if env:
        L.extend(table(['Tool', 'Version or state'], env))
        A('')
    A('What stood in for a cluster:')
    A('')
    A('- A real `kube-apiserver`, `kube-controller-manager` and `kube-scheduler` (with `etcd`) on `127.0.0.1`, started by `tests/integration/control-plane.sh`. Requests are checked by a real API server, so wrong fields and wrong options are found.')
    A('- **No kubelet and no containers.** A small script (`tests/integration/fake-kubelet.sh`) registers two nodes and marks scheduled pods as running. No image is pulled and no program runs inside a pod.')
    A('- `tests/mocks/pexec.sh` answers commands that scripts send into pods (`psql`, `kcadm.sh`, `curl`, `nslookup` and so on) with fixed, realistic replies.')
    A('- `tests/mocks/keycloak-login.py` plays the sign-in pages and token addresses of Keycloak. `tests/mocks/prometheus.py` plays the Prometheus query API.')
    A('- `tests/mocks/bin/` holds stand-ins for `kubectl`, `helm`, `docker` and `az` for tests of error handling (refused connection, forbidden, not found, timeout, sign-in needed).')
    A('- Outside hosts were closed on purpose during the regression pass: a script that tried to reach one failed at once.')
    A('')
    A('So a green result here means: the script builds valid requests, handles answers and errors the same way in both shells, and prints what it should. It does **not** mean that the component works on your cluster.')
    A('')
    A('## 4. Verification matrix')
    A('')
    matrix = [
        ['Script generator and registry', 'UNIT TESTED', 'The generator refuses unknown verbs, options, script names and example options. All %d scripts are generated from `registry/`. `tools/check-references.py --strict` finds no script name or script path that leads nowhere.' % total],
        ['Bash scripts (%d `.sh`)' % total, 'STATICALLY VALIDATED (all), UNIT TESTED (%d)' % statuses['UNIT TESTED'], '`bash -n` and ShellCheck on every file (section 5.2). Example runs: section 5.1. Bash 3.2 (macOS) was not available: NOT TESTED there.'],
        ['PowerShell scripts (%d `.ps1`)' % total, 'STATICALLY VALIDATED (all), UNIT TESTED (%d)' % statuses['UNIT TESTED'], 'Parsed and run with PowerShell 7 on Linux. Windows PowerShell 5.1 and PowerShell on Windows: NOT TESTED. PSScriptAnalyzer: NOT RUN (module not installed).'],
        ['Windows batch files (%d `.bat`)' % total, 'IMPLEMENTED, NOT TESTED', 'Each is a small wrapper that starts the `.ps1` file and passes the exit code on. No Windows computer was available. Only their presence was checked.'],
        ['Help system', 'UNIT TESTED', '`--help` is byte-identical in Bash and PowerShell for %d of %d scripts. Help works without a cluster, credentials or tools (Bats and PowerShell tests).' % (helps_ok, total)],
        ['Configuration, profiles and precedence', 'UNIT TESTED', 'Command line over environment over profile over defaults; masking of sensitive values (Bats and PowerShell tests).'],
        ['Exit codes 0 to 20', 'UNIT TESTED', 'Mapping of refused, forbidden, not found, timeout and sign-in errors, checked with the stand-in tools in both shells.'],
        ['Script catalog (`SCRIPT-INDEX.*`)', 'UNIT TESTED', '`validate-script-index` passes in both shells; every catalog entry has its three files.'],
        ['Kubernetes scripts (categories 02 to 16)', 'UNIT TESTED', 'Against the simulated cluster. On a live cluster: NOT TESTED.'],
        ['Docker scripts (17)', 'STATICALLY VALIDATED', 'A Docker client is installed but no Docker engine runs here, so the scripts stop at "engine not reachable". BLOCKED.'],
        ['Kind scripts (18)', 'STATICALLY VALIDATED', '`kind` is not installed here. BLOCKED.'],
        ['Azure AKS scripts (19)', 'STATICALLY VALIDATED', 'No Azure CLI and no Azure account here. Only argument handling and a few error paths (stand-in `az`) ran. BLOCKED.'],
        ['Helm charts of the toolkit (9 charts in `helm/`)', 'UNIT TESTED', '`helm lint`, rendering with default and example values, chart unit tests (section 5.2). The charts for PostgreSQL, Keycloak, the realm and the Java applications were also installed on the simulated cluster with Helm (section 5.3): the API server accepted every object. No pod really ran.'],
        ['Charts of other projects (Istio, KEDA, cert-manager, Prometheus, Grafana, Kiali, Jaeger, OpenTelemetry, OAuth2 Proxy, Metrics Server and the optional components)', 'NOT TESTED', 'Their repositories cannot be reached from the test environment. Versions were looked up in official sources (see `VERSION-MATRIX.md`); the value files in `config/values/` were never rendered against the real charts. BLOCKED.'],
        ['Istio scripts (20 to 22)', 'UNIT TESTED without Istio', 'Read and check scripts ran against a cluster that has no Istio and reported that correctly. Installing, routing and policies with a real mesh: NOT TESTED.'],
        ['Certificates and Java key stores (23, 38)', 'UNIT TESTED', 'Certificate authority, server and client certificates, key stores and trust stores were created with OpenSSL and keytool and stored as Secrets (section 5.3). Mesh mutual TLS and cert-manager: NOT TESTED.'],
        ['Keycloak scripts (24 to 27)', 'UNIT TESTED with stand-ins', 'Administration commands were answered by a stand-in. The Keycloak chart was installed on the simulated cluster. A real Keycloak never ran: NOT TESTED.'],
        ['PostgreSQL scripts (28)', 'UNIT TESTED with stand-ins', 'Database commands were answered by a stand-in. The chart was installed on the simulated cluster. A real database never ran: NOT TESTED.'],
        ['Java applications (7 projects in `applications/`)', 'IMPLEMENTED, NOT TESTED', 'Not compiled, unit tests not run, no image built: no JDK 25 here and Maven Central is not reachable. BLOCKED. Only the syntax was checked (section 5.4). Run `run-java-tests` first on your computer.'],
        ['Java build and deploy scripts (29, 30)', 'STATICALLY VALIDATED (build), UNIT TESTED (deploy)', 'Build scripts stop at the JDK check. The seven deploy scripts installed their releases on the simulated cluster.'],
        ['Single sign-on (31)', 'UNIT TESTED with stand-ins', 'Sign-in flow, tokens, roles and logout against the sign-in stand-in. The browser tests in `tests/e2e` (Playwright) were listed but NOT RUN. Real single sign-on through a gateway: NOT TESTED.'],
        ['KEDA and autoscaling (32, 33)', 'UNIT TESTED without KEDA', 'Read scripts and safety checks (for example: two autoscalers on one workload). The queue demonstration was set up on the simulated cluster with a helper in the role of the KEDA operator (section 5.3). Real scaling: NOT TESTED.'],
        ['Monitoring and tracing (34 to 37)', 'UNIT TESTED with stand-ins', 'Query scripts ran against the Prometheus stand-in. The queries in the Prometheus guide were checked for correct syntax only. Real Prometheus, Grafana, Kiali, Jaeger, OpenTelemetry: NOT TESTED.'],
        ['Backup and restore (39, 40)', 'UNIT TESTED', 'Namespace backup, restore as a dry run and backup validation on the simulated cluster.'],
        ['Security checks (41)', 'UNIT TESTED', 'Section 5.2, security suite.'],
        ['Troubleshooting, reports, cleanup (43 to 45)', 'UNIT TESTED', 'Read paths on the simulated cluster; cleanup scripts as dry runs.'],
        ['Demonstrations (46)', 'UNIT TESTED in part', 'The basic and the Keycloak demonstration ran from start to end on the simulated cluster in both shells (section 5.3). The complete, Istio, single sign-on, mesh mutual TLS, KEDA and monitoring demonstrations stop where they need a component that could not be installed here: NOT TESTED.'],
        ['Air-gapped installation (47)', 'UNIT TESTED in part', 'Lists, bundle creation, checksum validation and detection of changed or missing files ran locally. Downloading and mirroring images and charts ran as previews only: NOT TESTED.'],
        ['Optional components (48)', 'STATICALLY VALIDATED', 'Previews and "not installed" reports only. NOT TESTED with the real charts.'],
        ['Examples (22 folders)', 'UNIT TESTED in part', 'Both example runners agree on help, listing and error cases. Two examples ran on the simulated cluster; all 110 step files list valid steps.'],
        ['Documentation (45 guides, Prometheus guide)', 'STATICALLY VALIDATED', 'Built from the registry, so every command, option and configuration key named in a guide exists. Relative links are checked by `tools/check-links.py`. All Mermaid diagrams parse and render.'],
        ['Word and PDF guides', 'STATICALLY VALIDATED', 'The `.docx` files pass an Office schema check and were rendered to PDF; the page numbers in the table of contents were compared with the real pages.'],
        ['CI pipelines (`ci/`)', 'STATICALLY VALIDATED, NOT TESTED', 'The GitHub Actions workflow passes `actionlint`; the Azure Pipelines file is valid YAML; the Jenkinsfile was not checked by a tool. None of them ran on its CI system.'],
        ['Windows and macOS', 'NOT TESTED', 'No such computer was available. Everything in this report ran on Linux.'],
    ]
    L.extend(table(['Area', 'Status', 'What stands behind it'], matrix))
    A('')
    A('The status of every single script is in `SCRIPT-INDEX.md`, `.html`, `.json` and `.csv` (column "Test status").')
    A('')
    A('## 5. What was run')
    A('')
    A('### 5.1 Two-shell regression pass')
    A('')
    A('`tests/parity/smoke.sh` takes every script, asks both versions for `--help`, and runs an example from the help in Bash and in PowerShell. Scripts that change something run with `--dry-run`. Exit code and output must be the same.')
    A('')
    A('The simulated cluster held sample workloads (healthy ones and deliberately broken ones) and the releases that the flows of section 5.3 installed: PostgreSQL, Keycloak, the realm and the Java applications. It had no Istio, no KEDA operator, no Prometheus and no Grafana.')
    A('')
    L.extend(table(['Result', 'Scripts', 'Status given'], [
        [ts.BUCKET_TEXT[b], buckets[b], ts.STATUS_OF[b]] for b in (ts.RAN, ts.RAN_DIFF, ts.STOPPED_TOOL, ts.STOPPED_FILE, ts.NOT_STARTED, ts.PROBLEM, ts.MISSING) if buckets[b] or b in (ts.RAN, ts.PROBLEM)
    ] + [['**Total**', total, '']]))
    A('')
    A('An example that "ran" did not always end with success. The simulated cluster has no Istio, no KEDA and no monitoring, so many scripts correctly report "not found" or "not healthy". Exit codes of the %d examples that ran:' % ran)
    A('')
    L.extend(table(['Exit code', 'Scripts', 'Meaning here'], [
        [c, codes[c], ts.EXIT_CODE_TEXT.get(c, '')] for c in sorted(codes, key=lambda x: int(x) if x.isdigit() else 99)
    ]))
    A('')
    A('Per category:')
    A('')
    L.extend(table(['Category', 'Scripts', 'Ran', 'Stopped at first check', 'Not started', 'Problems'], [
        [cat, sum(c.values()), c[ts.RAN] + c[ts.RAN_DIFF], c[ts.STOPPED_TOOL] + c[ts.STOPPED_FILE], c[ts.NOT_STARTED], c[ts.PROBLEM] + c[ts.MISSING]]
        for cat, c in sorted(by_cat.items())
    ]))
    A('')
    if known:
        A('Known differences between the two shells (reviewed one by one, counted as passed):')
        A('')
        L.extend(table(['Script', 'Category', 'Why the output differs'], known))
        A('')
    if problems:
        A('Scripts with an unexplained result (status NOT TESTED):')
        A('')
        L.extend(table(['Script', 'Category', 'Result'], problems))
        A('')
    else:
        A('No script ended with different exit codes, with a template error, or with a message that shows a tool was called the wrong way.')
        A('')
    A('Limits of this pass: it proves that both versions of a script behave the same and that the requests they send are accepted. It cannot prove that the result is right on a real system. Two scripts that share a mistake still agree - several such mistakes were found by reading the non-zero results and are listed in section 6.')
    A('')
    A('### 5.2 Test suites')
    A('')
    A('The suites are scripts of the toolkit (`scripts/42-testing`). Results: PASS, WARNING, FAIL, NOT RUN (a tool or component is missing), N/A (does not apply in this shell or on this system), INCOMPLETE (nothing failed, but something was NOT RUN).')
    A('')
    if suites:
        L.extend(table(['Suite', 'Script', 'Shell', 'Result', 'Tests', 'Pass', 'Warning', 'Fail', 'Not run', 'N/A'], [
            [title, '`%s`' % script, shell] + [suites[key][0][i] for i in (0, 1, 2, 3, 4, 5, 6)]
            for key, title, script, shell in SUITE_TITLES if key in suites
        ]))
        A('')
        for key, title, script, shell in SUITE_TITLES:
            if key not in suites or key == 'all':
                continue
            A('**%s (`%s`, %s)**' % (title, script, shell))
            A('')
            if key in CLUSTER_SUITES:
                A('Ran against the simulated cluster and the stand-ins. A FAIL or NOT RUN below is the honest answer of a cluster that does not have that component; it is not a defect of the suite. Where a test talks to an application, to Keycloak or to a database, the answer came from a stand-in that replies the way a correct component would. Such a PASS shows that the test handles the answers correctly. It does **not** show that the real component gives them.')
                A('')
            L.extend(table(['Test', 'Result', 'Detail'], [[r[1], r[2], r[3] if len(r) > 3 else ''] for r in suites[key][1]]))
            A('')
    else:
        A('No suite results are recorded in `tests/results/suites/`.')
        A('')
    if 'java' not in suites:
        A('`run-java-tests` was **not run**: it needs a JDK 25 and Maven Central. BLOCKED in the test environment.')
        A('')
    if 'cross-platform' not in suites:
        A('`run-cross-platform-tests` was not run as one suite over all categories. Its four checks are covered by other runs: the three files per script and the catalog by `run-unit-tests` and `validate-script-index`, complete help by `validate-script-help`, and identical help in both shells by the regression pass of section 5.1. For one category (`--category 07-pods`) the suite itself ran and passed.')
        A('')
    A('### 5.3 Flows on the simulated cluster')
    A('')
    A('These ran for real against the API server, with real Helm - not as dry runs. Remember that pods are only marked as running.')
    A('')
    L.extend(table(['Flow', 'Shells', 'Result'], [
        ['`run-keycloak-demo`: namespaces, database passwords, `install-postgresql`, administrator password, `install-keycloak`, client secrets, user passwords, `install-keycloak-realm`, discovery check, `validate-keycloak-realm`', 'Bash (first run, 9 steps), PowerShell (repeat run, 8 steps)', 'Exit code 0 in both. Helm installed the three releases; the API server accepted every object. The realm check (22 checks) was answered by the stand-in.'],
        ['`run-basic-demo --skip-build`: tool check, cluster check, namespace, `deploy-java-home`, status', 'Bash, PowerShell', 'Exit code 0 in both, 6 steps.'],
        ['`deploy-java-home`, `deploy-java-api-server`, `deploy-java-web-client`, `deploy-java-admin`, `deploy-java-service-client`, `deploy-java-mtls-server`, `deploy-java-mtls-client`', 'Bash', 'All seven releases installed. The scripts that need a Secret stopped with a clear message until the Secret existed.'],
        ['Java mutual TLS chain: `create-demo-ca`, `create-server-certificate`, `create-client-certificate`, `configure-java-mtls`, then the two deploy scripts', 'Bash', 'Certificates created with OpenSSL, stored as two Secrets, both releases installed. No TLS connection was made (no running pods).'],
        ['`install-postgresql` on a cluster without storage, then `uninstall-postgresql`', 'Bash', 'Helm waited, the script ended with the timeout code and a hint; the status script reported the pending volume claim. Uninstall kept the volume claim, as designed.'],
        ['Namespace labels: `create-namespace --istio-injection --pod-security baseline`, then an installer that "ensures" the namespace', 'Bash, PowerShell', 'Labels stay in place (this was a defect, see section 6).'],
        ['`run-keda-demo` (queue demonstration): namespace, `install-rabbitmq`, `deploy-queue-worker`, `create-trigger-authentication`, `create-scaled-object` with 0 to 5 pods, wait, `check-keda-scaler`', 'Bash, PowerShell', 'Exit code 0 in both, with the same output. The cluster has only the resource types of KEDA, not its operator: a helper set the "Ready" state that the operator would set. Without the helper the script waits and ends with the timeout code. **No scaling was observed.**'],
        ['`run-keda-demo --dry-run` on a namespace that does not exist yet', 'Bash', 'Exit code 0; steps that cannot be checked yet are shown as "PREVIEW ONLY".'],
        ['`uninstall-kafka` with stand-in resource types for Kafka', 'Bash, PowerShell', 'Dry run changes nothing; without `--yes` the script refuses; with `--yes` both objects are deleted.'],
        ['`cleanup-complete-demo --dry-run`', 'Bash', 'Lists only objects that carry the toolkit label or are in the toolkit inventory; nothing is deleted.'],
    ]))
    A('')
    A('### 5.4 Other checks')
    A('')
    L.extend(table(['Check', 'Result'], [
        ['Script references (`tools/check-references.py --strict`)', 'Every script name in "related scripts", hints, chart notes and documents exists; every `scripts/CATEGORY/NAME` path points to a real script.'],
        ['Options in help examples', 'The generator refuses an example that uses an option the script does not accept. All examples pass.'],
        ['Options that one script passes to another (demonstration steps, suites, helper calls)', 'The generator refuses an option the called script does not accept. All calls pass.'],
        ['Options written after a script path in READMEs, chart notes, alert rules, CI files and examples', 'Checked by `tools/check-references.py`; every option exists.'],
        ['Relative links in Markdown files (`tools/check-links.py`)', 'No broken link.'],
        ['Mermaid diagrams (`docs/diagrams/*.mmd`)', 'All parse with the Mermaid parser and render to images.'],
        ['PromQL in the Prometheus guide', 'All queries parse (syntax only - they were not run against a real Prometheus).'],
        ['Application sources shared between the seven projects (`tools/sync-applications.py --check`)', 'In sync.'],
        ['Syntax of the Java sources', 'All 62 `.java` files were read by the Java 21 compiler without one syntax error. The compiler could not go further: without the Spring libraries every other message (1441) is about a library class it cannot find. **This is not a compile**: wrong method names or types would only show with the libraries and a JDK 25.'],
        ['Secrets in the project (suite check "no private keys")', 'No private key and no real credential is part of the delivery.'],
        ['Image tags (suite check "no latest tags")', 'No chart or manifest uses the tag `latest`.'],
        ['GitHub Actions workflow (`actionlint`)', 'No finding.'],
    ]))
    A('')
    A('## 6. Defects found by these tests and fixed')
    A('')
    A('Listed so that you can see what kind of mistake the tests catch - and what kind slipped through until someone read the results. These are the finds of the last test round only.')
    A('')
    L.extend(table(['Defect', 'How it was found', 'Fix'], [
        ['`install-postgresql` and `install-keycloak` asked for a chart repository although their charts are folders of the toolkit, and stopped with a configuration error.', 'Both shells agreed on the wrong exit code, so the regression pass was green. Found by reading every non-zero result.', 'The chart source function now uses `helm/<chart>` for the toolkit\'s own charts, also in air-gapped mode. Both installs were then run on the simulated cluster.'],
        ['Installers that "ensure" a namespace applied a bare namespace over an existing one. That removed labels set by `create-namespace`, for example the sidecar-injection and Pod Security labels.', 'Output of two demonstration runs differed in one word ("configured" instead of "unchanged").', 'An existing namespace is now left exactly as it is.'],
        ['`check-api-server` used `kubectl get --limit`, an option kubectl does not have.', 'Reading a FAIL on a healthy API server.', 'Uses a raw API request with `limit=1`.'],
        ['`uninstall-kafka` mixed two forms of naming objects in one kubectl call, which kubectl refuses.', 'Reading a "general error" result.', 'Two separate deletions after one confirmation; a clear message when Kafka\'s resource type is not installed.'],
        ['`get-terminating-pods` built an invalid output template for the list of finalizers.', 'Template error flagged by the regression pass.', 'Generator fixed for lists of plain values.'],
        ['`backup-postgresql` showed `--dry-run` in its help examples but did not accept it.', 'Reading an "invalid arguments" result.', 'The option exists now; the generator refuses examples with unknown options.'],
        ['Helm examples for the application chart failed because they named no image.', 'Reading a "general error" result.', 'Examples now set the image.'],
        ['Chart notes, alert rules and chart READMEs named scripts that do not exist or sit in another folder (17 places).', 'New path check in `tools/check-references.py`.', 'Names and paths corrected; the check now fails on such a reference.'],
        ['`list-required-charts` listed the toolkit\'s own charts as charts to download.', 'Follow-up of the first defect.', 'Only charts that come from a repository are listed.'],
        ['Three scripts started another script with an option it does not have: `run-keda-demo` (a step would have stopped the demonstration), `create-oauth2-proxy-secret`, `collect-support-bundle`.', 'New check in the generator.', 'Options corrected; the generator now refuses such a call.'],
        ['The specification asks for an event-driven demonstration with a queue (0 to 5 pods, polling 15 s, cooldown 60 s). The single scripts existed, but no worker and no flow that puts them together.', 'Review against the definition of done.', 'New script `deploy-queue-worker`; `run-keda-demo` now sets up RabbitMQ, the worker and the rule, and waits until KEDA has accepted the rule before it checks it.'],
        ['`SECURITY.md` and the README of the Keycloak chart showed commands with options that do not exist.', 'New option check in `tools/check-references.py`.', 'Commands corrected.'],
        ['The help check failed now and then although every help text was complete. Six places in the Bash library ended a pipeline with `grep -q`; when the search stops early the writer is cut off, and Bash (with `pipefail`) counts that as a failure. The same pattern was used when a backup is validated.', 'A suite that failed once and passed on the next run.', 'All six places now read their input to the end; the rule is written down in `lib/bash/tk-core.sh`.'],
    ]))
    A('')
    A('After these finds the regression pass also searches the output of every example for messages such as "unknown flag", so that a mistake both shells share is flagged.')
    A('')
    A('## 7. What was not tested, and why')
    A('')
    L.extend(table(['Not tested', 'Reason', 'What you should do'], [
        ['Anything on Windows: `.bat` files, Windows PowerShell 5.1, paths with spaces and drive letters, line endings in practice', 'No Windows computer in the test environment', 'Run `scripts\\42-testing\\run-unit-tests.bat` and `run-cross-platform-tests.bat` first'],
        ['macOS and Bash 3.2', 'No macOS computer', 'Run `./scripts/42-testing/run-unit-tests.sh`'],
        ['A live Kubernetes cluster of any kind (Docker Desktop, Kind, AKS, on-premises)', 'None available; the API server used here has no real nodes', 'Run `run-integration-tests` on a test cluster'],
        ['Docker builds, image loading into Kind, registries', 'No Docker engine, no Kind', 'Run `run-basic-demo` on a computer with Docker'],
        ['Azure: sign-in, AKS, ACR, Key Vault, managed add-ons', 'No Azure CLI and no subscription. Tests must not create cloud costs', 'Use the read-only AKS scripts first; scripts that can cost money say so'],
        ['Compiling and testing the Java applications', 'No JDK 25; Maven Central not reachable', 'Run `run-java-tests --name java-api-server`, then the others'],
        ['Installing Istio, KEDA, cert-manager, Prometheus, Grafana, Kiali, Jaeger, OpenTelemetry, OAuth2 Proxy, Metrics Server and the optional components', 'Chart repositories not reachable', 'Install on a test cluster and run the matching `verify-...` script'],
        ['Real sign-in: Keycloak pages, OAuth2 Proxy, redirects, logout in a browser', 'No Keycloak, no gateway, no browser run', 'Run `run-sso-demo`, then `run-sso-tests`'],
        ['Mesh mutual TLS, authorization policies, routing, canary and fault injection', 'No Istio', 'Run `run-istio-demo` and `run-mtls-tests`'],
        ['Autoscaling in practice (KEDA triggers, scale to zero, load tests)', 'No KEDA, no metrics, no real pods', 'Run `run-keda-demo` and `run-keda-tests`'],
        ['Prometheus queries, alert rules and dashboards with real data', 'No Prometheus, no Grafana', 'Run `run-monitoring-demo`'],
        ['Mirroring images and charts into an internal registry; installing from an offline bundle', 'No registry, no Docker engine', 'Follow `docs/35-Air-Gapped-Installation.md` on a connected computer first'],
        ['PSScriptAnalyzer and Pester 5', 'Modules not installed; the PowerShell tests ran with the small built-in runner instead', 'Install both modules and run `run-unit-tests`'],
        ['Schema check of rendered charts with kubeconform', 'Not installed', 'Install kubeconform and run `run-helm-tests`'],
        ['The CI pipelines on GitHub Actions, Azure DevOps and Jenkins', 'No CI system', 'Start with the stages "static checks" and "unit tests"'],
        ['Browser tests (`tests/e2e`, Playwright)', 'Need a running single sign-on setup', 'Run them after `run-sso-demo`'],
    ]))
    A('')
    A('## 8. Tested versions')
    A('')
    A('The versions that the toolkit **installs** are pinned in `config/versions.yaml` and explained in `VERSION-MATRIX.md`. They were looked up in official sources but, as section 7 says, the components were not installed here. The versions of the tools that **ran the tests** are in section 3. Note that the test API server is newer than the pinned Kubernetes version: the pinned version itself was not tested.')
    A('')
    A('## 9. Repeat the tests yourself')
    A('')
    A('```bash')
    A('# No cluster needed (about five minutes):')
    A('./scripts/42-testing/run-unit-tests.sh')
    A('./scripts/42-testing/run-helm-tests.sh')
    A('./scripts/42-testing/run-cross-platform-tests.sh')
    A('')
    A('# Needs a JDK 25 and internet access (or your Maven mirror):')
    A('./scripts/42-testing/run-java-tests.sh')
    A('')
    A('# Needs a TEST cluster. These suites only read, except where the help says otherwise:')
    A('./scripts/42-testing/run-integration-tests.sh --profile kind')
    A('./scripts/42-testing/run-security-tests.sh --profile kind')
    A('./scripts/42-testing/run-sso-tests.sh --profile kind')
    A('./scripts/42-testing/run-mtls-tests.sh --profile kind')
    A('./scripts/42-testing/run-keda-tests.sh --profile kind')
    A('')
    A('# Everything, then one report:')
    A('./scripts/42-testing/run-all-tests.sh --with-java --with-cluster --with-mtls --with-keda --profile kind')
    A('./scripts/42-testing/generate-test-report.sh --details')
    A('```')
    A('')
    A('On Windows use the same names with `.bat`, for example `scripts\\42-testing\\run-unit-tests.bat`.')
    A('')
    A('The two-shell regression pass and the simulated cluster are tools for maintainers; `tests/README.md` explains how to start them.')
    A('')
    path = os.path.join(ROOT, 'TEST-RESULTS.md')
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('\n'.join(L))
    print('Wrote TEST-RESULTS.md: %d scripts, %s; %d suite result(s).' % (total, ', '.join('%s %d' % (k, v) for k, v in sorted(statuses.items())), len(suites)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
