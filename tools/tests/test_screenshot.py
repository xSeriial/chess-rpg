"""Tests for tools/screenshot.sh. They need Godot, so CI runs them in the test job."""

import os
import shutil
import struct
import subprocess
import tempfile
import unittest

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))


@unittest.skipUnless(shutil.which("godot"), "godot is not installed")
class ScreenshotTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.out = os.path.join(temp.name, "out.png")

    def screenshot(self, scene):
        command = [os.path.join(ROOT, "tools", "screenshot.sh"), scene, self.out]
        return subprocess.run(command, capture_output=True, text=True, timeout=120, check=False)

    def test_renders_at_gba_size(self):
        result = self.screenshot("res://src/ui/title_screen.tscn")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        with open(self.out, "rb") as file:
            header = file.read(24)
        self.assertEqual(header[:8], b"\x89PNG\r\n\x1a\n")
        self.assertEqual(struct.unpack(">II", header[16:24]), (240, 160))

    def test_fails_for_a_missing_scene(self):
        self.assertNotEqual(self.screenshot("src/ui/nope.tscn").returncode, 0)
        self.assertFalse(os.path.exists(self.out))


if __name__ == "__main__":
    unittest.main()
