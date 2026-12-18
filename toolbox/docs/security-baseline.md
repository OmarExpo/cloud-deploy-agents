# Security baseline

## Identity
- No stored cloud keys. Pipelines use OIDC and short-lived credentials.
- The OIDC subject is an exact match. No wildcards.
- The plan identity reads. The deploy identity trusts only the approved GitHub environment.
- The deploy identity cannot create or change identities, roles or trust rules.
- The app has its own identity, with only what it needs to run.

## Change control
- Everything reaches `main` through a pull request with green checks.
- The approved plan file is the one applied. Its checksum is verified.
- Third-party actions are pinned to a commit SHA.

## App
- Runs as a non-root user. HTTPS only.
- Public access is intended here. There is no login and no data, so never add secrets or personal data.

## Data
- State and plan files are private, encrypted and versioned.
- Plans, logs and summaries in a public repository are public. Keep secrets out of Terraform.
