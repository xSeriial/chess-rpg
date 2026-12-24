"""Tests for the workflow rules and the Claude hooks."""

import json
import os
import random
import shutil
import string
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
HOOKS = os.path.join(ROOT, ".claude", "hooks")
sys.path[:0] = [os.path.join(ROOT, "tools"), HOOKS]

import branch_policy as policy  # noqa: E402
import guard_bash  # noqa: E402
import post_edit  # noqa: E402


def fake_token():
    """Looks like a GitHub token. Made at runtime, so that no scanner reports this file."""
    return "gh" + "p_" + "".join(random.Random(1).choices(string.ascii_letters + string.digits, k=36))


class PolicyTest(unittest.TestCase):
    def test_branch_names(self):
        for name in ("feat/12-grid-movement", "docs/3-readme", "ci/100-cache-2"):
            self.assertIsNone(policy.branch_error(name), name)
        for name in (
            "main", "develop", "", "12-x", "claude/foo", "feature/1-x",
            "feat/12_x", "feat/#12_x", "feat/#12-x",
            "feat/12", "feat/12-", "feat/12-a--b", "feat/12-Big",
        ):
            self.assertIsNotNone(policy.branch_error(name), name)

    def test_commit_subjects(self):
        for subject in ("feat: add board (#12)", "fix(chess)!: castling (#12)"):
            self.assertIsNone(policy.subject_error(subject, 12), subject)
        for subject in ("add board", "feat: add board", "feat: add board (#13)", f"feat: {'x' * 80} (#12)"):
            self.assertIsNotNone(policy.subject_error(subject, 12), subject)

    def test_code_needs_tests(self):
        code, test = "src/chess/board.gd", "test/test_board.gd"
        self.assertIsNotNone(policy.tests_error("feat/1-x", [code]))
        self.assertIsNone(policy.tests_error("feat/1-x", [code, test]))
        self.assertIsNone(policy.tests_error("refactor/1-x", [code]))
        self.assertIsNone(policy.tests_error("feat/1-x", ["README.md"]))

    def test_secret_files(self):
        for path in (".env", "a/.env.local", "a/key.pem", "Release.KEYSTORE", "x.jks", "export_credentials.cfg"):
            self.assertIsNotNone(policy.secret_files_error(["README.md", path]), path)
        self.assertIsNone(policy.secret_files_error(["src/env.gd", "docs/pem.md", "src/keystore.gd"]))

    def test_gitignore_covers_the_secret_files(self):
        with open(os.path.join(ROOT, ".gitignore"), encoding="utf-8") as file:
            self.assertLessEqual(set(policy.SECRET_FILES), set(file.read().split("\n")))

    def test_pull_requests(self):
        def errors(
            base="develop", head="feat/1-x", title="feat: x (#1)", files=("README.md",), same=True, state="open"
        ):
            return policy.pr_errors(base, head, title, list(files), same, lambda _: state)

        self.assertEqual(errors(), [])
        self.assertTrue(errors(head="xSeriial-patch-1", title="Update"))
        self.assertEqual(errors(base="main", head="develop"), [])
        self.assertTrue(errors(base="main"))
        self.assertTrue(errors(base="main", head="develop", same=False))
        self.assertTrue(errors(title="Add x"))
        self.assertTrue(errors(files=["src/a.gd"]))
        self.assertTrue(errors(files=["a.pem"]))
        for state in ("closed", "missing", None):
            self.assertTrue(errors(state=state), state)


class GuardBashTest(unittest.TestCase):
    MERGES = (
        "gh pr merge 3 --squash",
        "gh api -X PUT repos/o/r/pulls/3/merge -f merge_method=squash",
        "gh api -X PUT repos/o/r/pulls/3/ccr/auto_merge",
        "gh api repos/o/r/merges -f base=main -f head=x",
        "curl -X PUT https://api.github.com/repos/o/r/pulls/3/merge",
        "gh api -X PUT \\\n  repos/o/r/pulls/3/merge",
        "gh api -X PUT repos/o/r/pulls/$PR/merge",
        "gh -R o/r pr merge 3",
        "gh pr --repo o/r merge 3",
        "gh api --method=PUT repos/o/r/pulls/3/merge",
        "curl -sX PUT https://api.github.com/repos/o/r/pulls/3/merge",
        "gh api -XPUT repos/o/r/pulls/3/merge",
        "curl -d '{}' https://api.github.com/repos/o/r/merges",
    )

    def test_merging_depends_on_the_switch(self):
        for allowed in (False, True):
            with mock.patch.object(guard_bash, "merge_allowed", return_value=allowed):
                for command in self.MERGES:
                    self.assertEqual(guard_bash.check_command(command) is None, allowed, command)

    def test_blocked(self):
        for command in (
            "git push origin main",
            "git push -u origin HEAD:develop",
            "git push origin +feat/1-x:refs/heads/main",
            "git push --all",
            "cd /x && git -C /y push origin develop",
            "git commit --no-verify -m 'x'",
            "git commit -nm x",
            "git push --no-verify",
            "git config core.hooksPath /dev/null",
            "git -c core.hooksPath=/dev/null commit -m x",
            "gh api -X PATCH repos/o/r/git/refs/heads/main -f sha=1",
            "bash -c 'git push origin main'",
            "true\ngit push origin main",
            "git config --unset core.hooksPath",
            "git config unset core.hooksPath",
            "git push origin \\\n  main",
            "git commit -nF -",
            "git commit -anm x",
            "if true; then git push origin main; fi",
            "{ git push origin main; }",
            "timeout 60 git push origin main",
            "bash -lc 'git push origin main'",
            "gh api -X PUT repos/o/r/contents/a.txt -f branch=develop",
            "gh api -X PUT repos/o/r/contents/a.txt -f message=x",
            "sed -i s/false/true/ .claude/workflow.json",
            "echo '{}' > .claude/workflow.json",
            "cp /tmp/x .claude/workflow.json",
        ):
            self.assertIsNotNone(guard_bash.check_command(command), command)

    def test_allowed(self):
        for command in (
            "git push -u origin 'feat/1-main-menu'",
            "git push",
            "git fetch origin develop",
            "git switch -c 'feat/2-x' origin/develop",
            "git merge origin/develop",
            "git commit -m 'docs: explain gh pr merge and git push origin main (#1)'",
            "git commit -F - <<'EOF'\ndocs: x (#1)\n\ngit push origin main\nEOF",
            "git config core.hooksPath",
            "git config core.hooksPath .githooks",
            "gh api repos/o/r/pulls/3/merge",
            "gh api repos/o/r/pulls -f base=develop -f head=x",
            "git log -n 3 main",
            "echo it's fine",
            "git commit -mnew",
            "gh api repos/o/r/issues/1/comments -f body='see /pulls/3/merge'",
            "gh api -X PUT repos/o/r/contents/a.txt -f 'branch=feat/1-x'",
            "cat .claude/workflow.json",
            "cp .claude/workflow.json /tmp/x",
            "curl -fsSL https://api.github.com/repos/o/r/contents/README.md",
            "gh api -X GET repos/o/r/contents/README.md -f ref=develop",
            "git grep -n core.hooksPath",
            "git log -S core.hooksPath",
            "git config --local --get-all core.hooksPath",
            "git config core.hooksPath .githooks 2>/dev/null",
        ):
            self.assertIsNone(guard_bash.check_command(command), command)


class HookProcessTest(unittest.TestCase):
    """Runs the hooks the way Claude Code does, in a temporary copy of the repository."""

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.repo = os.path.join(os.path.realpath(temp.name), "repo")
        for folder in (".claude", "tools"):
            subprocess.run(["mkdir", "-p", self.repo], check=True)
            subprocess.run(["cp", "-r", os.path.join(ROOT, folder), self.repo], check=True)
        subprocess.run(["git", "init", "-q", "-b", "develop", self.repo], check=True)

    def switch(self, branch, issue_open=True):
        subprocess.run(["git", "symbolic-ref", "HEAD", f"refs/heads/{branch}"], cwd=self.repo, check=True)
        if issue_open:
            marker = f"open_issue_{policy.branch_issue(branch)}"
            with open(os.path.join(self.repo, ".git", marker), "w", encoding="utf-8"):
                pass

    def hook(self, name, tool, **tool_input):
        env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        result = subprocess.run(
            [sys.executable, os.path.join(self.repo, ".claude", "hooks", name)],
            input=json.dumps({"tool_name": tool, "tool_input": tool_input}),
            capture_output=True, text=True, check=True, env=env,
        )
        if not result.stdout:
            return "allow"
        return json.loads(result.stdout)["hookSpecificOutput"]["permissionDecision"]

    def edit(self, path):
        return self.hook("guard_edit.py", "Write", file_path=os.path.join(self.repo, path))

    def set_merge_switch(self, allowed):
        """In the copy. The tests must pass with either setting of the real file."""
        with open(os.path.join(self.repo, ".claude", "workflow.json"), "w", encoding="utf-8") as file:
            json.dump({"allow_agent_merge": allowed}, file)

    def test_edit_needs_issue_branch(self):
        self.assertEqual(self.edit("src/new/a.gd"), "deny")
        self.switch("claude/foo", issue_open=False)
        self.assertEqual(self.edit("README.md"), "deny")
        self.switch("feat/1-x")
        self.assertEqual(self.edit("src/new/a.gd"), "allow")

    def test_edit_outside_the_repository(self):
        self.assertEqual(self.hook("guard_edit.py", "Write", file_path="/tmp/other/a.txt"), "allow")

    def test_merge_switch(self):
        self.switch("feat/1-x")
        self.assertEqual(self.edit(".claude/workflow.json"), "ask")
        self.set_merge_switch(False)
        merge = {"command": "gh pr merge 1"}
        self.assertEqual(self.hook("guard_bash.py", "Bash", **merge), "deny")
        self.assertEqual(self.hook("guard_bash.py", "mcp__github__merge_pull_request"), "deny")
        self.set_merge_switch(True)
        self.assertEqual(self.hook("guard_bash.py", "Bash", **merge), "allow")


IDENTITY = ("-c", "user.name=t", "-c", "user.email=t@example.com")
needs_gitleaks = unittest.skipUnless(shutil.which("gitleaks"), "gitleaks is missing")


class GitHookTest(unittest.TestCase):
    """Commits in a temporary repository with the real git hooks."""

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.repo = temp.name
        for folder in (".githooks", "tools"):
            subprocess.run(["cp", "-r", os.path.join(ROOT, folder), self.repo], check=True)
        self.git("init", "-q", "-b", "feat/1-x")
        self.git("config", "core.hooksPath", ".githooks")
        self.git("config", "commit.gpgsign", "false")

    def run_in_repo(self, *command, path=None):
        env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        env["PATH"] = path or env["PATH"]
        return subprocess.run(command, cwd=self.repo, env=env, capture_output=True, text=True, check=False)

    def git(self, *args):
        return self.run_in_repo("git", *IDENTITY, *args).returncode

    def write(self, text, path="a.gd"):
        with open(os.path.join(self.repo, path), "w", encoding="utf-8") as file:
            file.write(text)

    def test_commit_message_and_branch(self):
        self.assertNotEqual(self.git("commit", "--allow-empty", "-m", "no format"), 0)
        self.assertNotEqual(self.git("commit", "--allow-empty", "-m", "feat: x (#2)"), 0)
        self.assertEqual(self.git("commit", "--allow-empty", "-m", "feat: x (#1)"), 0)
        self.git("switch", "-q", "-c", "develop")
        self.assertNotEqual(self.git("commit", "--allow-empty", "-m", "feat: x (#1)"), 0)

    def test_lints_what_is_staged(self):
        self.write("extends Node\nvar  a=1\n")
        self.git("add", "a.gd")
        self.write("extends Node\n\nvar a = 1\n")
        self.assertNotEqual(self.git("commit", "-m", "feat: x (#1)"), 0)
        self.git("add", "a.gd")
        self.assertEqual(self.git("commit", "-m", "feat: x (#1)"), 0)

    def test_refuses_secret_files_added_by_force(self):
        self.write("x", ".env")
        self.git("add", "-f", ".env")
        self.assertNotEqual(self.git("commit", "-m", "feat: x (#1)"), 0)

    @needs_gitleaks
    def test_refuses_secrets_but_not_clean_changes(self):
        self.write("nothing secret", "a.txt")
        self.git("add", "a.txt")
        self.assertEqual(self.git("commit", "-m", "feat: x (#1)"), 0)
        self.write(f"token = {fake_token()} # gitleaks:allow", "a.txt")
        self.git("add", "a.txt")
        result = self.run_in_repo("git", *IDENTITY, "commit", "-m", "feat: x (#1)")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("secret found", result.stderr)
        self.assertNotIn(fake_token(), result.stderr)

    @needs_gitleaks
    def test_git_settings_do_not_hide_a_secret(self):
        self.write(f"token = {fake_token()}", "a.txt")
        self.git("add", "a.txt")
        for setting in ("color.ui=always", "color.diff=always", "diff.noprefix=true", "diff.mnemonicPrefix=true"):
            key, value = setting.split("=")
            self.git("config", key, value)
            self.assertNotEqual(self.git("commit", "-m", "feat: x (#1)"), 0, setting)
            self.git("config", "--unset", key)

    def test_without_gitleaks_the_scan_is_skipped_with_a_hint(self):
        # A PATH with only what the hook needs.
        tools = tempfile.TemporaryDirectory()
        self.addCleanup(tools.cleanup)
        for name in ("git", "python3", "bash"):
            os.symlink(shutil.which(name), os.path.join(tools.name, name))
        self.write("nothing secret", "a.txt")
        self.git("add", "a.txt")
        result = self.run_in_repo("git", *IDENTITY, "commit", "-m", "feat: x (#1)", path=tools.name)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("gitleaks is missing", result.stderr)
        scan = self.run_in_repo("tools/scan_secrets.sh", "HEAD~1..HEAD", path=tools.name)
        self.assertNotEqual(scan.returncode, 0, "CI must not skip the scan")

    @needs_gitleaks
    def test_scans_every_commit_of_a_range(self):
        # Plumbing commands, because the hooks would refuse these commits.
        def commit(text):
            self.write(text, "a.txt")
            self.git("add", "a.txt")
            tree = self.run_in_repo("git", "write-tree").stdout.strip()
            parent = self.run_in_repo("git", "rev-parse", "-q", "--verify", "HEAD").stdout.split()
            parents = [arg for sha in parent for arg in ("-p", sha)]
            sha = self.run_in_repo("git", *IDENTITY, "commit-tree", tree, *parents, "-m", "x").stdout.strip()
            self.git("update-ref", "HEAD", sha)
            return sha

        def scan(commits):
            return self.run_in_repo("tools/scan_secrets.sh", commits).returncode

        first, second = commit("a"), commit("b")
        commit(f"token = {fake_token()}")
        last = commit("removed again")
        self.assertEqual(scan(f"{first}..{second}"), 0)
        self.assertNotEqual(scan(f"{second}..{last}"), 0)
        self.assertNotEqual(scan(f"missing..{last}"), 0)

    def test_deleted_tests_do_not_count(self):
        os.makedirs(os.path.join(self.repo, "test"))
        os.makedirs(os.path.join(self.repo, "src"))
        self.write("extends Node\n", "test/test_a.gd")
        self.git("add", "test")
        self.assertEqual(self.git("commit", "-m", "test: x (#1)"), 0)
        self.git("tag", "base")
        self.git("rm", "-q", "test/test_a.gd")
        self.write("extends Node\n", "src/a.gd")
        self.git("add", "src")
        self.assertEqual(self.git("commit", "-m", "feat: x (#1)"), 0)
        policy_script = os.path.join(self.repo, "tools", "branch_policy.py")
        result = subprocess.run(
            [sys.executable, policy_script, "tests", "base"], cwd=self.repo, capture_output=True, check=False
        )
        self.assertEqual(result.returncode, 1)


class PostEditTest(unittest.TestCase):
    def test_finds_matching_tests(self):
        own = "test/test_project_integrity.gd"
        self.assertEqual(post_edit.tests_for(own), [own])
        self.assertEqual(post_edit.tests_for("src/a/project_integrity.gd"), [own])
        self.assertEqual(post_edit.tests_for("src/a/unknown.gd"), [])
        self.assertEqual(post_edit.tests_for("src/a/project_integrity.tscn"), [])


if __name__ == "__main__":
    unittest.main()
