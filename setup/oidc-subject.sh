#!/usr/bin/env bash
# Print the subject prefix GitHub puts in OIDC tokens for this repository.
# Repositories created after 15 July 2026 include numeric IDs. Renamed, moved or
# opted-in repositories do too: pass "immutable" for those.
set -euo pipefail
gh api "repos/$(gh repo view --json nameWithOwner -q .nameWithOwner)" |
  python3 -c '
import json, sys
r = json.load(sys.stdin)
new = r["created_at"] >= "2026-07-16" or "immutable" in sys.argv
owner, repo = r["owner"], r
print("repo:%s@%s/%s@%s" % (owner["login"], owner["id"], repo["name"], repo["id"]) if new
      else "repo:%s/%s" % (owner["login"], repo["name"]))
' "$@"
