"""Tests for choosing the next issue."""

import os
import sys
import unittest

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))

from next_issue import next_issue  # noqa: E402


def issue(number, *labels, author="OWNER", **extra):
    return {
        "number": number, "author_association": author,
        "labels": [{"name": label} for label in labels], **extra,
    }


class NextIssueTest(unittest.TestCase):
    def pick(self, *issues):
        found = next_issue(issues)
        return found and found["number"]

    def test_lowest_number_first(self):
        self.assertEqual(self.pick(issue(9), issue(7), issue(8)), 7)

    def test_next_goes_first(self):
        self.assertEqual(self.pick(issue(7), issue(9, "next"), issue(8, "next")), 8)

    def test_ideas_and_pull_requests_are_skipped(self):
        self.assertEqual(self.pick(issue(7, "idea", "next"), issue(8, pull_request={}), issue(9)), 9)

    def test_issues_from_others_need_ready(self):
        self.assertEqual(self.pick(issue(7, "next", author="NONE"), issue(8)), 8)
        self.assertEqual(self.pick(issue(7, "ready", author="NONE"), issue(8)), 7)

    def test_nothing_to_do(self):
        self.assertIsNone(self.pick())


if __name__ == "__main__":
    unittest.main()
