# backups

The backup scripts (`scripts/39-backup`) write here by default: one new folder
per backup, named after what was saved and when, for example
`namespace-demo-20261228T180000Z`.

- Everything in this folder except this file is ignored by git.
- A backup holds manifests and checksums. Secret **values** are left out unless
  you ask for them, and then they are encrypted.
- Copy backups to a place outside the cluster and outside this computer.
- Check a backup with `validate-backup` before you need it.

See [docs/31-Backup-and-Restore.md](../docs/31-Backup-and-Restore.md).
