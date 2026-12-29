# certificates

The certificate scripts (`scripts/23-mtls`, `scripts/38-certificates`) write
the demonstration certificate authority and certificates here, for example
`./certificates/java-mtls/`.

- **Private keys are created here and must stay here.** Everything in this
  folder except this file is ignored by git. The toolkit ships no key.
- Key files are written with private permissions.
- The demonstration certificate authority is for learning only. For real use,
  take certificates from your organisation's authority or from cert-manager.

See [docs/30-Certificate-Management.md](../docs/30-Certificate-Management.md).
