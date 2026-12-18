#!/usr/bin/env python3
"""Turn `terraform show -json` into a short table, and enforce toolbox/files/limits.json.

usage: terraform show -json tfplan | plan_summary.py aws|azure deploy|destroy
"""
import json
import pathlib
import sys

LIMITS = pathlib.Path(__file__).parent.parent / "files" / "limits.json"
NAMES = {
    ("create",): "create",
    ("update",): "update",
    ("delete",): "DELETE",
    ("delete", "create"): "REPLACE",
    ("create", "delete"): "REPLACE",
}


def summarise(plan, cloud, action, limits):
    rows, problems, deletes = [], [], 0
    allowed = set(limits[cloud]["allowed_types"])
    for change in plan.get("resource_changes", []):
        actions = tuple(change["change"]["actions"])
        if change.get("mode") == "data" or actions in (("no-op",), ("read",)):
            continue
        name = NAMES.get(actions, "/".join(actions))
        rows.append(f"| {name} | `{change['address']}` |")
        deletes += "delete" in actions
        if change["type"] not in allowed:
            problems.append(f"`{change['type']}` is not an approved resource type for {cloud}.")
        if action == "destroy" and actions != ("delete",):
            problems.append(f"`{change['address']}` is not a delete, but this is a teardown.")
    if action == "deploy" and deletes > limits["max_deletes_without_destroy"]:
        problems.append(f"The plan deletes or replaces {deletes} resource(s). Limit: {limits['max_deletes_without_destroy']}.")

    text = [f"### {cloud} {action} plan", ""]
    text += ["| Change | Resource |", "|---|---|", *rows] if rows else ["No changes."]
    if problems:
        text += ["", "**Blocked**", "", *[f"- {p}" for p in dict.fromkeys(problems)]]
    return "\n".join(text), bool(problems)


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("aws", "azure") or sys.argv[2] not in ("deploy", "destroy"):
        sys.exit(__doc__)
    report, blocked = summarise(json.load(sys.stdin), sys.argv[1], sys.argv[2], json.loads(LIMITS.read_text()))
    print(report)
    sys.exit(1 if blocked else 0)
