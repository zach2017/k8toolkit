#!/usr/bin/env python3
"""build-script-status.py - write tests/results/script-status.tsv from the parity results.

tests/parity/smoke.sh records, per script, whether the help of the Bash and
the PowerShell version is identical and whether the example gave the same
exit code and output in both shells. This tool turns those records into one
status per script. tools/generate.py copies the status into the script
catalog (SCRIPT-INDEX.*, field "test status").

The statuses are deliberately modest:

  STATICALLY VALIDATED  The script parses in Bash and in PowerShell and prints
                        the same help in both. Its example did not do its
                        work here: it was not started (it needs a chart
                        repository, a registry, Maven Central, a browser, or
                        it changes something and has no dry run), or it
                        stopped at its first check because a tool is not
                        installed here (exit code 3) or because the file named
                        in the example does not exist in the test folder
                        (exit code 2).
  UNIT TESTED           Also, its example ran in both shells with the same
                        exit code and the same output - against a Kubernetes
                        API server with simulated nodes and stand-ins for
                        pods, Keycloak and Prometheus. Scripts that change
                        something ran as a dry run. The exit code may be a
                        finding ("not found", "not healthy"): the simulated
                        cluster does not contain everything.
  NOT TESTED            The two shells disagreed, or the output showed a
                        defect that is not explained. Listed in
                        TEST-RESULTS.md.

No script is marked INTEGRATION TESTED or LIVE CLUSTER VERIFIED by this tool:
that needs a real cluster. Run the suites in scripts/42-testing on yours.

Usage: python3 tools/build-script-status.py
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from tkgen import teststatus  # noqa: E402


def main():
    rows = teststatus.load_rows(ROOT)
    out, count = [], {}
    for parts in teststatus.script_names(ROOT):
        name = parts[0]
        state = teststatus.status(name, rows.get(name))
        count[state] = count.get(state, 0) + 1
        out.append('%s\t%s' % (name, state))
    path = os.path.join(ROOT, 'tests', 'results', 'script-status.tsv')
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('# script <tab> status. Written by tools/build-script-status.py from tests/results/parity-*.tsv.\n')
        fh.write('# The meaning of each status is explained in that tool and in TEST-RESULTS.md.\n')
        fh.write('\n'.join(out) + '\n')
    print('script-status.tsv: ' + ', '.join('%s %d' % (k, v) for k, v in sorted(count.items())))
    return 0


if __name__ == '__main__':
    sys.exit(main())
