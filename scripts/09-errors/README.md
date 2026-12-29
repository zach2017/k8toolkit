# 09-errors - Events and Error Analysis

Find, explain and export errors: warning events, failed events, restart
history, termination reasons, error lines in application logs, and reports
that recognise well-known problems (CrashLoopBackOff, ImagePullBackOff,
OOMKilled, probe failures, HTTP 401/403/503 and many more) and explain each
one in plain language. Every script here is read-only: problems are
explained, never fixed automatically.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-warning-events` | List Warning events, newest last, optionally only those of the last minutes or hours. | No | `./get-warning-events.sh --namespace demo` |
| `get-failed-events` | List events that report a failure (Failed..., BackOff, Unhealthy, Evicted and similar). | No | `./get-failed-events.sh --namespace demo` |
| `get-recent-errors` | Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts). | No | `./get-recent-errors.sh --namespace demo` |
| `get-application-errors` | Print the error lines from the logs of an application's pods. | No | `./get-application-errors.sh --namespace demo --name grocery-api` |
| `get-restart-history` | List containers that restarted, with the reason, exit code and time of the last termination. | No | `./get-restart-history.sh --namespace demo` |
| `get-termination-reasons` | List why containers stopped (reason, exit code, signal and message), for current and previous terminations. | No | `./get-termination-reasons.sh --namespace demo` |
| `export-events` | Save the events of a namespace (or of all namespaces) to a file for an incident record. | No | `./export-events.sh --namespace demo` |
| `summarize-errors` | Count the well-known problems found in events and container states, or list every problem the toolkit can recognise. | No | `./summarize-errors.sh --namespace demo` |
| `generate-error-report` | Produce a report that explains every well-known problem found in a namespace (evidence, causes, checks and fixes). | No | `./generate-error-report.sh --namespace demo` |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/tasks/debug/debug-application/>
- <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_events/>
