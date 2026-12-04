#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - build the Fedora/openSUSE package
#
# Makes dist/plasma6-applets-atmosphere-weather-<version>-1.noarch.rpm (and the .src.rpm for COPR)
# from the files in this repo.
# Needs: rpm-build  (Fedora: sudo dnf install rpm-build; Arch: sudo pacman -S rpm-tools)
# Install:  sudo dnf install ./dist/plasma6-applets-atmosphere-weather-*.noarch.rpm
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"           # weather.widget.addons/
ROOT="$(cd "$HERE/.." && pwd)"                      # the repo root
SPEC="$HERE/packaging/rpm/plasma6-applets-atmosphere-weather.spec"
command -v rpmbuild >/dev/null || { echo "✗ needs rpmbuild (rpm-build)"; exit 1; }
VER="$(sed -n 's/^Version: *//p' "$SPEC")"
TOP="Atmosphere-$VER"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE"/{SOURCES,SPECS,BUILD,RPMS,SRPMS,src/$TOP}
if git -C "$ROOT" rev-parse >/dev/null 2>&1; then
    ( cd "$ROOT" && git ls-files -z --cached --others --exclude-standard | while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done | tar --null -T - -cf - ) | tar -xf - -C "$STAGE/src/$TOP"
else
    ( cd "$ROOT" && tar --exclude=dist --exclude=.git --exclude=bugs -cf - . ) | tar -xf - -C "$STAGE/src/$TOP"
fi
tar -czf "$STAGE/SOURCES/$TOP.tar.gz" -C "$STAGE/src" "$TOP"

rpmbuild -ba "$SPEC" --define "_topdir $STAGE" --nodeps \
    >"$STAGE/build.log" 2>&1 || { tail -30 "$STAGE/build.log"; exit 1; }
mkdir -p "$HERE/dist"
find "$STAGE/RPMS" "$STAGE/SRPMS" -name '*.rpm' -exec mv {} "$HERE/dist/" \;
ls -1 "$HERE"/dist/*.rpm | sed 's/^/✅ Built /'
