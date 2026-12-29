# Progress tracker

Updated after every phase. The delivery report is IMPLEMENTATION-STATUS.md in
the project root; this file is the working checklist behind it.

## Done

- [x] Versions verified against official sources -> config/versions.yaml, VERSION-MATRIX.md
- [x] Shared libraries (lib/bash, lib/powershell, lib/common), help system, generator (tools/generate.py, tools/tkgen)
- [x] Registry -> scripts: 50 categories (00 to 49), 1042 scripts, each as .sh, .ps1 and .bat
- [x] Helm charts (helm/, 9 charts) with unit tests; manifests/
- [x] Java applications (applications/, 7 apps) - written; NOT compiled here (see TEST-RESULTS.md)
- [x] 29 java-build, 30 java-deploy, 31 sso, 45 cleanup, 46 demos (orchestration with --start-at, --stop-after, --skip, --resume)
- [x] 47 airgap: lists, download, export, import, mirror, bundle with checksums, validation
- [x] 42 testing: suites (unit, helm, java, cross-platform, integration, security, sso, mtls, keda, all), report, catalog scripts
- [x] tests/: bats (54 tests), PowerShell tests (52 + 5 Windows-only) with built-in runner or Pester, stand-ins for kubectl/helm/docker/az, parity scripts, Playwright tests (not run)
- [x] examples/: 23 folders, 5 steps each, built by tools/build-examples.py
- [x] docs/: 46 guides, docs/prometheus/Prometheus-Queries-and-Troubleshooting.md, 32 diagrams, offline HTML (docs/html)
- [x] Root documents: README, QUICKSTART, INSTALLATION, SECURITY, CHANGELOG, SUPPORT, LICENSE, .gitignore, .gitattributes
- [x] ci/: GitHub Actions, Azure DevOps, Jenkins (written; not run on a CI system)
- [x] VERSION-MATRIX.md, TEST-RESULTS.md, IMPLEMENTATION-STATUS.md
- [x] Word and PDF guides (docs/*.docx, docs/*.pdf)
- [x] Final checks and the zip
- [x] Added on request (2026-12-29): the global image list (config/images.yaml, IMAGES.md, lib/*/tk-images) and the image upgrade with two lanes
      (registry/49-image-upgrades.yaml, 13 scripts; run-image-upgrade-tests in 42); guide 46, example 23; unit tests (images.bats, Images.Tests.ps1), chart tests (lanes_test.yaml)
- [x] Image upgrade: requests are not sent back to a main lane without a Ready pod (exit code 15, --force goes on); warning for services with an autoscaler;
      TK_MOCK_RULES in the stand-in tools so that unit tests can give single calls their own answers
- [x] Tutorial "Kubernetes by hand" (learn/TUTORIAL.md, learn/tutorial.html): one worked example in 13 steps, 22 chapters, every docker step also for Podman
- [x] Quiz (learn/quiz.html): 115 questions, hint in two steps (look, then fix) with commands typed by hand, score in local storage,
      certificate from 75% (print on one page, PNG download); Tailwind CSS 4.3.5 compiled into the page, no network
- [x] tools/build-learn.py builds the three files from learn/content, checks the content rules, and compares kubectl, helm and docker lines with the installed tools (--verify-tools)
- [x] tests/learn/browser-test.js: 29 checks in a headless Chromium; results in tests/results/suites/learn.tsv and TEST-RESULTS.md section 5.5
- [x] Answer options rewritten so that the right answer is not the longest (was: 101 of 115 questions; now 0)

## Open - needs a system this project was not built on

These are not missing pieces of work; they are tests nobody could run yet.
TEST-RESULTS.md section 7 has the full list and what to run.

- [ ] Run the unit and cross-platform suites on Windows (cmd and PowerShell 5.1) and on macOS (Bash 3.2)
- [ ] Compile the seven Java applications with a JDK 25 and run their tests (run-java-tests)
- [ ] Install the charts of other projects (Istio, KEDA, cert-manager, monitoring, optional components) on a test cluster
- [ ] Run the demonstrations on Kind and on AKS (run-complete-demo, verify-complete-demo, cleanup-complete-demo)
- [ ] Run the browser tests in tests/e2e against a real single sign-on setup
- [ ] Run run-image-upgrade-tests on a test cluster with a real Istio mesh and with load on the service (here the routes changed, but no proxy carried traffic)
- [ ] Upgrade a service that a real autoscaler or KEDA scales (here the number of pods was set by hand to provoke the safeguard)
- [ ] Run PSScriptAnalyzer, Pester 5 and kubeconform (not installed where the project was built)
- [ ] Work through Part 1 of learn/TUTORIAL.md with Docker and with Podman on a computer with kind; try the az and istioctl commands of the chapters (none of them ran here)
- [ ] Open learn/quiz.html in Firefox, Safari and on a phone: finish a round, print and download the certificate (only Chromium was used)
- [ ] Have a second person review the 115 answers in learn/content
- [ ] Mention the tutorial and the quiz in the Word and PDF guides (tools/build-guides.py) at their next rebuild
- [ ] Run the three CI pipelines on their CI systems
- [ ] Confirm the licence (MIT was chosen as a default)

## Conventions worth knowing before changing anything

- Scripts are generated. Change registry/NN-category.yaml or the libraries, then run `python3 tools/generate.py`.
- A new verb or probe function must exist in BOTH libraries (the generator refuses otherwise).
- An example in a registry file may only use options the script accepts (the generator refuses otherwise).
- Examples: change tools/build-examples.py, then run it. It refuses unknown scripts and options.
- The image list: config/images.yaml is data that scripts change (upgrade-image, set-image-version). After it changed, run `python3 tools/build-images-doc.py` (CI checks IMAGES.md).
- A test must never change config/images.yaml: pass --image-list with a copy (run-image-upgrade-tests and the unit tests do).
- The tutorial and the quiz: change learn/content/*.yaml (the first option of a question is the right answer), then run `python3 tools/build-learn.py`.
  A new style class needs the styles compiled again: `--tailwind-dir DIR` (see learn/README.md). Then `node tests/learn/browser-test.js --record`
  and `python3 tools/build-test-results.py`.
- A command in learn/content never names a toolkit script, and a docker step always has a `podman:` version (the build refuses otherwise).
- After a change run `python3 tools/check-references.py --strict` and `python3 tools/check-links.py`.
- "Both shells agree" is not "correct". Read non-zero results; tests/parity/smoke.sh flags tool usage errors, but only you can tell whether "not found" is the right answer.
- Never commit output/, secrets/, certificates/*.key, backups/*.
