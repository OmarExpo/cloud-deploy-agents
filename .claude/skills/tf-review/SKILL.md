---
name: tf-review
description: Review Terraform code or a plan for security, cost and rollback risk before merge or deploy.
---
# Terraform review

**Input:** a pull request number, a run id, or a path under `infra/`.

## Toolbox rules
- Judge against this document: `toolbox/docs/security-baseline.md`
- Use these approved limits: `toolbox/files/limits.json`
- Start the report from this template: `toolbox/templates/review.md`

## Steps
1. Read the change: `gh pr diff <number>`, or the files under `infra/`.
2. Read the plan summary in the run: `gh run view <id> --log`.
3. Compare with the baseline and the limits. Note every create, replace and delete.
4. Ask: who can reach it, what can it access, what does it cost when idle, how is it undone?

## Checks
- Every finding has a file and line, or a plan resource address.
- Anything you could not see is listed under "Not checked".

## Stop if
- There is no plan to read. Review the code only, and say so.
- The plan deletes or replaces something the request did not mention. Report it first.

**Output:** the filled template, with one verdict: approve, change, or block.
