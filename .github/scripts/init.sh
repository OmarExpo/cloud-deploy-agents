#!/usr/bin/env bash
# Connect Terraform to the private state of the chosen cloud.
set -euo pipefail
if [[ "$CLOUD" == aws ]]; then
  : "${TF_VAR_region:?}"
  terraform -chdir="$STACK" init -backend-config="bucket=$STATE_BUCKET" -backend-config="region=$TF_VAR_region"
else
  terraform -chdir="$STACK" init -backend-config="storage_account_name=$STATE_ACCOUNT"
fi
