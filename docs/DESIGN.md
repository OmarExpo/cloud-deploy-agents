# Design

## Problem
Let AI do the slow parts of cloud delivery (reading, checking, preparing) without giving it the power to change production.

## The system

```mermaid
flowchart LR
  H[Human] -->|asks| M[Main session]
  M --> R[reader agent]
  M --> D[deployer agent]
  R --> P[Playbooks]
  D --> P
  P -->|rules| T[Toolbox]
  M -->|pull request| G[GitHub main]
  D -->|requests| W[deploy workflow]
  W --> PL[plan<br/>read-only identity]
  PL --> A{Human approval}
  A --> AP[apply<br/>deploy identity]
  AP --> AWS[AWS<br/>API Gateway + Lambda]
  AP --> AZ[Azure<br/>Container Apps]
```

## Who can do what

| Actor | Can | Cannot |
|---|---|---|
| reader | Read code, plans and logs | Edit files, start runs |
| deployer | Start the deploy workflow | Approve it, use cloud credentials |
| plan identity | Read the app and state, save a plan | Change the app |
| deploy identity | Change the app | Run without approval, create identities or roles |
| human | Merge and approve | - |

## Three layers of control
1. **Playbook**: tells the agent what to do. It can be misread.
2. **Hook**: blocks commands outside the agent's list. It is local and can be bypassed by a determined user.
3. **Cloud trust**: the deploy identity accepts only a job in the approved GitHub environment. This is the real boundary.

## Decisions

| Decision | Why | Cost of it |
|---|---|---|
| One image for both clouds | Same artifact, fair comparison | A small adapter file in the image |
| Lambda and Container Apps | Scale to zero | Cold starts |
| Agents split by risk, not by cloud | Two permission sets to reason about | Playbooks must name the cloud |
| Apply the saved plan, with a checksum | What you approve is what runs | A stale plan means a new run |
| Bootstrap run by a human | The pipeline cannot widen its own rights | One manual step; its state stays on your laptop |
| Public repository | Required reviewers need it on Free, Pro and Team plans | Logs and plan summaries are public |

## What can go wrong

| Failure | What happens |
|---|---|
| The agent asks for the wrong thing | You see the plan and reject it |
| A plan deletes or replaces a resource | The plan job fails before approval |
| Text in a log tries to instruct the agent | The agent has no rights to misuse |
| A bad version is released | Smoke test fails; redeploy an earlier SHA |
| Someone changes the saved plan | The checksum fails |

## Not production yet
No custom domain, login, alert receiver or second environment. Solo approval means one person both asks and approves.
