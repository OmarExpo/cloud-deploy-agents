#!/usr/bin/env python3
"""Guard hook. Agents get an allowlist; the main session gets a blocklist.

This is a seatbelt, not the security boundary. The boundary is in the cloud:
the deploy identity only trusts a job in the approved GitHub environment.
"""
import json
import re
import shlex
import sys

GH_READ = [
    r"gh run (view|list|watch)\b",
    r"gh pr (view|list|diff|checks)\b",
]
GIT_READ = [r"git (status|log|diff|show)\b"]
SMOKE = [r"bash toolbox/scripts/smoke\.sh https://\S+$"]

ALLOW = {
    "reader": GH_READ + GIT_READ + SMOKE,
    "deployer": GH_READ + GIT_READ + SMOKE + [
        r"bash toolbox/scripts/request\.sh (aws|azure) (deploy( [0-9a-f]{40})?|destroy)$",
    ],
}

# git can write files or run programs through these options
BAD_OPTIONS = ("--output", "--ext-diff", "--textconv", "--web")

BLOCK_MAIN = [
    (r"\b(terraform|tofu)\b.*\b(apply|destroy|import|taint|state\s+(rm|mv|push)|force-unlock)\b",
     "Terraform changes run only in the pipeline, after approval."),
    (r"pending_deployments|deployment_protection_rule",
     "Only the human approves deployments."),
    (r"\bgh\s+(workflow\s+run|run\s+rerun)\b|toolbox/scripts/request\.sh",
     "Use the deployer agent to request a deployment."),
    (r"\bgh\s+pr\s+merge\b|\bgit\s+push\b.*(\s|:)(main|master)\b|\bgit\s+push\b.*(--force|\s-f\b)",
     "Changes reach main through a pull request merged by the human."),
    (r"\bgit\s+push\s*$", "Name the branch: git push origin <branch>."),
    (r"\bsetup/\S+\.sh\b", "Setup scripts are run by the human."),
    (r"(^|[;&|(]\s*)(aws|az)\s", "Cloud commands are run by the human or the pipeline."),
]


def decide(event):
    """Return a reason to block, or None to leave it to the normal permission flow."""
    agent = event.get("agent_type") or "main"
    tool = event.get("tool_name", "")
    data = event.get("tool_input") or {}

    if tool != "Bash":
        return f"The {agent} agent cannot edit files." if agent in ALLOW else None

    command = (data.get("command") or "").strip()
    root = (event.get("cwd") or "").rstrip("/")
    if root:
        command = command.replace(root + "/", "")
    if agent in ALLOW:
        if re.search(r"[;&|<>`$\n\r\\(){}]", command):
            return "Run one plain command at a time, without pipes, redirects or variables."
        try:
            words = shlex.split(command)
        except ValueError:
            return "The command could not be parsed."
        if any(w.startswith(BAD_OPTIONS) or w in ("-w", "-O") for w in words):
            return "That option is not allowed here."
        if not any(re.match(rule, command) for rule in ALLOW[agent]):
            return f"Not on the {agent} agent's approved list. Report it instead of working around it."
        return None

    for rule, reason in BLOCK_MAIN:
        if re.search(rule, command):
            return reason
    return None


if __name__ == "__main__":
    try:
        reason = decide(json.load(sys.stdin))
    except Exception as error:  # fail closed
        reason = f"Guard could not read the request ({type(error).__name__})."
    if reason:
        print(reason, file=sys.stderr)
        sys.exit(2)
