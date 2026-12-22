---
name: release
description: Open the release pull request from develop to main.
disable-model-invocation: true
---

1. `git fetch origin`. If `git log origin/main..origin/develop` is empty, say so and stop.
2. CI on `develop` must be green.
3. Open a pull request with base `main` and head `develop`.
   - Title: `Release: <main change in a few words>`
   - Body: the squash titles since the last release, grouped into features, fixes and other.
4. Tell the user to merge it with **Create a merge commit**, not squash. Squashing would make later releases conflict.
