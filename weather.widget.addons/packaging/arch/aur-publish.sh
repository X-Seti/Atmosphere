#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - publish this PKGBUILD to the AUR
#
# Needs: an AUR account with your SSH public key added (aur.archlinux.org -> My Account -> SSH Public Key).
# First time, the AUR repo is empty: this creates the package. Later versions: bump pkgver,
# run  updpkgsums  after tagging on GitHub, then run this again.
#
#   ./aur-publish.sh            prepare, show the diff, ask before pushing
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
PKG="$(sed -n 's/^pkgname=//p' "$HERE/PKGBUILD")"
VER="$(sed -n 's/^pkgver=//p' "$HERE/PKGBUILD")"
REL="$(sed -n 's/^pkgrel=//p' "$HERE/PKGBUILD")"
WORK="${AUR_DIR:-$HOME/.cache/aur-publish/$PKG}"

grep -q "^sha256sums=('SKIP')" "$HERE/PKGBUILD" && { echo "✗ sha256sums is SKIP - run updpkgsums first"; exit 1; }
command -v makepkg >/dev/null || { echo "✗ needs makepkg"; exit 1; }

# keep .SRCINFO in step with the PKGBUILD
( cd "$HERE" && makepkg --printsrcinfo > .SRCINFO )

if [ -d "$WORK/.git" ]; then
    git -C "$WORK" pull -q --ff-only
else
    mkdir -p "$(dirname "$WORK")"
    git clone -q "ssh://aur@aur.archlinux.org/$PKG.git" "$WORK"
fi
cp "$HERE/PKGBUILD" "$HERE/.SRCINFO" "$HERE/atmosphere-weather.install" "$WORK/"

cd "$WORK"
git add PKGBUILD .SRCINFO atmosphere-weather.install
if git diff --cached --quiet; then echo "✅ AUR already has $PKG $VER-$REL"; exit 0; fi
git --no-pager diff --cached --stat
read -r -p "Push $PKG $VER-$REL to the AUR? [y/N] " ok
[ "$ok" = "y" ] || [ "$ok" = "Y" ] || { echo "Not pushed. The prepared copy is in $WORK"; exit 0; }
git commit -q -m "Atmosphere Weather $VER-$REL"
git push -q origin HEAD:master
echo "✅ https://aur.archlinux.org/packages/$PKG"
