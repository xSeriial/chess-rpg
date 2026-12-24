"""Tests for the web build and who may publish it."""

import configparser
import os
import re
import sys
import unittest

import yaml

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))

import patch_service_worker as worker  # noqa: E402

WORKFLOWS = os.path.join(ROOT, ".github", "workflows")


def read(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as file:
        return file.read()


class PublishTest(unittest.TestCase):
    def test_only_the_publishing_job_may_write(self):
        for name in os.listdir(WORKFLOWS):
            workflow = yaml.safe_load(read(".github", "workflows", name))
            self.assertNotIn("write", str(workflow["permissions"]), name)
            for job, content in workflow["jobs"].items():
                if job != "publish":
                    self.assertNotIn("write", str(content.get("permissions", "")), job)

    def test_publishes_only_tested_merges_to_develop(self):
        jobs = yaml.safe_load(read(".github", "workflows", "ci.yml"))["jobs"]
        self.assertEqual(
            jobs["publish"]["if"], "github.event_name == 'push' && github.ref == 'refs/heads/develop'"
        )
        self.assertEqual(set(jobs["publish"]["needs"]), {"lint", "test", "web"})


class ServiceWorkerTest(unittest.TestCase):
    def test_skips_the_browser_cache(self):
        patched = worker.patch("\n".join(old for old, _ in worker.REPLACEMENTS))
        self.assertEqual(patched.count("cache: 'no-cache'"), 2)
        self.assertNotIn("preloadResponse", patched)

    def test_fails_when_godot_changes_the_worker(self):
        with self.assertRaises(ValueError):
            worker.patch("self.fetch(event.request)")


class PageTest(unittest.TestCase):
    def test_loads_nothing_from_other_sites(self):
        self.assertNotRegex(read("src", "main", "web_page.html"), r"(https?:)?//[\w-]+\.")

    def test_preset_fits_github_pages(self):
        preset = configparser.ConfigParser()
        preset.read_string(read("export_presets.cfg"))
        options = preset["preset.0.options"]
        # The chess engine thinks in a thread. Pages does not send the headers for that.
        self.assertEqual(options["variant/thread_support"], "true")
        self.assertEqual(options["progressive_web_app/enabled"], "true")
        self.assertEqual(options["progressive_web_app/ensure_cross_origin_isolation_headers"], "true")
        page = re.fullmatch(r'"res://(.+)"', options["html/custom_html_shell"]).group(1)
        self.assertTrue(os.path.exists(os.path.join(ROOT, page)))
        self.assertEqual(options["html/head_include"], '""')


if __name__ == "__main__":
    unittest.main()
