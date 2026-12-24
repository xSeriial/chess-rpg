"""Tests for the CI state that decides whether loop-tasks may merge."""

import contextlib
import io
import os
import subprocess
import sys
import unittest
from unittest import mock

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))

import ci_status  # noqa: E402
from ci_status import REQUIRED, ci_state  # noqa: E402


def runs(**changes):
    """All required checks passed, except for the changes. None leaves a check out."""
    conclusions = {**dict.fromkeys(REQUIRED, "success"), **changes}
    return [
        run(index, name, conclusion)
        for index, (name, conclusion) in enumerate(conclusions.items(), start=1) if conclusion
    ]


def run(number, name, conclusion):
    is_running = conclusion == "running"
    return {
        "id": number, "name": name,
        "status": "in_progress" if is_running else "completed",
        "conclusion": None if is_running else conclusion,
    }


class CiStatusTest(unittest.TestCase):
    def test_passes_when_every_check_passed(self):
        self.assertEqual(ci_state(runs()), ("passed", []))

    def test_the_skipped_publish_job_is_fine(self):
        self.assertEqual(ci_state(runs(publish="skipped")), ("passed", []))

    def test_is_running_before_all_checks_exist(self):
        self.assertEqual(ci_state([]), ("running", []))
        for name in REQUIRED:
            self.assertEqual(ci_state(runs(**{name: None})), ("running", []), name)

    def test_is_running_until_the_last_check_is_done(self):
        self.assertEqual(ci_state(runs(test="running", lint="failure")), ("running", []))

    def test_names_the_failed_checks(self):
        self.assertEqual(ci_state(runs(test="failure", lint="cancelled")), ("failed", ["lint", "test"]))
        self.assertEqual(ci_state(runs(other="timed_out")), ("failed", ["other"]))

    def test_a_required_check_must_not_be_skipped(self):
        self.assertEqual(ci_state(runs(test="skipped")), ("failed", ["test"]))

    def test_the_newest_run_of_a_check_counts(self):
        again = [run(99, "policy", "success"), *runs(policy="failure")]
        self.assertEqual(ci_state(again), ("passed", []))
        again = [run(99, "policy", "failure"), *runs()]
        self.assertEqual(ci_state(again), ("failed", ["policy"]))

    def test_the_required_checks_are_jobs_in_ci(self):
        with open(os.path.join(ROOT, ".github", "workflows", "ci.yml"), encoding="utf-8") as file:
            workflow = file.read()
        for name in REQUIRED:
            self.assertIn(f"\n  {name}:\n", workflow)

    def call(self, checks=None, error=None):
        """Runs the tool against a fake GitHub. Returns the exit code and the output."""
        answers = [{"head": {"sha": "abc"}}, {"check_runs": checks}]
        output = io.StringIO()
        with mock.patch.object(ci_status, "api", side_effect=error or answers), \
                contextlib.redirect_stdout(output), contextlib.redirect_stderr(io.StringIO()):
            return ci_status.main(["ci_status.py", "3"]), output.getvalue().strip()

    def test_prints_the_state_and_the_tested_commit(self):
        self.assertEqual(self.call(runs()), (0, "passed abc"))
        self.assertEqual(self.call(runs(test="failure")), (1, "failed: test"))
        self.assertEqual(self.call([]), (2, "running"))

    def test_errors_never_count_as_passed(self):
        failed = subprocess.CalledProcessError(1, "gh", stderr="gh: Bad Gateway (HTTP 502)")
        for error in (failed, subprocess.TimeoutExpired("gh", 30), OSError(), ValueError()):
            self.assertEqual(self.call(error=error)[0], 2, error)

    def test_a_missing_pull_request_ends_at_once(self):
        missing = subprocess.CalledProcessError(1, "gh", stderr="gh: Not Found (HTTP 404)")
        self.assertEqual(self.call(error=missing), (64, ""))


if __name__ == "__main__":
    unittest.main()
