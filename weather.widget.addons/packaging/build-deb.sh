#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - build the Debian/Ubuntu package
#
# Makes dist/plasma6-applets-atmosphere-weather_<version>_all.deb from the files in this repo.
# Needs: dpkg-dev debhelper  (sudo apt install dpkg-dev debhelper)
# Install:  sudo apt install ./dist/plasma6-applets-atmosphere-weather_*_all.deb
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"           # weather.widget.addons/
ROOT="$(cd "$HERE/.." && pwd)"                      # the repo root
command -v dpkg-buildpackage >/dev/null || { echo "✗ needs dpkg-dev and debhelper"; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
SRC="$STAGE/plasma6-applets-atmosphere-weather"
mkdir -p "$SRC"
if git -C "$ROOT" rev-parse >/dev/null 2>&1; then
    # tracked and new (not ignored) files - what a release would contain
    ( cd "$ROOT" && git ls-files -z --cached --others --exclude-standard | while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done | tar --null -T - -cf - ) | tar -xf - -C "$SRC"
else
    ( cd "$ROOT" && tar --exclude=dist --exclude=.git --exclude=bugs -cf - . ) | tar -xf - -C "$SRC"
fi
cp -r "$SRC/weather.widget.addons/packaging/debian" "$SRC/debian"
chmod +x "$SRC/debian/rules"

( cd "$SRC" && dpkg-buildpackage -us -uc -b >"$STAGE/build.log" 2>&1 ) || { tail -30 "$STAGE/build.log"; exit 1; }
mkdir -p "$HERE/dist"
mv "$STAGE"/*.deb "$HERE/dist/"
ls -1 "$HERE"/dist/*.deb | sed 's/^/✅ Built /'
