---
name: rollback
description: Request a rollback of the app to an earlier image on AWS or Azure. A human approves it.
---
# Rollback

**Input:** the cloud, and the commit SHA of the last good version.

## Toolbox rules
- Follow this document: `toolbox/docs/rollback.md`
- Request with this script only: `toolbox/scripts/request.sh`
- Start the message from this template: `toolbox/templates/change-request.md`

## Steps
1. Find the last good deploy: `gh run list --workflow deploy.yml --status success`
2. `bash toolbox/scripts/request.sh <cloud> deploy <full-commit-sha>`
3. Confirm the plan changes only the image and version.
4. Send the filled template to the human and stop.

## Stop if
- The plan changes anything besides the image and version.
- The human has not confirmed the target SHA.

**Output:** run link, old and new version, and after approval the smoke test result.
