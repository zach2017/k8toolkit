# output

Files the scripts create while they work:

| Folder | Written by | Content |
|---|---|---|
| `inventory/` | install and demonstration scripts | What each demonstration created, per cluster context. `cleanup-demo` works from this list. |
| `state/` | the `run-*-demo` scripts | Which steps are done, so that `--resume` can continue. |
| `test-results/` | the `run-*-tests` scripts | One row per test, and the full output of every test. |
| `airgap/` | `rewrite-image-references` | The image table and settings for an internal registry. |

Everything in this folder except this file is ignored by git and can be
deleted at any time. Deleting `inventory/` means `cleanup-demo` no longer
knows what a demonstration created.
