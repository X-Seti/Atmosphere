#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - build the Arch / Garuda package from this repo
#
# The PKGBUILD (packaging/arch/) downloads the tagged release from GitHub, as the AUR does. This
# builds the same package from your working copy instead, so you can test before tagging:
# Makes dist/plasma6-applets-atmosphere-weather-<version>-1-any.pkg.tar.zst
# (checksums are skipped: the PKGBUILD's sha256 is for the GitHub tag download, not this local copy;
#  dependency checks are skipped: nothing is compiled, and pacman checks them when you install)
# Install:  sudo pacman -U dist/plasma6-applets-atmosphere-weather-*-any.pkg.tar.zst
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
command -v makepkg >/dev/null || { echo "✗ needs makepkg (Arch / Garuda)"; exit 1; }
VER="$(sed -n 's/^pkgver=//p' "$HERE/packaging/arch/PKGBUILD")"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/src/Atmosphere-$VER"
if git -C "$ROOT" rev-parse >/dev/null 2>&1; then
    ( cd "$ROOT" && git ls-files -z --cached --others --exclude-standard | while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done | tar --null -T - -cf - ) | tar -xf - -C "$STAGE/src/Atmosphere-$VER"
else
    ( cd "$ROOT" && tar --exclude=dist --exclude=.git --exclude=bugs -cf - . ) | tar -xf - -C "$STAGE/src/Atmosphere-$VER"
fi
cp "$HERE/packaging/arch/PKGBUILD" "$HERE/packaging/arch/atmosphere-weather.install" "$STAGE/"
tar -czf "$STAGE/plasma6-applets-atmosphere-weather-$VER.tar.gz" -C "$STAGE/src" "Atmosphere-$VER"
( cd "$STAGE" && makepkg -f --noconfirm --skipchecksums --nodeps >"$STAGE/build.log" 2>&1 ) || { tail -30 "$STAGE/build.log"; exit 1; }
mkdir -p "$HERE/dist"
mv "$STAGE"/*.pkg.tar.* "$HERE/dist/"
ls -1 "$HERE"/dist/*.pkg.tar.* | sed 's/^/✅ Built /'
