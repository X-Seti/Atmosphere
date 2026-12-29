#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - build the release packages
#
# Makes, in dist/:
#   org.mooheda.atmosphere-<version>.plasmoid             the widget        (KDE Store: Plasma 6 Widgets)
#   org.mooheda.atmosphere.wallpaper-<version>.zip         the wallpaper     (KDE Store: Plasma 6 Wallpaper Plugins)
#   org.mooheda.atmosphere-<version>.sha256                checksums of both
# Both are zips with metadata.json at the top level, built from exactly what install-addon.sh
# installs (addons/, minus install-exclude.txt) and what install-wallpaper.sh assembles, then
# checked: ids, version, no dev files, every shader compiled, the key files present.
#
# Test locally first:
#   kpackagetool6 -t Plasma/Applet    -i dist/org.mooheda.atmosphere-<version>.plasmoid   (-u to upgrade)
#   kpackagetool6 -t Plasma/Wallpaper -i dist/org.mooheda.atmosphere.wallpaper-<version>.zip
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$HERE/addons"
WP_SRC="$HERE/wallpaper-plugin"
SHARED_UI="$SRC/contents/ui"
EXCLUDE_FILE="$HERE/install-exclude.txt"
OUT_DIR="$HERE/dist"

ID="$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['KPlugin']['Id'])" "$SRC/metadata.json")"
VER="$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['KPlugin']['Version'])" "$SRC/metadata.json")"
WP_ID="$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['KPlugin']['Id'])" "$WP_SRC/metadata.json")"
WP_VER="$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['KPlugin']['Version'])" "$WP_SRC/metadata.json")"
[[ "$ID" = "org.mooheda.atmosphere" ]] || { echo "✗ widget id is $ID"; exit 1; }
[[ "$WP_ID" = "org.mooheda.atmosphere.wallpaper" ]] || { echo "✗ wallpaper id is $WP_ID"; exit 1; }
[[ "$VER" = "$WP_VER" ]] || { echo "✗ versions differ: widget $VER, wallpaper $WP_VER"; exit 1; }
command -v rsync >/dev/null 2>&1 || { echo "✗ rsync is required"; exit 1; }

echo "== Atmosphere Weather $VER - release build =="
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
DEV_EXCLUDES=(--exclude='__pycache__' --exclude='*.pyc' --exclude='.git*')

# ---- the widget: what install-addon.sh installs ----------------------------------------------
W="$STAGE/widget"
mkdir -p "$W"
rsync -a --exclude-from="$EXCLUDE_FILE" "${DEV_EXCLUDES[@]}" "$SRC/" "$W/"

# ---- the wallpaper: what install-wallpaper.sh assembles (with the bundled shaders) -----------
P="$STAGE/wallpaper"
mkdir -p "$P"
rsync -a "${DEV_EXCLUDES[@]}" "$WP_SRC/" "$P/"
mkdir -p "$P/contents/ui/gui" "$P/contents/ui/effects"
cp "$SHARED_UI/gui/AtmosphereLayers.qml" "$SHARED_UI/gui/SkyLayers.qml" "$SHARED_UI/gui/SkyExtras.qml" "$SHARED_UI/gui/ChristmasLights.qml" "$SHARED_UI/gui/HolidayShapes.qml" "$SHARED_UI/gui/holidayShapes.js" \
   "$SHARED_UI/gui/LifeLayer.qml" "$SHARED_UI/gui/DoodleLayer.qml" "$SHARED_UI/gui/ParticleWeather.qml" "$P/contents/ui/gui/"
rsync -a "${DEV_EXCLUDES[@]}" "$SHARED_UI/effects/rain" "$SHARED_UI/effects/sky" "$SHARED_UI/effects/ice" "$SHARED_UI/effects/doodle" "$P/contents/ui/effects/"

mkdir -p "$OUT_DIR"
WIDGET_OUT="$OUT_DIR/$ID-$VER.plasmoid"
WP_OUT="$OUT_DIR/$WP_ID-$VER.zip"
rm -f "$WIDGET_OUT" "$WP_OUT"

# zip with metadata.json at the top level, files in a stable order
python3 - "$W" "$WIDGET_OUT" "$P" "$WP_OUT" <<'EOF'
import os, sys, zipfile
def pack(src, out):
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for root, dirs, files in os.walk(src):
            dirs.sort()
            for name in sorted(files):
                full = os.path.join(root, name)
                info = zipfile.ZipInfo.from_file(full, os.path.relpath(full, src))
                info.compress_type = zipfile.ZIP_DEFLATED
                with open(full, "rb") as f:
                    z.writestr(info, f.read())
pack(sys.argv[1], sys.argv[2]); pack(sys.argv[3], sys.argv[4])
EOF

# ---- checks ------------------------------------------------------------------------------------
python3 - "$WIDGET_OUT" "$WP_OUT" "$VER" <<'EOF'
import sys, json, zipfile, re
widget, wallpaper, ver = sys.argv[1], sys.argv[2], sys.argv[3]
bad = []
def check(path, kind, need, ident):
    z = zipfile.ZipFile(path)
    names = z.namelist()
    meta = json.loads(z.read("metadata.json"))
    if meta["KPlugin"]["Id"] != ident: bad.append(f"{kind}: id {meta['KPlugin']['Id']}")
    if meta["KPlugin"]["Version"] != ver: bad.append(f"{kind}: version {meta['KPlugin']['Version']}")
    for n in need:
        if n not in names: bad.append(f"{kind}: missing {n}")
    for n in names:
        if re.search(r"(__pycache__|\.pyc$|state\.json$|test_[^/]*\.sh$|\.bak|-old$|-back$|\.qml_org$|package-lock\.json$)", n):
            bad.append(f"{kind}: dev file {n}")
        if n.endswith(".frag") and n + ".qsb" not in names:
            bad.append(f"{kind}: shader not compiled: {n}")
    size = sum(i.file_size for i in z.infolist())
    print(f"   {kind:9} {len(names):5} files, {size/1048576:.1f} MiB unpacked, {__import__('os').path.getsize(path)/1048576:.1f} MiB packed")
check(widget, "widget", ["metadata.json", "contents/ui/main.qml", "contents/config/main.xml", "contents/config/config.qml",
      "contents/ui/Meteogram.qml", "contents/ui/gui/AtmosphereLayers.qml", "contents/ui/gui/SkyExtras.qml", "contents/ui/gui/ChristmasLights.qml",
      "contents/ui/config/ConfigEffects.qml", "contents/ui/gui/ParticleWeather.qml", "contents/ui/gui/DoodleLayer.qml", "contents/code/window-watch.py", "contents/code/weatherMapping.js",
      "contents/ui/effects/sky/clouds.frag.qsb", "contents/ui/effects/sky/glow.frag.qsb",
      "contents/icons/org.mooheda.atmosphere.svg", "contents/locale/de/LC_MESSAGES/plasma_applet_org.mooheda.atmosphere.mo"],
      "org.mooheda.atmosphere")
check(wallpaper, "wallpaper", ["metadata.json", "contents/ui/main.qml", "contents/ui/gui/AtmosphereLayers.qml",
      "contents/ui/gui/SkyLayers.qml", "contents/ui/gui/ParticleWeather.qml", "contents/ui/gui/DoodleLayer.qml",
      "contents/ui/effects/doodle/drop.svg", "contents/ui/effects/rain/streak-sq-00.png", "contents/ui/effects/rain/hail.png", "contents/ui/effects/sky/fog.frag.qsb", "contents/ui/effects/rain/glass.frag.qsb"],
      "org.mooheda.atmosphere.wallpaper")
# every layer AtmosphereLayers.qml uses must be in the wallpaper too
import re as _re
wz = zipfile.ZipFile(wallpaper); wn = wz.namelist()
al = wz.read("contents/ui/gui/AtmosphereLayers.qml").decode()
for comp in sorted(set(_re.findall(r"^\s{4}([A-Z][A-Za-z]+)\s*\{", al, _re.M))):
    if comp in ("Item", "Rectangle", "Timer", "Image", "Repeater", "ListModel", "ShaderEffect", "ShaderEffectSource", "MultiEffect", "Canvas", "Behavior", "Connections"):
        continue
    if "contents/ui/gui/%s.qml" % comp not in wn: bad.append("wallpaper: missing gui/%s.qml (used by AtmosphereLayers)" % comp)
if bad:
    print("✗ problems:"); [print("   - " + b) for b in bad]; sys.exit(1)
EOF

( cd "$OUT_DIR" && sha256sum "$(basename "$WIDGET_OUT")" "$(basename "$WP_OUT")" > "$ID-$VER.sha256" )
echo "✅ Built:"
echo "   $WIDGET_OUT"
echo "   $WP_OUT"
echo "   $OUT_DIR/$ID-$VER.sha256"
echo "   Test:   kpackagetool6 -t Plasma/Applet -i \"$WIDGET_OUT\"   (-u to upgrade)"
echo "           kpackagetool6 -t Plasma/Wallpaper -i \"$WP_OUT\""
echo "   Upload: https://store.kde.org -> Add product -> Plasma 6 Widgets (and Plasma 6 Wallpaper Plugins)"
