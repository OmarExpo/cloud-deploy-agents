---
name: pipeline-fix
description: Find why a GitHub Actions run failed and suggest the smallest fix.
---
# Pipeline fix

**Input:** a run id or a pull request number.

## Toolbox rules
- Look up known failures first in this document: `toolbox/docs/known-errors.md`
- Start the report from this template: `toolbox/templates/finding.md`

## Steps
1. `gh run view <id> --log-failed`
2. Find the first real error, not the last line.
3. Match it with the known errors. If there is no match, read the workflow and the code it ran.
4. Suggest the smallest change that fixes the cause.

## Checks
- Quote the exact error line.
- Say how the human can confirm the fix.

## Stop if
- The fix would widen permissions, skip a check or remove the approval. Report it as a decision for the human.

**Output:** the filled template.
