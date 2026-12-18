import json
import pathlib
import subprocess
import sys
import unittest

GUARD = pathlib.Path(__file__).parents[1] / ".claude/hooks/guard.py"
SHA = "a" * 40


def blocked(agent, command=None, tool="Bash", raw=None):
    event = {"tool_name": tool, "tool_input": {"command": command} if command else {"file_path": "x"}}
    if agent != "main":
        event["agent_type"] = agent
    result = subprocess.run([sys.executable, str(GUARD)], input=raw or json.dumps(event), capture_output=True, text=True)
    return result.returncode == 2


class GuardTest(unittest.TestCase):
    def check(self, agent, allowed, denied):
        for command in allowed:
            with self.subTest(agent=agent, allow=command):
                self.assertFalse(blocked(agent, command))
        for command in denied:
            with self.subTest(agent=agent, deny=command):
                self.assertTrue(blocked(agent, command))

    def test_reader(self):
        self.check("reader", [
            "gh pr diff 12", "gh run view 99 --log-failed", "git log --oneline -5",
            "bash toolbox/scripts/smoke.sh https://example.com",
        ], [
            f"bash toolbox/scripts/request.sh aws deploy {SHA}", "terraform plan", "rm -rf infra",
            "git status; rm -rf infra", "git log > file", "git log --output=file", "git diff --ext-diff",
            "gh api repos/x/y/actions/runs/1/pending_deployments -X POST", "git log $(id)", "git status\nrm x",
            "gh run rerun 99", "gh pr merge 1",
        ])

    def test_deployer(self):
        self.check("deployer", [
            "bash toolbox/scripts/request.sh aws deploy", "bash toolbox/scripts/request.sh azure destroy",
            f"bash toolbox/scripts/request.sh azure deploy {SHA}", "gh run watch 99",
        ], [
            "gh workflow run deploy.yml", "gh api repos/x/y/actions/runs/1/pending_deployments -X POST",
            "bash toolbox/scripts/request.sh gcp deploy", "bash toolbox/scripts/request.sh aws deploy main",
            "terraform apply", "aws s3 ls", "gh variable set X",
        ])

    def test_main(self):
        self.check("main", [
            "terraform fmt -recursive infra", "terraform -chdir=infra/aws/app validate",
            "git push origin feature/x", "gh pr create --fill", "bash toolbox/scripts/check.sh", "ls app",
        ], [
            "terraform -chdir=infra/aws/app apply", "cd infra && tofu destroy", "gh workflow run deploy.yml",
            "bash toolbox/scripts/request.sh aws deploy", "git push origin main", "git push origin HEAD:main", "git push",
            "git push --force origin x", "gh pr merge 3", "aws lambda list-functions", "ls && az group list",
            "gh api -X POST repos/x/y/actions/runs/1/pending_deployments", "bash setup/github.sh aws",
        ])

    def test_agents_cannot_edit(self):
        self.assertTrue(blocked("reader", tool="Edit"))
        self.assertTrue(blocked("deployer", tool="Write"))
        self.assertFalse(blocked("main", tool="Edit"))

    def test_fails_closed(self):
        self.assertTrue(blocked("main", raw="not json"))


if __name__ == "__main__":
    unittest.main()
