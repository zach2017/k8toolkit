# Toolkit developer tools

Everything in `scripts/` and the four `SCRIPT-INDEX.*` files is generated from the
metadata registry in `registry/`. To add or change a script, edit the registry and
run the generator:

```bash
python3 tools/generate.py           # regenerate scripts/ and SCRIPT-INDEX.*
python3 tools/generate.py --check   # CI: fail when generated files are stale
python3 tools/generate.py --list    # list script names
```

Requires Python 3.8+ and PyYAML. The scripts themselves need neither.

## Why a generator

The specification asks for one script per task, each on three platforms, with
identical arguments, help and behaviour. Writing ~1000 tasks three times by hand
guarantees drift. Instead each task is described once:

| Piece | Location | Role |
|---|---|---|
| Registry | `registry/NN-category.yaml` | one entry per task: purpose, arguments, body |
| Shared vocabulary | `registry/_common.yaml` | sample values, argument library, verb and concept explanations |
| Bash library | `lib/bash/tk-*.sh` | implements every verb for Linux and macOS (Bash 3.2+) |
| PowerShell library | `lib/powershell/Tk.*.ps1` | implements the same verbs for Windows (PowerShell 5.1+) |
| Generator | `tools/generate.py`, `tools/tkgen/` | emits `name.sh`, `name.ps1`, `name.bat`, READMEs and the catalog |

The generator refuses to run when a verb or probe function exists in only one of
the two libraries, so the platforms cannot silently diverge. It also refuses

- a body that uses an option the script does not declare,
- a help example with an option the script does not accept,
- a script that starts another script with an option the other one does not accept,
- a name of a script that does not exist.

It writes a file only when its content changed, and swaps it in one step, so it
is safe to run while tests are running.

## Registry entry

```yaml
get-pod-restarts:
  p: List containers that have restarted, with the reason of the last termination.   # purpose (required)
  a: [pod]                       # arguments: names from arglib, or "name[+][!|*][=default]|validator|description"
  list: pods                     # shorthand: a table built with a kubectl go-template
  sub: .status.containerStatuses # one row per nested item; the parent is $p
  where: 'gt .restartCount 0'    # go-template condition that selects rows
  cols: {POD: $p.metadata.name, CONTAINER: .name, RESTARTS: .restartCount}
  rel: [get-previous-logs]       # related scripts
```

Argument markers: `+` required, `!` flag, `*` repeatable, `=value` default,
`=@CFG:KEY` default from the configuration profile.

Other shorthands: `clist:` (cluster-scoped list), `one:` / `cone:` with `fields:`
(one object, one row per field). Everything else uses a body.

## Body language (`b:`)

One statement per line; each verb is a library function on both platforms.

```text
VERB word word ...             call a verb
if COND / elif COND / else / end      COND: opt | !opt | opt == value | ok PROBE... | a and b | a or b
set NAME = WORD                default NAME = WORD
let NAME = PROBE...            capture output, stop on failure   (let? tolerates failure)
each OPT ... end               loop over a repeatable option: ${_}, ${_k}, ${_v}
sh: <bash>                     ps: <powershell>      one platform only
```

Words: `${option}`, `${CFG.KEY}`, `${VER.component.field}`, `${NS}`, `${CTX}`, `${ROOT}`,
`${OUT}` (the output folder), `${TMP}`, `${STAMP}` / `${STAMPLOWER}` (UTC timestamp), `${DOMAIN}` (cluster DNS domain),
`@block` (named text from `tpl:`), `[--flag=${opt}]` (only when set), `?opt:WORD`,
`?!opt:WORD`, `*multi:WORD`, `@@` (arguments after `--`).

Probes (used by `check`, `show`, `stat`, `evidence`, `table`, `let`, `if ok`):
`k` / `kn` kubectl (cluster-scoped / namespaced), `tpl` / `ctpl` kubectl get with a
go-template, `ktpl` any kubectl command with a go-template, `x` external command,
`fn` library function. Probe modifiers wrap another probe: `count PROBE...` (number of
lines), `last N` / `first N`, `grep REGEX` / `grepv REGEX` (case-insensitive), `newer DURATION`
(rows whose first field is a newer time), `catalog-count` (known problems found in the output).

Main verbs:

| Group | Verbs |
|---|---|
| kubectl | `k kn kstream knstream klong knlong`, `list clist table` |
| change | `mutate cmutate` (server dry run), `mutate-preview`, `destroy cdestroy` (confirm), `apply capply`, `delete-rendered`, `exec` |
| safety | `require oneof conflict explicit confirm confirm-name guard-namespace banner` |
| reports | `report lreport field section check wcheck show stat evidence catalog skip endreport` |
| logs | `logs pod NAME` / `logs selector LABELS` / `logs all`, `logs-export DIR ...`, `filter-lines FILE` |
| files | `render-to FILE @block`, `export-table FILE HEADERS PROBE...`, `ensure` / `censure` (create-or-update) |
| tools | `helm helm-install helm-component helm-uninstall az istioctl run try stream` |
| orchestration | `call trycall steps-begin step steps-end` |
| image list and upgrades | `images-use images-set` (the image list), `lane-start lane-weights lane-rollout lane-promote lane-remove` (the two lanes of an upgrade) |

Complex tasks may supply `bash:` and `ps:` bodies instead of `b:`; both are required.

## Rules the generator enforces

- every verb and `fn` probe exists in both libraries
- generated text is ASCII (Windows PowerShell 5.1 reads scripts as ANSI)
- no argument with an embedded double quote reaches a native tool (PowerShell 5.1
  cannot pass it reliably); use a go-template probe, which travels in a file
- no bare `*` argument (PowerShell expands it on Linux and macOS)
- every option used in a body is declared; every called script exists

## Testing what was generated

```bash
tests/parity/compare.sh get-pods --namespace demo   # one script, Bash vs PowerShell
tests/parity/smoke.sh 07-pods                       # a whole category
tests/integration/control-plane.sh start            # local API server for tests (no containers)
tests/integration/fake-kubelet.sh &                 # simulated nodes and pod states
tests/integration/fixtures.sh apply                 # sample resources used by the help examples
```

The suites in `scripts/42-testing` are the normal way to test: `run-unit-tests`,
`run-helm-tests`, `run-cross-platform-tests`. See `tests/README.md`.

## The other generators

Everything that can be derived is derived, so that scripts, examples and guides
cannot drift apart. Each tool refuses to write when it finds a script, an
option, a setting or a diagram that does not exist, and each has `--check` for
CI.

| Tool | Writes | From |
|---|---|---|
| `generate.py` | `scripts/`, `SCRIPT-INDEX.*`, `lib/common/script-map.tsv` | `registry/*.yaml` |
| `build-examples.py` | `examples/NN-name/` (README, `.steps`, `.sh`, `.bat`) | the list in the tool itself; options are checked against `SCRIPT-INDEX.json` |
| `build-docs.py` | `docs/*.md`, `docs/diagrams/*.mmd` | `docs_content.py`, `docs_content_a.py`, `docs_content_b.py`, `docs_content_c.py`, the registry, `lib/common/error-catalog.tsv`, `config/versions.yaml` |
| `build-prometheus-doc.py` | `docs/prometheus/Prometheus-Queries-and-Troubleshooting.md` | the list in the tool itself; PromQL syntax is checked when the Python package `promql-parser` is installed |
| `build-version-matrix.py` | `VERSION-MATRIX.md` | `config/versions.yaml` |
| `build-images-doc.py` | `IMAGES.md`: the global image list as a page for reading | `config/images.yaml`, `config/versions.yaml` - through the script `list-images`, so the page cannot say something else than the script |
| `build-learn.py` | `learn/TUTORIAL.md`, `learn/tutorial.html`, `learn/quiz.html`: the tutorial with the raw commands, and the quiz | `learn/content/*.yaml`, the templates and the compiled Tailwind CSS in `learn/src/`, `config/versions.yaml`. Refuses a command that names a toolkit script, a `docker` step without a Podman version, and a question without four options. `--verify-tools` compares every `kubectl`, `helm` and `docker` line with the built-in help of the installed tools |
| `build-guides.py` | `docs/Kubernetes-Platform-Toolkit-Guide.docx` and `.pdf`, `docs/Kubernetes-Troubleshooting-Guide.docx` | the same content as `build-docs.py`; needs Node.js with the package `docx`, LibreOffice, mermaid-cli and the Python package `pypdf` |
| `build-dashboards.py` | the Grafana dashboards in `helm/monitoring` | the list in the tool itself |
| `build-error-catalog.py` | `lib/common/error-catalog.tsv` | the list in the tool itself |
| `sync-applications.py` | the shared files in every `applications/NAME/` | `applications/_shared/` |
| `check-references.py` | nothing: it lists script names, `scripts/CATEGORY/NAME` paths and options after such a path that do not exist. Reviewed words that only look like script names are in `reference-allowlist.txt` | registry, charts, docs, examples, the tutorial in `learn/`, every text file |
| `build-script-status.py` | `tests/results/script-status.tsv`: one test status per script | `tests/results/parity-*.tsv` (written by `tests/parity/smoke.sh`) |
| `build-test-results.py` | `TEST-RESULTS.md` | `tests/results/` (parity results, suite results, environment) |
| `check-links.py` | nothing: it lists relative links in Markdown and HTML files that lead nowhere | every `.md` file, `docs/html/` |
| `build-html-docs.py` | `docs/html/`: the guides as pages that work offline (no script, nothing loaded from the internet) | `docs/*.md`, the diagrams; needs pandoc and mermaid-cli |

After a change, run them in this order:

```bash
python3 tools/generate.py
python3 tools/check-references.py --strict
python3 tools/sync-applications.py
python3 tools/build-examples.py
python3 tools/build-docs.py
python3 tools/build-prometheus-doc.py
python3 tools/build-version-matrix.py
python3 tools/build-images-doc.py      # after a version in config/images.yaml changed
python3 tools/build-learn.py           # after a change in learn/content or learn/src
python3 tools/build-html-docs.py     # optional: the offline HTML pages
python3 tools/build-guides.py        # optional: the Word and PDF guides
python3 tools/check-links.py
```

Diagrams are Mermaid text in `docs_content.py`. Check a changed diagram with
Mermaid itself before you commit it (for example with `mmdc`, the Mermaid
command-line tool); `build-guides.py` draws every diagram and fails on one that
does not render.
