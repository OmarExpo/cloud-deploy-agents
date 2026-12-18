---
name: incident
description: Investigate an unhealthy app on AWS or Azure using read-only evidence, and propose a fix.
---
# Incident

**Input:** the cloud, the app URL, and what the user noticed.

## Toolbox rules
- Test the app with this script: `toolbox/scripts/smoke.sh`
- Decide between fix and rollback with this document: `toolbox/docs/rollback.md`
- Start the report from this template: `toolbox/templates/finding.md`

## Steps
1. `bash toolbox/scripts/smoke.sh <url>`
2. List recent deploys: `gh run list --workflow deploy.yml`
3. Compare the start of the problem with the last deploy.
4. Form one hypothesis. Look for evidence against it before you report it.

## Checks
- Times are in UTC.
- Facts and hypothesis are separate.

## Stop if
- Evidence needs cloud logs you cannot read. Give the human the exact query to run.

**Output:** the filled template, with "fix forward" or "roll back" as the recommendation.
