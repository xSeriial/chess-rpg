"""Tests for the placeholder generator."""

import os
import sys
import tempfile
import unittest

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))

import generate_placeholders as placeholders  # noqa: E402


class PlaceholderTest(unittest.TestCase):
    def test_creates_missing_files_and_keeps_existing_art(self):
        with tempfile.TemporaryDirectory() as directory:
            art = os.path.join(directory, "ui", "cursor.png")
            os.makedirs(os.path.dirname(art))
            with open(art, "wb") as file:
                file.write(b"drawn by the user")

            created = placeholders.generate(directory)

            self.assertEqual(set(created), set(placeholders.PLACEHOLDERS) - {"ui/cursor.png"})
            with open(art, "rb") as file:
                self.assertEqual(file.read(), b"drawn by the user")
            self.assertEqual(placeholders.generate(directory), [])


if __name__ == "__main__":
    unittest.main()
