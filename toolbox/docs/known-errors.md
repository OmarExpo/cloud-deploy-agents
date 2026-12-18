# Known errors

| Error | Likely cause | Check |
|---|---|---|
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | The role trusts a different subject than GitHub sends | Compare the role trust with `setup/oidc-subject.sh`. Repositories created after 15 July 2026 include numeric IDs |
| `AADSTS700213` (no matching federated identity) | The same, on Azure | Azure prints the subject it received |
| `Saved plan is stale` | State changed after the plan was made | Start a new run; do not reuse the plan |
| `The image manifest ... media type ... is not supported` (Lambda) | The image was built with attestations | Keep `--provenance=false` in the build |
| `Error acquiring the state lock` | Another run is active, or one was cancelled | Check for a running deploy before a human unlocks it |
| `AuthorizationFailed` right after bootstrap | Azure role assignments need a few minutes | Wait, then run again |
| Version not found | Rollback SHA has no image in the registry | Pick a SHA from a successful deploy |
