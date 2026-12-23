#!/usr/bin/env bash
# Install gitleaks for Linux (x86_64), as used by cloud sessions and CI.
#   tools/install_gitleaks.sh <folder>
# This is the only place that names the version. For an update, take the new checksum from
# gitleaks_<version>_checksums.txt of the release.
set -euo pipefail
VERSION="8.30.1"
SHA256="551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb"

[ $# -eq 1 ] || { echo "usage: $0 <folder>" >&2; exit 2; }
[ "$(uname -sm)" = "Linux x86_64" ] || { echo "install_gitleaks: only for Linux x86_64" >&2; exit 1; }

temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
# Must give up before the time limit of the session start hook.
curl -fsSL --retry 2 --max-time 40 --retry-max-time 40 -o "$temp/gitleaks.tar.gz" \
	"https://github.com/gitleaks/gitleaks/releases/download/v$VERSION/gitleaks_${VERSION}_linux_x64.tar.gz"
echo "$SHA256  $temp/gitleaks.tar.gz" | sha256sum -c --quiet -
tar -xzf "$temp/gitleaks.tar.gz" -C "$temp" gitleaks
install -D -m 755 "$temp/gitleaks" "$1/gitleaks"
