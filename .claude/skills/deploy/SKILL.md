---
name: deploy
description: Request a deployment of the current main branch to AWS or Azure. A human approves it.
---
# Deploy

**Input:** the cloud (`aws` or `azure`). The human must name it.

## Toolbox rules
- Request with this script only: `toolbox/scripts/request.sh`
- Test with this script: `toolbox/scripts/smoke.sh`
- Start the message from this template: `toolbox/templates/change-request.md`

## Steps
1. Check that the last `ci` run on main passed: `gh run list --workflow ci.yml --branch main`
2. `bash toolbox/scripts/request.sh <cloud> deploy`
3. When the plan job is done, read the plan summary: `gh run view <id> --log`
4. Send the filled template to the human and stop.
5. After the human says it is approved, read the result and run the smoke test on the URL.

## Stop if
- CI on main is not green.
- The plan deletes or replaces anything.
- The run is waiting for approval. That step belongs to the human.

**Output:** run link, plan summary, and after approval the smoke test result.
