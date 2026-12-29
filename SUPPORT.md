# Support

## Help yourself first

| You need | Do this |
|---|---|
| to know what a script does | `SCRIPT --help` (Windows: `SCRIPT.bat /?`) |
| to find a script | `scripts/42-testing/search-scripts.sh --text WORD`, or open `SCRIPT-INDEX.html` |
| to understand a topic | `docs/README.md` |
| to know why something fails | `docs/33-Troubleshooting.md`, `docs/34-Common-Errors.md`, the `diagnose-*` scripts |
| the meaning of an exit code | the EXIT CODES part of `--help` |

## Exit codes

| Code | Meaning | Code | Meaning |
|---|---|---|---|
| 0 | success | 11 | network problem |
| 1 | general error | 12 | TLS or certificate problem |
| 2 | wrong arguments, or a change was not confirmed | 13 | Helm problem |
| 3 | a required tool is missing | 14 | configuration or context problem |
| 4 | the cluster did not answer | 15 | a health check failed |
| 5 | permission denied | 16 | not supported here, or protected |
| 6 | not found | 17 | conflict (already exists, changed by someone else) |
| 7 | timeout | 18 | cancelled by you |
| 8 | validation failed | 19 | partly done; for test suites: some tests could not run |
| 9 | deployment failed | 20 | finished with warnings (with `--fail-on-warning`) |
| 10 | sign-in problem | 130 | stopped with Ctrl+C |

## Before you ask someone

Collect the facts. This writes a folder with states, events and masked logs -
no secret values:

```bash
./scripts/43-troubleshooting/collect-support-bundle.sh --namespace demo
```

```bat
scripts\43-troubleshooting\collect-support-bundle.bat --namespace demo
```

Then tell them:

1. The exact command, without secrets.
2. The output, and the exit code.
3. Your operating system and shell, and the output of `get-tool-versions`.
4. The kind of cluster (Kind, AKS, other) and its version (`get-cluster-version`).
5. What you expected to happen.

Run the failing script once more with `--debug`: it prints every command it
runs (with secrets masked).

## What this toolkit is not

It is not a product with a help desk. It comes without warranty (see
`LICENSE`). The components it installs - Kubernetes, Istio, Keycloak, KEDA,
Prometheus, Spring Boot - have their own documentation and communities; the
last part of every guide links to them.

## Known limits

Read `TEST-RESULTS.md` before you rely on a part of the toolkit: it says what
was run before delivery and what was not.
