import json
import pathlib
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).parents[1]
sys.path.insert(0, str(ROOT / "toolbox/scripts"))
import check_links  # noqa: E402
import plan_summary  # noqa: E402

LIMITS = json.loads((ROOT / "toolbox/files/limits.json").read_text())


def plan(*changes):
    return {"resource_changes": [
        {"address": f"{kind}.x", "type": kind, "mode": "managed", "change": {"actions": actions}} for kind, actions in changes
    ]}


class PlanTest(unittest.TestCase):
    def blocked(self, changes, cloud="aws", action="deploy"):
        return plan_summary.summarise(plan(*changes), cloud, action, LIMITS)[1]

    def test_create_and_update_pass(self):
        self.assertFalse(self.blocked([("aws_lambda_function", ["create"]), ("aws_apigatewayv2_api", ["update"])]))

    def test_delete_or_replace_is_blocked_on_deploy(self):
        self.assertTrue(self.blocked([("aws_lambda_function", ["delete"])]))
        self.assertTrue(self.blocked([("azurerm_container_app", ["delete", "create"])], cloud="azure"))

    def test_teardown_allows_only_deletes(self):
        self.assertFalse(self.blocked([("aws_lambda_function", ["delete"])], action="destroy"))
        self.assertTrue(self.blocked([("aws_lambda_function", ["create"])], action="destroy"))

    def test_unapproved_type_is_blocked(self):
        self.assertTrue(self.blocked([("aws_iam_role", ["create"])]))

    def test_every_app_resource_is_approved(self):
        import re
        for cloud in ("aws", "azure"):
            code = (ROOT / f"infra/{cloud}/app/main.tf").read_text()
            used = set(re.findall(r'^resource "(\w+)"', code, re.M))
            self.assertEqual(used, set(LIMITS[cloud]["allowed_types"]))


class LinkTest(unittest.TestCase):
    def test_repo_is_clean(self):
        self.assertEqual(check_links.check(ROOT), [])

    def test_missing_link_is_found(self):
        with tempfile.TemporaryDirectory() as d:
            skill = pathlib.Path(d, ".claude/skills/x/SKILL.md")
            skill.parent.mkdir(parents=True)
            skill.write_text("Use `toolbox/docs/nope.md`")
            self.assertIn("x: missing toolbox/docs/nope.md", check_links.check(pathlib.Path(d)))


if __name__ == "__main__":
    unittest.main()
