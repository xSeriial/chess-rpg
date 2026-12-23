#!/usr/bin/env python3
"""Print the issue to work on next as '#12 Title', or 'none'.

Open issues of the repository owner count. Issues from others need the label 'ready',
which only people with write access can set. The label 'idea' parks an issue.
'next' goes first, then the lowest number.
"""

import json
import subprocess
import sys

from branch_policy import repository


def next_issue(issues):
    def is_task(issue):
        labels = {label["name"] for label in issue["labels"]}
        trusted = issue["author_association"] == "OWNER" or "ready" in labels
        return trusted and "idea" not in labels and "pull_request" not in issue

    def order(issue):
        return "next" not in {label["name"] for label in issue["labels"]}, issue["number"]

    return min(filter(is_task, issues), key=order, default=None)


def open_issues():
    issues, page = [], 1
    while True:
        url = f"repos/{repository()}/issues?state=open&per_page=100&page={page}"
        result = subprocess.run(
            ["gh", "api", url], capture_output=True, text=True, timeout=15, check=True
        )
        batch = json.loads(result.stdout)
        issues += batch
        if len(batch) < 100:
            return issues
        page += 1


if __name__ == "__main__":
    try:
        issue = next_issue(open_issues())
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        sys.exit(f"next_issue: could not read the issues from GitHub: {error}")
    print(f"#{issue['number']} {issue['title']}" if issue else "none")
