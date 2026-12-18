#!/usr/bin/env bash
# Request a deploy or teardown. This only starts the pipeline; a human approves it.
# usage: request.sh aws|azure deploy [full-commit-sha] | destroy
set -euo pipefail

cloud="${1:-}" action="${2:-}" version="${3:-}"
[[ "$cloud" =~ ^(aws|azure)$ ]] || { echo "cloud must be aws or azure" >&2; exit 2; }
[[ "$action" =~ ^(deploy|destroy)$ ]] || { echo "action must be deploy or destroy" >&2; exit 2; }
[[ -z "$version" || "$version" =~ ^[0-9a-f]{40}$ ]] || { echo "version must be a full commit SHA" >&2; exit 2; }
[[ "$action" == deploy || -z "$version" ]] || { echo "destroy takes no version" >&2; exit 2; }

gh workflow run deploy.yml --ref main -f "cloud=$cloud" -f "action=$action" -f "version=$version"
echo "Requested: $action on $cloud ${version:+(version $version)}"
echo "Find the run: gh run list --workflow deploy.yml --limit 1"
