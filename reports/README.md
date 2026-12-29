# reports

A place for the reports you save, for example:

```bash
./scripts/44-reporting/generate-full-platform-report.sh --namespace demo --output html --output-file ./reports/platform.html
./scripts/42-testing/generate-test-report.sh --details --output markdown --output-file ./reports/test-report.md
```

Reports never contain Secret values or tokens, but they name workloads, hosts
and images. Treat them as internal. Everything in this folder except this file
is ignored by git.
