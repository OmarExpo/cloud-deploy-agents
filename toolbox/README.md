# Toolbox

Each item is stored once here. Playbooks in `.claude/skills/` link to it as a rule.

| Folder | What | Rule |
|---|---|---|
| `files/` | Approved settings | Use the approved file |
| `scripts/` | Approved actions | Run the approved script |
| `templates/` | Report formats | Start from the template |
| `docs/` | Standards and guides | Follow the document |

`scripts/check_links.py` fails CI if a playbook links to something that is missing, or if an item is never used.
