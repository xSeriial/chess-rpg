#!/usr/bin/env python3
"""Make the service worker of a web build skip the HTTP cache of the browser.

GitHub Pages lets browsers keep files for some minutes. Without this, an update can store the
files of the version before as the new ones. Usage: patch_service_worker.py <file>
"""

import sys

REPLACEMENTS = (
    (
        "cache.addAll(CACHED_FILES)",
        "cache.addAll(CACHED_FILES.map((file) => new Request(file, { cache: 'no-cache' })))",
    ),
    ("self.fetch(event.request)", "self.fetch(event.request, { cache: 'no-cache' })"),
    # The browser starts this request itself, with its cache.
    ("await event.preloadResponse", "null"),
    ("('navigationPreload' in self.registration)", "false"),
)


def patch(source):
    for old, new in REPLACEMENTS:
        if source.count(old) != 1:
            raise ValueError(f"'{old}' is not in the service worker exactly once. Did Godot change it?")
        source = source.replace(old, new)
    return source


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf-8") as file:
        text = patch(file.read())
    with open(sys.argv[1], "w", encoding="utf-8") as file:
        file.write(text)
