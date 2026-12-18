# cloud-deploy-agents

A small app deployed to AWS and Azure with Terraform and GitHub Actions, using two AI agents and human approval.

- **reader** agent: reviews, failed pipelines, incidents. Read-only.
- **deployer** agent: requests deploys. Cannot approve them.
- **Playbooks** in `.claude/skills/`, linked to one shared `toolbox/`.
- **Keyless**: GitHub OIDC, with separate plan and deploy identities.

See [design](docs/DESIGN.md) and [setup](docs/WALKTHROUGH.md).
