# Rollback guide

**Roll back** when users are affected and the problem started with the last deploy.
**Fix forward** when the cause is clear, the fix is small, or the problem is older than the deploy.

Rollback means deploying an earlier image, named by its full commit SHA. The infrastructure code stays at `main`.

- The image must still be in the registry. AWS keeps the last 10; Azure keeps all until you delete them.
- If the bad change was in Terraform, revert the pull request and deploy again instead.
- After a rollback, run the smoke test with the expected version and write down the cause.
