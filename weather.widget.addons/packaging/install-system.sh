#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - system-wide install layout for distro packages
#
# Used by the Arch PKGBUILD, the RPM .spec and debian/rules so every package installs the same
# files in the same places:
#
#   /usr/share/plasma/plasmoids/org.mooheda.atmosphere/              the widget (as the .plasmoid)
#   /usr/share/plasma/wallpapers/org.mooheda.atmosphere.wallpaper/   the Atmosphere wallpaper
#   /usr/share/icons/hicolor/scalable/apps/org.mooheda.atmosphere.svg  the app icon
#   /usr/share/atmosphere-weather/migrate-old-id.sh                  moves an older git install
#                                                                    (id weather.widget.plus) over
#
#   install-system.sh <destdir> [prefix]      e.g.  install-system.sh "$pkgdir" /usr
#
# The widget is addons/ minus install-exclude.txt (exactly what install-addon.sh installs); the
# wallpaper is wallpaper-plugin/ plus the effect layers and images it shares with the widget
# (what install-wallpaper.sh assembles), with the bundled compiled shaders.
set -euo pipefail

DESTDIR="${1:?usage: install-system.sh <destdir> [prefix]}"
PREFIX="${2:-/usr}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"          # weather.widget.addons/
ID="org.mooheda.atmosphere"
WP_ID="org.mooheda.atmosphere.wallpaper"
W="$DESTDIR$PREFIX/share/plasma/plasmoids/$ID"
P="$DESTDIR$PREFIX/share/plasma/wallpapers/$WP_ID"

# copy a folder, leaving out install-exclude.txt's patterns and dev leftovers; files 644, dirs 755
copy_tree() {
    python3 - "$1" "$2" "$ROOT/install-exclude.txt" <<'EOF'
import os, sys, shutil, fnmatch
src, dst, exfile = sys.argv[1], sys.argv[2], sys.argv[3]
pats = [l.strip() for l in open(exfile) if l.strip() and not l.lstrip().startswith("#")]
pats += ["__pycache__/", "*.pyc", ".git*"]
def skip(rel, is_dir):
    name = os.path.basename(rel)
    for p in pats:
        if p.endswith("/"):
            q = p.rstrip("/")
            if is_dir and (fnmatch.fnmatch(rel, q) or fnmatch.fnmatch(name, q)): return True
        elif fnmatch.fnmatch(rel, p) or fnmatch.fnmatch(name, p):
            return True
    return False
for root, dirs, files in os.walk(src):
    relroot = os.path.relpath(root, src)
    dirs[:] = sorted(d for d in dirs if not skip(os.path.normpath(os.path.join(relroot, d)), True))
    out = os.path.normpath(os.path.join(dst, relroot))
    os.makedirs(out, mode=0o755, exist_ok=True)
    for f in sorted(files):
        rel = os.path.normpath(os.path.join(relroot, f))
        if skip(rel, False): continue
        shutil.copyfile(os.path.join(root, f), os.path.join(out, f))
        os.chmod(os.path.join(out, f), 0o644)
EOF
}

# ---- the widget --------------------------------------------------------------------------------
copy_tree "$ROOT/addons" "$W"

# ---- the wallpaper -----------------------------------------------------------------------------
copy_tree "$ROOT/wallpaper-plugin" "$P"
for f in AtmosphereLayers.qml SkyLayers.qml SkyExtras.qml ChristmasLights.qml HolidayShapes.qml holidayShapes.js LifeLayer.qml DoodleLayer.qml ParticleWeather.qml; do
    install -Dm644 "$ROOT/addons/contents/ui/gui/$f" "$P/contents/ui/gui/$f"
done
for d in rain sky ice doodle; do
    copy_tree "$ROOT/addons/contents/ui/effects/$d" "$P/contents/ui/effects/$d"
done

# ---- the app icon ------------------------------------------------------------------------------
install -Dm644 "$ROOT/addons/contents/icons/org.mooheda.atmosphere.svg" \
    "$DESTDIR$PREFIX/share/icons/hicolor/scalable/apps/org.mooheda.atmosphere.svg"

# ---- the helper that moves an older install (from the git repo) over to the new ids ----------
install -Dm755 "$ROOT/migrate-old-id.sh" "$DESTDIR$PREFIX/share/atmosphere-weather/migrate-old-id.sh"

# ---- a quick check -----------------------------------------------------------------------------
for f in "$W/metadata.json" "$W/contents/ui/main.qml" "$W/contents/ui/effects/sky/glow.frag.qsb" \
         "$P/metadata.json" "$P/contents/ui/main.qml" "$P/contents/ui/gui/SkyLayers.qml" \
         "$P/contents/ui/gui/ParticleWeather.qml" "$P/contents/ui/gui/DoodleLayer.qml" "$P/contents/ui/effects/doodle/drop.svg"; do
    [[ -f "$f" ]] || { echo "install-system.sh: missing $f" >&2; exit 1; }
done
