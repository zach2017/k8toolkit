# Helm values for third-party components

One file per component, named after the component key in `config/versions.yaml`.
The install scripts pass them to Helm in this order (later wins):

1. `config/values/<component>.yaml` - settings for every platform
2. `config/values/<component>.<PLATFORM>.yaml` - additions for one platform
   (`kind`, `docker-desktop`, `aks`, `generic`, `onprem`, `airgap`)
3. files you pass with `--values`, then `--set` arguments (explicit arguments always win)

Rules followed in these files:

* only value names that exist in the pinned chart version (checked against
  the chart's own `values.yaml`; see `VERSION-MATRIX.md`);
* no passwords, tokens or keys - secrets are created by the `create-*-secret`
  scripts and referenced by name;
* small resource requests suitable for a laptop; raise them for real use.
