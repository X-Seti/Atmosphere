#!/usr/bin/env bash
# X-Seti - Dec 2026 - Atmosphere wallpaper installer / updater
#
# Installs the "Atmosphere" wallpaper plugin (wallpaper-plugin/) to
# ~/.local/share/plasma/wallpapers/org.mooheda.atmosphere.wallpaper, together with the files it shares
# with the widget (addons/contents/ui/gui/AtmosphereLayers.qml and the rain images and shaders
# in addons/contents/ui/effects/rain/). Recompiles the shaders with this system's Qt when
# `qsb` is available (Arch: qt6-shadertools), so it matches your Qt version.
#
# Called by install-addon.sh and update.sh; can also be run on its own.
#   ./install-wallpaper.sh             install / update
#   ./install-wallpaper.sh --dry-run   show what would change
#   ./install-wallpaper.sh --remove    remove the wallpaper plugin
# Prints "WALLPAPER-CHANGED" when files changed (update.sh uses it to decide on a restart).
#
# Then: right-click the desktop > Desktop and Wallpaper > Wallpaper type: "Atmosphere".
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/wallpaper-plugin"
SHARED_UI="$HERE/addons/contents/ui"
ID="org.mooheda.atmosphere.wallpaper"
DST="$HOME/.local/share/plasma/wallpapers/$ID"
DRY=0

case "${1:-}" in
    --dry-run|-n) DRY=1 ;;
    --remove)
        if [[ -d "$DST" ]]; then rm -rf "$DST"; echo "[+] Removed $DST"; else echo "[i] Not installed"; fi
        exit 0 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    "") ;;
    *) echo "Unknown option: $1"; exit 1 ;;
esac

[[ -f "$SRC/metadata.json" ]] || { echo "✗ $SRC/metadata.json not found"; exit 1; }
command -v rsync >/dev/null 2>&1 || { echo "✗ rsync is required"; exit 1; }

# build the complete package in a staging folder, then sync it over the install
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
rsync -a "$SRC/" "$STAGE/"
mkdir -p "$STAGE/contents/ui/gui" "$STAGE/contents/ui/effects"
cp "$SHARED_UI/gui/AtmosphereLayers.qml" "$SHARED_UI/gui/SkyLayers.qml" "$SHARED_UI/gui/SkyExtras.qml" "$SHARED_UI/gui/ChristmasLights.qml" "$SHARED_UI/gui/HolidayShapes.qml" "$SHARED_UI/gui/holidayShapes.js" "$SHARED_UI/gui/LifeLayer.qml" "$SHARED_UI/gui/DoodleLayer.qml" "$SHARED_UI/gui/ParticleWeather.qml" "$STAGE/contents/ui/gui/"
rsync -a "$SHARED_UI/effects/rain" "$SHARED_UI/effects/sky" "$SHARED_UI/effects/ice" "$SHARED_UI/effects/doodle" "$STAGE/contents/ui/effects/"

# the shaders (drop lens, wet glass): compile with this system's qsb if there is one
QSB="$(command -v qsb6 || command -v qsb || ls /usr/lib/qt6/bin/qsb /usr/lib/x86_64-linux-gnu/qt6/bin/qsb /usr/lib64/qt6/bin/qsb 2>/dev/null | head -1 || true)"
if [[ -n "$QSB" && -x "$QSB" ]]; then
    ok=1
    for f in "$STAGE"/contents/ui/effects/rain/*.frag "$STAGE"/contents/ui/effects/sky/*.frag; do
        "$QSB" --glsl "100es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f" >/dev/null 2>&1 || ok=0
    done
    if [[ "$ok" = 1 ]]; then
        echo "[+] Shaders compiled for this system's Qt ($QSB)"
    else
        echo "[i] qsb couldn't compile a shader - using the bundled ones"
        rsync -a "$SHARED_UI/effects/rain/" "$STAGE/contents/ui/effects/rain/"
        rsync -a "$SHARED_UI/effects/sky/" "$STAGE/contents/ui/effects/sky/"
    fi
else
    echo "[i] qsb not found (Arch: qt6-shadertools) - using the bundled shaders"
fi

OPTS=(-a --delete --checksum --itemize-changes)
[[ "$DRY" = 1 ]] && OPTS+=(--dry-run)
mkdir -p "$DST"
CHANGES="$(rsync "${OPTS[@]}" "$STAGE/" "$DST/" | grep -v '^\.d' || true)"

if [[ -z "$CHANGES" ]]; then
    echo "[=] Atmosphere wallpaper up to date"
else
    echo "$CHANGES" | awk '{ if ($1 ~ /^\*deleting/) print "    - wallpaper/" $2; else print "    ~ wallpaper/" $2 }'
    if [[ "$DRY" = 1 ]]; then
        echo "(dry-run) Atmosphere wallpaper would be updated"
    else
        echo "[+] Atmosphere wallpaper installed to $DST"
    fi
    echo "WALLPAPER-CHANGED"
fi
