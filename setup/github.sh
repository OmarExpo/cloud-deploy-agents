#!/usr/bin/env bash
# Run by a human after the bootstrap stack. Copies its outputs to GitHub and creates the approval gate.
# usage: setup/github.sh aws|azure
set -euo pipefail
cloud="${1:-}"
[[ "$cloud" =~ ^(aws|azure)$ ]] || { echo "usage: setup/github.sh aws|azure" >&2; exit 2; }
repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
me="$(gh api user --jq .id)"

[[ "$(gh repo view --json visibility -q .visibility)" == PUBLIC ]] || {
  echo "The repository must be public: on Free, Pro and Team plans, required reviewers do not work in private repositories." >&2
  exit 1
}

terraform -chdir="infra/$cloud/bootstrap" output -json |
  python3 -c 'import json,sys; [print(k, v["value"], sep="\t") for k, v in json.load(sys.stdin).items()]' |
  while IFS=$'\t' read -r name value; do
    gh variable set "$name" --body "$value" </dev/null
  done

# You are the reviewer, and only main can deploy.
gh api -X PUT "repos/$repo/environments/$cloud-prod" --input - >/dev/null <<JSON
{"reviewers": [{"type": "User", "id": $me}],
 "prevent_self_review": false,
 "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
policies="repos/$repo/environments/$cloud-prod/deployment-branch-policies"
if [[ " $(gh api "$policies" --jq '[.branch_policies[].name] | join(" ")') " != *" main "* ]]; then
  gh api -X POST "$policies" -f name=main >/dev/null
fi

# main changes only through a pull request with green checks.
gh api -X PUT "repos/$repo/branches/main/protection" --input - >/dev/null <<'JSON'
{"required_status_checks": {"strict": true, "contexts": ["checks"]},
 "enforce_admins": true,
 "required_pull_request_reviews": {"required_approving_review_count": 0},
 "restrictions": null}
JSON
echo "Done: variables, $cloud-prod approval gate and main branch protection."
