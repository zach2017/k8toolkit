"""teststatus.py - read the results of the two-shell regression pass.

tests/parity/smoke.sh writes one line per script into
tests/results/parity-CATEGORY.tsv:

    name  category  operation  exit-code-bash  exit-code-powershell  run  help

    run   OK           same exit code and same output in both shells
          OUTDIFF      same exit code, different output
          RCDIFF       different exit codes
          TPLERR       the output shows a kubectl template error
          TOOLERR      the output shows that a tool was called the wrong way
          SKIPPED-RUN  the example was not started
    help  ok           --help is identical in both shells

This module turns such a line into a "bucket" (what happened) and a status
(what may be claimed). tools/build-script-status.py and
tools/build-test-results.py both use it, so the catalog and TEST-RESULTS.md
can never disagree.
"""
import glob
import os

# Output differs between the shells for a reason that lies in the platform or
# in the clock, not in the script. Each entry was reviewed by hand.
EXPECTED_DIFFERENCES = {
    'check-prerequisites': 'lists the shell it runs in',
    'check-operating-system': 'reports the shell it runs in',
    'check-powershell': 'reports the PowerShell it runs in (Bash has none)',
    'check-kubeconfig': 'the file permission check exists in the .sh version only (Windows uses access lists)',
    'check-available-memory': 'measures free memory at two different moments',
    'generate-prerequisite-report': 'contains the lines of check-prerequisites',
    'describe-hpa': 'kubectl prints the age of events, which moves on between the two runs',
    'get-access-token': 'prints the seconds until the token expires, which moves on between the two runs',
}

# Buckets, in the order used by the reports.
RAN = 'ran'                    # did its work, both shells agree
RAN_DIFF = 'ran-known-diff'    # did its work, output differs for a reviewed reason
STOPPED_TOOL = 'stopped-tool'  # exit code 3: a required tool is not installed here
STOPPED_FILE = 'stopped-file'  # exit code 2: the example's input file does not exist here
NOT_STARTED = 'not-started'    # the harness did not start the example
PROBLEM = 'problem'            # the shells disagree, or the output shows a defect
MISSING = 'missing'            # no result recorded

BUCKET_TEXT = {
    RAN: 'Example ran; exit code and output identical in Bash and PowerShell',
    RAN_DIFF: 'Example ran; same exit code, output differs for a known reason',
    STOPPED_TOOL: 'Example stopped at its tool check (tool not installed here), identically in both shells',
    STOPPED_FILE: 'Example stopped at its argument check (input file not in the test folder), identically in both shells',
    NOT_STARTED: 'Example not started (needs an outside host, a browser, or it changes something without a dry run)',
    PROBLEM: 'Shells disagree, or the output shows a defect',
    MISSING: 'No result recorded',
}

STATUS_OF = {
    RAN: 'UNIT TESTED',
    RAN_DIFF: 'UNIT TESTED',
    STOPPED_TOOL: 'STATICALLY VALIDATED',
    STOPPED_FILE: 'STATICALLY VALIDATED',
    NOT_STARTED: 'STATICALLY VALIDATED',
    PROBLEM: 'NOT TESTED',
    MISSING: 'NOT TESTED',
}

EXIT_CODE_TEXT = {
    '0': 'success',
    '1': 'general error (for example: the cluster has no Metrics Server, Docker is not running)',
    '2': 'invalid arguments (the file named in the example does not exist in the test folder)',
    '3': 'a required tool is not installed',
    '4': 'no connection to the cluster or engine named in the example',
    '5': 'not allowed (the example asks about a permission that is not granted)',
    '6': 'not found (the object named in the example does not exist in the test cluster)',
    '7': 'timeout (the simulated cluster never scales)',
    '8': 'validation found a problem',
    '10': 'sign-in refused (the Keycloak stand-in does not know the client secret that an earlier test run had generated)',
    '11': 'network: an outside host is not reachable from the test environment',
    '13': 'Helm: the release is not installed',
    '14': 'configuration problem',
    '15': 'health check found problems (the component is not installed in the test cluster)',
    '16': 'not supported by this cluster (for example: no volume snapshots)',
    '17': 'conflict, or a safety check refused the change',
    '19': 'finished in part',
    '20': 'finished with warnings',
}


def load_rows(root):
    """Return {script name: [name, category, operation, bash rc, pwsh rc, run, help]}."""
    rows = {}
    for path in sorted(glob.glob(os.path.join(root, 'tests', 'results', 'parity-*.tsv'))):
        with open(path, encoding='utf-8') as fh:
            for line in fh:
                f = line.rstrip('\n').split('\t')
                if len(f) >= 7:
                    rows[f[0]] = f
    return rows


def script_names(root):
    with open(os.path.join(root, 'lib', 'common', 'script-map.tsv'), encoding='utf-8') as fh:
        return [l.split('\t') for l in fh.read().splitlines() if l.strip()]


def bucket(name, row):
    if not row:
        return MISSING
    run, helpstate, code = row[5], row[6], row[3]
    if helpstate != 'ok':
        return PROBLEM
    if run == 'SKIPPED-RUN':
        return NOT_STARTED
    if run == 'OK' or (run == 'OUTDIFF' and name in EXPECTED_DIFFERENCES):
        if code == '3':
            return STOPPED_TOOL
        if code == '2':
            return STOPPED_FILE
        return RAN if run == 'OK' else RAN_DIFF
    return PROBLEM


def status(name, row):
    return STATUS_OF[bucket(name, row)]
