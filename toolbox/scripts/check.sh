#!/usr/bin/env bash
# Run the same checks as CI. Needs python3 and terraform.
set -euo pipefail
cd "$(dirname "$0")/../.."

python3 toolbox/scripts/check_links.py
python3 -m unittest discover -s tests
terraform fmt -check -recursive infra
for stack in infra/*/*/; do
  echo "== $stack"
  terraform -chdir="$stack" init -backend=false -input=false >/dev/null
  terraform -chdir="$stack" validate
done
