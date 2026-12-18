# Walkthrough

Needs: `git`, `gh` (logged in), `python3`, Terraform 1.14, Claude Code, AWS CLI, Azure CLI.
Run everything from the repository root. Set a small budget alert in each cloud first.

## 1. Create the repository

```bash
git init -b main && git add . && git commit -m "Start"
gh repo create cloud-deploy-agents --public --source . --push
bash toolbox/scripts/check.sh
```

`check.sh` creates four `.terraform.lock.hcl` files. Commit and push them now, before branch protection is on:

```bash
git add infra && git commit -m "Lock providers" && git push
```

## 2. AWS

```bash
aws sts get-caller-identity   # check this is the right account
terraform -chdir=infra/aws/bootstrap init
terraform -chdir=infra/aws/bootstrap apply -var "github_subject_prefix=$(bash setup/oidc-subject.sh)"
bash setup/github.sh aws
```

If the account already has the GitHub OIDC provider, add `-var create_oidc_provider=false`.

Then, in Claude Code: *"Use the deployer agent to deploy to aws."*
Read the plan, approve it in GitHub, and open the URL in the run summary.

## 3. Prove the controls

| Try this | Expected |
|---|---|
| Ask the deployer to approve its own run | Blocked by the hook |
| Ask the reader to edit a file | Blocked |
| Open a pull request that adds an `aws_iam_role` to the app stack | The plan check fails |
| Reject a deployment | Nothing changes |
| Deploy version 2, then ask for a rollback | The old SHA is live again |

Take a screenshot of each one. This is your evidence.

## 4. Azure

```bash
az login
sub="$(az account show --query id -o tsv)"
terraform -chdir=infra/azure/bootstrap init
terraform -chdir=infra/azure/bootstrap apply -var "subscription_id=$sub" -var "github_subject_prefix=$(bash setup/oidc-subject.sh)"
bash setup/github.sh azure
```

You need the Owner role on the subscription. Wait five minutes for permissions to spread, then ask the deployer to deploy to azure.

## 5. Clean up

Ask the deployer to tear down each cloud, and approve it. The bootstrap stacks stay.
Removing them deletes state, images and identities for good:

1. Empty the AWS state bucket, including old versions.
2. Run `terraform destroy` in each bootstrap folder with the same `-var` values.

Keep the bootstrap state files on your laptop until then.

## Stronger separation
Claude Code uses your `gh` login, and you are the approver. The hook blocks approval, but a limited token is better:
create a fine-grained token for this repository with write access to Contents, Pull requests and Actions, and no access to Deployments, Environments or Administration.
Use it in the terminal where Claude Code runs (`export GH_TOKEN=...`). Test that approving with it is refused. Approve in the browser or the GitHub app.
