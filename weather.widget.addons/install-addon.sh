#!/usr/bin/env bash
# X-Seti - Nov 2026 - Atmosphere weather widget installer
#
# addons/ is the complete Atmosphere Weather widget (plugin id org.mooheda.atmosphere), based on
# Weather Widget Plus with the Atmosphere additions built in: weather diary, desktop effects,
# wet glass, etc. This installs it to ~/.local/share/plasma/plasmoids/org.mooheda.atmosphere.
# The previous install is backed up first. It has its own id, so a stock Weather Widget Plus
# can be installed alongside; an older Atmosphere install (under weather.widget.plus) is moved
# over to the new id automatically, keeping its settings (migrate-old-id.sh).
#
# Usage:
#   ./install-addon.sh               install / reinstall (backs up the current install)
#   ./install-addon.sh --no-restart  don't restart plasmashell afterwards
#
# For day-to-day updates from this repo use ./update.sh instead (no backup, no prompts).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/addons"
EXCLUDE_FILE="$HERE/install-exclude.txt"
PLUGIN_ID="org.mooheda.atmosphere"
DST="$HOME/.local/share/plasma/plasmoids/$PLUGIN_ID"
BACKUP_ROOT="$HOME/.local/share/atmosphere-widget/backups"
KEEP_BACKUPS=5
RESTART=1

for arg in "$@"; do
    case "$arg" in
        --no-restart) RESTART=0 ;;
        -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg"; exit 1 ;;
    esac
done

echo "== Atmosphere weather widget installer =="

# ---- sanity checks ---------------------------------------------------------
[[ -f "$SRC/metadata.json" ]] || { echo "✗ $SRC/metadata.json not found"; exit 1; }
if ! grep -q "\"Id\": *\"$PLUGIN_ID\"" "$SRC/metadata.json"; then
    echo "✗ addons/metadata.json is not plugin id $PLUGIN_ID"; exit 1
fi
command -v rsync >/dev/null 2>&1 || { echo "✗ rsync is required (sudo pacman -S rsync)"; exit 1; }

if [[ -d "/usr/share/plasma/plasmoids/$PLUGIN_ID" ]]; then
    echo "[i] A system copy exists in /usr/share/plasma/plasmoids/$PLUGIN_ID."
    echo "    The local install in ~/.local takes priority, so that's fine."
fi

# ---- older install under the old id: move it over (once) -------------------
"$HERE/migrate-old-id.sh"

# ---- backup ----------------------------------------------------------------
if [[ -d "$DST" ]]; then
    TS="$(date +%Y%m%d-%H%M%S)"
    BK="$BACKUP_ROOT/$TS"
    echo "[+] Backing up current install to:"
    echo "    $BK"
    mkdir -p "$BACKUP_ROOT"
    cp -a "$DST" "$BK"
    # keep only the newest $KEEP_BACKUPS backups
    mapfile -t OLD < <(ls -1dt "$BACKUP_ROOT"/*/ 2>/dev/null | tail -n +$((KEEP_BACKUPS + 1)))
    for d in "${OLD[@]}"; do rm -rf "$d"; done
else
    echo "[+] No existing install - fresh install"
fi

# ---- install ---------------------------------------------------------------
echo "[+] Installing widget to $DST"
mkdir -p "$DST"
rsync -a --delete --delete-excluded --exclude-from="$EXCLUDE_FILE" "$SRC/" "$DST/"
echo "    ✓ $(find "$DST" -type f | wc -l) files installed"

# ---- the app icon --------------------------------------------------------
install -Dm644 "$SRC/contents/icons/org.mooheda.atmosphere.svg" \
    "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/org.mooheda.atmosphere.svg"

# ---- Atmosphere wallpaper (draws the effects under the desktop icons) ------
"$HERE/install-wallpaper.sh" | grep -v '^WALLPAPER-CHANGED$' || true

# ---- optional tools --------------------------------------------------------
missing=()
python3 -c "import dbus, gi" >/dev/null 2>&1 || missing+=("python-dbus and python-gobject (hide effects for excluded / fullscreen apps)")
command -v magick >/dev/null 2>&1 || command -v convert >/dev/null 2>&1 || missing+=("imagemagick (darkened dynamic wallpapers; without it they're applied as they are)")
command -v plasma-apply-wallpaperimage >/dev/null 2>&1 || missing+=("plasma-apply-wallpaperimage, part of plasma-workspace (dynamic wallpapers)")
command -v kate >/dev/null 2>&1 || command -v pluma >/dev/null 2>&1 || missing+=("kate or pluma (open diary from menu; or set a custom editor)")
if ((${#missing[@]})); then
    echo "[i] Optional, not found:"
    for m in "${missing[@]}"; do echo "    - $m"; done
fi

# ---- restart ---------------------------------------------------------------
if [[ "$RESTART" = 1 ]]; then
    echo "[+] Restarting plasmashell"
    rm -rf "$HOME/.cache/plasmashell/qmlcache" 2>/dev/null || true
    if systemctl --user is-active plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user restart plasma-plasmashell.service
    else
        kquitapp6 plasmashell 2>/dev/null || true
        sleep 1
        (command -v kstart >/dev/null 2>&1 && kstart plasmashell >/dev/null 2>&1) \
            || nohup plasmashell >/dev/null 2>&1 &
    fi
fi

echo "== Install complete =="
echo "Add it via right-click desktop/panel > Add Widgets > \"Atmosphere Weather\"."
echo "For effects under the desktop icons: right-click the desktop > Desktop and Wallpaper >"
echo "Wallpaper type \"Atmosphere\", and choose your picture there."
echo "Undo with ./uninstall-addon.sh (restores the backup)."
