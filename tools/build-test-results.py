#!/usr/bin/env python3
"""build-test-results.py - write TEST-RESULTS.md from the recorded test results.

Numbers in a test report must not be typed by hand. This tool reads

  tests/results/parity-*.tsv       two-shell regression pass (tests/parity/smoke.sh)
  tests/results/suites/*.status    result line of each test suite
  tests/results/suites/*.tsv       one row per test of each suite
  tests/results/suites/learn.*     the checks of the tutorial and the quiz (tests/learn/browser-test.js --record)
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
    ('image-upgrade', 'Image upgrade drill', 'run-image-upgrade-tests', 'Bash'),
    ('image-upgrade-powershell', 'Image upgrade drill', 'run-image-upgrade-tests', 'PowerShell'),
    ('java', 'Java tests', 'run-java-tests', 'Bash'),
    ('all', 'All suites together', 'run-all-tests', 'Bash'),
]
CLUSTER_SUITES = ('integration', 'security', 'sso', 'mtls', 'keda')
DRILL_SUITES = ('image-upgrade', 'image-upgrade-powershell')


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
    learn = None
    st = read_tsv(os.path.join(sdir, 'learn.status'))
    if st:
        learn = (st[0], read_tsv(os.path.join(sdir, 'learn.tsv')))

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
    A('- The **image upgrade** (`upgrade-image`, `rollback-image-upgrade`) ran from end to end on the simulated cluster in both shells: second lane, tests, route changes, promotion, rollback, and going back by itself when a test fails or the new pods turn unhealthy. The VirtualServices really changed and the API server checked them against the resource definitions of Istio. **No Istio proxy ran, so no request was ever moved**: whether users see no failed request during an upgrade is NOT TESTED (section 7).')
    if learn:
        A('- The **tutorial and the quiz** (`learn/`) were tested as files in a headless Chromium: %s checks, %s passed, %s failed, %s not run. Every `kubectl`, `helm` and `docker` line of the tutorial was compared with the built-in help of the installed tools. Its `podman`, `kind`, `az` and `istioctl` commands were **not run**, no Docker engine was available, and no other browser was tried (section 5.5).' % (learn[0][1], learn[0][2], learn[0][4], learn[0][5]))
    else:
        A('- The **tutorial and the quiz** (`learn/`): no recorded test run (`node tests/learn/browser-test.js --record`). NOT TESTED.')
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
    A('- The **resource definitions** (CRDs) of Istio, the Gateway API and cert-manager are installed in the simulated cluster, so objects such as VirtualServices can be created and the API server checks them against their schema and validation rules. **Nothing acts on these objects**: there is no Istio control plane, no gateway and no sidecar.')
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
        ['Istio scripts (20 to 22)', 'UNIT TESTED without Istio', 'Read and check scripts ran against a cluster that has the resource definitions of Istio but no Istio control plane, gateway or sidecar, and reported that correctly. Installing, routing and policies with a real mesh: NOT TESTED.'],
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
        ['Image list (49: `list-images`, `get-running-images`, `compare-images`, `set-image-version`)', 'UNIT TESTED', 'Both shells give the same rows from the same list; reading the pods and deployments ran against the simulated cluster; writing the list was compared byte for byte between the shells, also for files with Windows line endings (sections 5.2 and 5.3).'],
        ['Image upgrade with two lanes (49: `upgrade-image`, `rollback-image-upgrade` and the single steps)', 'UNIT TESTED on the simulated cluster; NOT TESTED with a real mesh', 'Section 5.3. What is shown: the second lane is installed correctly, its pods are never behind the main Service, the VirtualServices get the right weights and are put back, a failing test or unhealthy pods send everything back, requests are not sent back to a main lane without a Ready pod, the image list is updated. What is NOT shown: that Istio proxies follow the weights without a failed request, and the behaviour under load. Run `run-image-upgrade-tests` on a test cluster with Istio.'],
        ['Tutorial and quiz (`learn/TUTORIAL.md`, `learn/tutorial.html`, `learn/quiz.html`)', 'The pages: UNIT TESTED in a headless Chromium. The commands: STATICALLY VALIDATED in part, NOT TESTED on real tools', 'Section 5.5. The quiz logic (score in local storage, the 75% line, certificate, print, download, hints, switch, keyboard) was exercised in a browser. `kubectl`, `helm` and `docker` lines were compared with the help of the installed tools; `podman`, `kind`, `az` and `istioctl` lines were only read. Nothing of the tutorial ran on a real cluster.'],
        ['Examples (23 folders)', 'UNIT TESTED in part', 'Both example runners agree on help, listing and error cases. Two examples ran on the simulated cluster; all 115 step files list valid steps (the builder refuses an unknown script or option). Example 23 (image upgrade) also ran there, in Bash only, all five steps with a copy of the image list: upgrade and hold, verify, go back, upgrade completely, and return to the first version in the cleanup step (which refuses to start without `--yes`). With the PowerShell runner only step 1 was run (same output as in Bash). The `.bat` files were not run.'],
        ['Documentation (46 guides, Prometheus guide)', 'STATICALLY VALIDATED', 'Built from the registry, so every command, option and configuration key named in a guide exists. Relative links are checked by `tools/check-links.py`. All Mermaid diagrams parse and render.'],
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
    A('The simulated cluster held sample workloads (healthy ones and deliberately broken ones) and the releases that the flows of section 5.3 installed: PostgreSQL, Keycloak, the realm and the Java applications. It had the resource definitions of Istio (and, for the scripts of category 49, the demonstration routes installed with `install-istio-routing`), but no Istio control plane, gateway or sidecar, no KEDA operator, no Prometheus and no Grafana. Categories 30, 42 and 49 were run again after the image list and the image upgrade were added. The scripts of the other categories were compared with the previous delivery: they are unchanged, except for help text: in 45 of them one doubled period was removed, and in eight the help no longer names a dry run that the script does not have. After these changes the help of all 1042 scripts was compared once more in both shells (`tests/parity/help-parity.sh`): identical. The image scripts changed once more after that; their category was compared again, with the same result.')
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
            if key in DRILL_SUITES:
                A('Ran against the simulated cluster: `--tag 1.0.1 --pause 1`, service `java-api-server` with two pods and its gateway route. Every step really changed the cluster (Helm releases, Services, VirtualServices) and put it back. Pods are only marked as running there and no image is pulled, so "the new version is healthy" means: the API reports its pods as Ready. Health and smoke requests were answered by the stand-in for commands inside pods. **No request passed a proxy.**')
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
        ['Image upgrade by hand: `check-image-upgrade-prerequisites`, `start-image-upgrade --tag 1.0.1`, `test-image-candidate`, `set-image-traffic --percent 10`, `get-image-upgrade-status`, `shift-image-traffic` (10, 50, 100), `promote-image-upgrade`', 'Bash, PowerShell (each a complete run)', 'Exit code 0 at every step in both shells. Checked in the cluster after each step: a second Helm release `java-api-server-candidate` with two pods on two nodes, its own Service and PodDisruptionBudget, the service account of the main lane; the EndpointSlice of the main Service holds only pods of the main lane; the gateway VirtualService carries both destinations with the weights asked for and keeps its timeout and retry settings; a VirtualService for callers inside the mesh is written and removed again; at the end one Deployment with the new image, the route as it was before, and the image list with the new version and the old one as previous.'],
        ['`rollback-image-upgrade` while an upgrade is in progress (requests at 50% and at 100%)', 'Bash, PowerShell, and across shells (started in one, rolled back in the other)', 'Routes back to the main lane, mesh route removed, lane removed; Deployment, route and image list as before the upgrade.'],
        ['`rollback-image-upgrade` after a finished upgrade', 'Bash, PowerShell', 'Refuses without `--yes`; with it, rolls the previous version out again through the same four steps and swaps the two versions in the image list.'],
        ['`upgrade-image` with a smoke request that fails (the stand-in answers 502)', 'Bash, PowerShell', 'Exit code 15 in both, identical output. The new lane is removed, no route was touched, the image list is unchanged.'],
        ['`upgrade-image` while the pods of the new lane turn unhealthy during the first step (their status was set by hand: not Ready, restarts)', 'Bash, PowerShell', 'Exit code 15 in both, identical output. The health look after the step finds both problems, every route goes back to the main lane, the lane is removed, the main lane still has all its pods.'],
        ['Routes of several kinds: a route in another namespace that names the service by its full name, a route with two rules of which one leads elsewhere, a route with subsets', 'Bash, PowerShell', 'The plain routes are changed and put back, with the right name form for the new lane. The route with subsets is left alone and named in a warning. After going back the routes were compared with their state before: equal, except that a single destination that had said `weight: 100` comes back without that line (same meaning; the help says so).'],
        ['A new lane removed by hand while routes still point to it', 'Bash, PowerShell', '`check-image-upgrade-prerequisites` reports it (exit code 17); `rollback-image-upgrade` puts the routes back.'],
        ['An account limited to one namespace; a read-only account', 'Bash, PowerShell', 'The limited account gets a warning and changes the routes of its namespace only. The read-only account gets exit code 5 and "No route was changed".'],
        ['`upgrade-image` and `rollback-image-upgrade` for a service with `strategy: rolling` (`java-mtls-server`)', 'Bash, PowerShell', 'Helm upgraded the release in place with its automatic undo switched on; the image list was updated. The automatic undo itself was not provoked.'],
        ['Going back while the main lane has no Ready pod (it was scaled to zero by hand during a held upgrade): `rollback-image-upgrade`, `set-image-traffic --percent 50`, `shift-image-traffic --steps 50`, `set-image-traffic --percent 0 --dry-run`', 'Bash, PowerShell', 'Exit code 15 each time, identical output, and no route was changed: all requests stayed on the new lane, which was the only one with Ready pods. `set-image-traffic --percent 100` was still allowed. After the main lane had its pods again, `rollback-image-upgrade` went back as usual.'],
        ['The same with `rollback-image-upgrade --force`', 'Bash, PowerShell', 'A warning says that the requests fail until a pod is Ready; then the routes go back and the new lane is removed, as asked.'],
        ['Going back while the main lane has fewer Ready pods than the new lane (one instead of two)', 'Bash, PowerShell', 'A warning names both numbers; the routes go back.'],
        ['The new lane turns unhealthy while the main lane has no Ready pod either', 'Bash, PowerShell', 'Exit code 15; every route goes back to the main lane and a warning says that it has no Ready pod and how to start it.'],
        ['`check-image-upgrade-prerequisites` for a service with a HorizontalPodAutoscaler', 'Bash, PowerShell', 'A warning names the autoscaler with its smallest and largest number of pods and the scripts that hold the size during an upgrade. Without an autoscaler the check passes.'],
        ['`run-image-upgrade-tests --tag 1.0.1` (the drill of section 5.2)', 'Bash, PowerShell', '11 of 11 tests passed in both; the service ran its first version at the end and the image list of the project was not changed (the suite works on a copy).'],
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
        ['Facts about Istio that the upgrade relies on', 'Looked up in the Istio documentation while the scripts were written: weights between two destinations move a share of the requests; a route bound to a gateway does not apply to sidecars unless `mesh` is listed; the protocol of a port is taken from its name or `appProtocol`, and Istio tries to detect it from the traffic when neither says it. The behaviour itself was not observed (no mesh).'],
        ['The page `IMAGES.md` (`tools/build-images-doc.py --check`)', 'Matches the image list; the rows come from `list-images` itself.'],
        ['PromQL in the Prometheus guide', 'All queries parse (syntax only - they were not run against a real Prometheus).'],
        ['Application sources shared between the seven projects (`tools/sync-applications.py --check`)', 'In sync.'],
        ['Syntax of the Java sources', 'All 62 `.java` files were read by the Java 21 compiler without one syntax error. The compiler could not go further: without the Spring libraries every other message (1441) is about a library class it cannot find. **This is not a compile**: wrong method names or types would only show with the libraries and a JDK 25.'],
        ['Secrets in the project (suite check "no private keys")', 'No private key and no real credential is part of the delivery.'],
        ['Image tags (suite check "no latest tags")', 'No chart or manifest uses the tag `latest`.'],
        ['GitHub Actions workflow (`actionlint`)', 'No finding.'],
    ]))
    A('')
    A('### 5.5 The tutorial and the quiz')
    A('')
    A('`learn/quiz.html` and `learn/tutorial.html` were opened as files in a headless Chromium by `tests/learn/browser-test.js`. No web server and no cluster is involved. To reach a wanted score the test clicks the option it knows to be right or wrong. It does **not** judge whether the answers of the quiz are correct: the 115 questions and their explanations were written and reviewed by hand, by one author.')
    A('')
    if learn:
        A('Result: **%s** - %s checks, %s passed, %s failed, %s not run.' % (learn[0][0], learn[0][1], learn[0][2], learn[0][4], learn[0][5]))
        A('')
        L.extend(table(['Check', 'Result', 'Detail'], [[r[1], r[2], r[3] if len(r) > 3 else ''] for r in learn[1]]))
        A('')
    else:
        A('No recorded run. Start it with `node tests/learn/browser-test.js --record`.')
        A('')
    A('Also done, by hand:')
    A('')
    A('- Pictures of every view were looked at: start page, a question with its hint, an answered question, both results, the certificate on screen, as a printed page and as the downloaded picture, and the pages in a window 360 pixels wide. Three layout defects were found this way (section 6).')
    A('- The 17 `kubectl` lines of the worked example (Part 1, steps 7 and 9 to 13) were run against the simulated cluster: exit code 0 each time. That cluster marks every pod as running, so the step "break it on purpose" did not break anything there; the outputs the tutorial describes are those of a kind cluster and were not recorded from a run.')
    A('- The `podman`, `kind`, `az`, `istioctl`, `cmctl`, `kubelogin`, `openssl`, `curl` and `jq` lines were read one by one. Four mistakes in the content were found this way (section 6).')
    A('- Facts that are easy to get wrong were looked up in the official documentation while the content was written, among them: the flags `--cpu` and `--memory` of `kubectl autoscale` (kubectl 1.34 and newer), `az acr login` with Podman and with `--expose-token`, what `az aks check-acr` does, the Istio add-on commands of AKS, the KEDA annotations that pause a ScaledObject, building for two CPU types with Podman, and loading images into kind with Podman.')
    A('')
    A('What these checks do not show: that a command does on a real cluster what the tutorial says; anything about `podman`, `kind`, `az` and `istioctl` beyond careful reading; the pages in Firefox, Safari or on a real phone; a certificate on paper.')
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
    A('Found while the image list and the image upgrade were built (all fixed before delivery):')
    A('')
    L.extend(table(['Defect', 'How it was found', 'Fix'], [
        ['An option of a new script took its kind from a shared option of the same name and became a switch without a value.', 'A real run ended with "unexpected argument".', 'The option was renamed (`--previous-version`).'],
        ['The PowerShell version stopped with an error when a tool printed a row that was shorter than expected; the Bash version ignored such a row.', 'A unit test with the stand-in tools - the two shells disagreed.', 'Rows are read defensively in PowerShell too; the same test now runs in both shells.'],
        ['After `promote-image-upgrade` the message said "0% of the requests go to the new version", which reads like a failure.', 'Reading the output of a complete run.', 'Messages now speak of the main lane and the new lane, and say "every request goes to the main lane again".'],
        ['Routes kept pointing to a lane that somebody had removed by hand; `rollback-image-upgrade` then offered to roll back the previous version instead of repairing the routes.', 'Review of what can go wrong, then a test that provokes it.', '`rollback-image-upgrade` puts such routes back; `check-image-upgrade-prerequisites` reports them.'],
        ['A failed read of the routes ended with the hint "some routes may be changed already" although nothing had been changed.', 'Test with a read-only account.', 'The script counts its changes and says "No route was changed" when that is the case.'],
        ['The first way of making test pods unhealthy on the simulated cluster did nothing, so a "go back by itself" test passed without testing it.', 'The run ended with exit code 0 where 15 was expected.', 'The test now sets the pod status directly and checks for exit code 15 and the two problem lines.'],
        ['`tests/parity/compare.sh` reported the time stamp that Helm prints as a difference between the shells.', 'Reading a difference of one line.', 'The time stamp is left out of the comparison, as in the regression pass.'],
        ['Going back could send every request to a main lane without pods. An autoscaler shrinks the main lane while the new lane takes the requests - with KEDA and a minimum of 0, down to nothing - and the toolkit\'s own KEDA chart scales the very service that the image list upgrades with two lanes.', 'Review of what can go wrong, then a test that provokes it (the main lane scaled to zero during a held upgrade).', 'The scripts count the Ready pods of the main lane before requests go back to it and refuse (exit code 15, nothing changed) when there is none while the new lane still answers; `--force` goes on. `check-image-upgrade-prerequisites` warns about an autoscaler and names `pause-scaled-object`. Tested in both shells and in the unit tests.'],
        ['The help of nine new scripts said under "What it runs" only that library functions are used.', 'Reading the help of the new scripts next to older ones.', 'The help now lists the kubectl and helm commands of every step.'],
        ['In 101 of the 115 quiz questions the right answer was the longest option, so the quiz could be passed by picking the longest text.', 'A measurement added to the build of the quiz.', 'The options of 109 questions were rewritten to the same length and shape. The build now reports in how many questions the right answer is clearly the longest (now 0).'],
        ['The tutorial\'s own "safe" way to create a Secret wrote the password on a command line (`printf` into a file), which puts it into the shell history; one quiz question showed a sample password on a command line.', 'Reading the commands again against the toolkit\'s rule "never place passwords on a command line".', 'The password is now typed at a hidden prompt (`stty -echo`, `read`) and written to a file that only the user can read; the sample passwords are gone.'],
        ['The air-gap chapter saved an image it had never pulled and left out one of KEDA\'s three images. The route example for callers inside the mesh listed `mesh` but not the Service name they call, so the route would not have applied to them. One question said that Istio treats a port without a protocol in its name as plain TCP; in fact Istio first tries to detect the protocol and falls back to TCP only when that fails.', 'Reading every command of the tutorial line by line, and comparing doubtful answers with the documentation of the product.', 'All three images are pulled and saved. The route names both hosts, and the quiz question explains both conditions. The question about port names was rewritten after the Istio documentation.'],
        ['On the tutorial page the commands in the dark blocks could not be read (pale text on a pale strip). On a phone the Copy button covered the end of a command, and the date, the stamp and the number of the certificate overlapped.', 'Looking at pictures of the pages; the browser test only checks behaviour.', 'The rule for words of code in running text no longer reaches into command blocks; the button stands beside the command; the certificate stacks its last row on a narrow screen.'],
        ['The help of 49 older scripts ended the line "Possible downtime" with two periods.', 'Reading the help of a new script that showed the same mistake.', 'The generator removes the extra period. Only help text changed; the help of all 49 was compared again in both shells.'],
        ['The help of eight older scripts that have no dry run named `--dry-run` under "Expected output" (`exec-pod`, `test-helm-release`, `restore-keycloak`, `restore-keycloak-database`, `get-kiali-login-token` and the three load generators).', 'Checking a sentence of the troubleshooting guide against the scripts.', 'The help now says "This script has no dry run". Only help text changed; the help of the eight was compared again in both shells.'],
    ]))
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
        ['The image upgrade with real traffic: that the proxies follow the weights, that no request fails while requests are moved or a lane is removed, the share of failed requests from Prometheus, real health and smoke answers of a new version, Helm undoing a rolling upgrade whose pods do not become Ready, an autoscaler or KEDA really changing the size of a lane during an upgrade (here the number of pods was set by hand)', 'No Istio proxy, no running containers, no Prometheus, no metrics for an autoscaler', 'On a test cluster with Istio: `run-image-upgrade-tests --namespace demo --tag 1.0.1`, with a load generator calling the service. Then repeat with a new version that is broken on purpose'],
        ['Autoscaling in practice (KEDA triggers, scale to zero, load tests)', 'No KEDA, no metrics, no real pods', 'Run `run-keda-demo` and `run-keda-tests`'],
        ['Prometheus queries, alert rules and dashboards with real data', 'No Prometheus, no Grafana', 'Run `run-monitoring-demo`'],
        ['Mirroring images and charts into an internal registry; installing from an offline bundle', 'No registry, no Docker engine', 'Follow `docs/35-Air-Gapped-Installation.md` on a connected computer first'],
        ['PSScriptAnalyzer and Pester 5', 'Modules not installed; the PowerShell tests ran with the small built-in runner instead', 'Install both modules and run `run-unit-tests`'],
        ['Schema check of rendered charts with kubeconform', 'Not installed', 'Install kubeconform and run `run-helm-tests`'],
        ['The CI pipelines on GitHub Actions, Azure DevOps and Jenkins', 'No CI system', 'Start with the stages "static checks" and "unit tests"'],
        ['Browser tests (`tests/e2e`, Playwright)', 'Need a running single sign-on setup', 'Run them after `run-sso-demo`'],
        ['The commands of the tutorial and of the quiz hints on real tools: every `podman`, `kind`, `az` and `istioctl` line; the `docker` lines beyond the spelling of their sub-commands and flags', 'Podman, kind, the Azure CLI and istioctl are not installed; the Docker client has no engine', 'Work through Part 1 of `learn/TUTORIAL.md` once with Docker and once with Podman; try the chapter commands on a test cluster'],
        ['The quiz and the tutorial in Firefox, Safari and on a real phone; printing the certificate on paper', 'Only a headless Chromium was available', 'Open `learn/quiz.html`, finish a round, print and download the certificate'],
        ['Whether each of the 115 answers of the quiz is right, by a second reviewer', 'Written and reviewed by one author', 'Read `learn/content` and correct what is wrong; `python3 tools/build-learn.py` rebuilds the pages'],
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
    A('# The tutorial and the quiz. Needs python3 with PyYAML; the browser part needs Node.js with Playwright and its Chromium:')
    A('python3 tools/build-learn.py --check --verify-tools')
    A('node tests/learn/browser-test.js')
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
    A('# Changes the TEST cluster on purpose and puts it back: an image upgrade and rollback (needs Istio and a second image tag):')
    A('./scripts/42-testing/run-image-upgrade-tests.sh --profile kind --namespace demo --tag 1.0.1')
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
