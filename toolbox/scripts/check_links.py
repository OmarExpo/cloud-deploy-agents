#!/usr/bin/env python3
"""Every toolbox link in a playbook must exist, and every toolbox item must be used somewhere."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]


def check(root):
    problems, used = [], set()
    for skill in sorted(root.glob(".claude/skills/*/SKILL.md")):
        links = set(re.findall(r"toolbox/[\w./-]*\w", skill.read_text()))
        if not links:
            problems.append(f"{skill.parent.name}: links to no toolbox item")
        problems += [f"{skill.parent.name}: missing {link}" for link in sorted(links) if not (root / link).is_file()]
        used |= links
    for other in [*root.glob(".github/workflows/*.yml"), *root.glob("toolbox/scripts/*"), root / "CLAUDE.md"]:
        if other.is_file():
            text = other.read_text()
            used |= {str(p.relative_to(root)) for p in root.glob("toolbox/*/*") if p != other and p.name in text}
    for item in sorted(root.glob("toolbox/*/*")):
        name = str(item.relative_to(root))
        if item.is_file() and name not in used:
            problems.append(f"unused item: {name}")
    return problems


if __name__ == "__main__":
    found = check(ROOT)
    print("\n".join(found) or "Toolbox links OK")
    sys.exit(bool(found))
