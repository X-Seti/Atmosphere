#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere: move an install from the old plugin ids to the new ones
#
#   widget:    weather.widget.plus   -> org.mooheda.atmosphere
#   wallpaper: org.xseti.atmosphere  -> org.mooheda.atmosphere.wallpaper
#
# Run by install-addon.sh and update.sh (once; a marker file stops it running again). It:
#   - moves the old widget folder out of Plasma's plasmoids folder into the backups - but only if
#     it is Atmosphere; a stock Weather Widget Plus is left alone and can now sit alongside
#   - removes the old wallpaper folder (moved into the backups too)
#   - points the widgets and wallpaper already on your desktop, panels and lock screen at the new
#     ids, so they keep their settings (the config files are backed up first)
# Plasmashell is stopped while the config is changed (it rewrites the file when it quits), and
# started again afterwards (also when run on its own, e.g. after installing a distro package:
# /usr/share/atmosphere-weather/migrate-old-id.sh).
#
#   ./migrate-old-id.sh            migrate if needed
#   ./migrate-old-id.sh --check    say whether a migration is needed (exit 0 = needed)
set -euo pipefail

OLD_ID="weather.widget.plus"
NEW_ID="org.mooheda.atmosphere"
OLD_WP="org.xseti.atmosphere"
NEW_WP="org.mooheda.atmosphere.wallpaper"

DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
OLD_DIR="$DATA/plasma/plasmoids/$OLD_ID"
OLD_WP_DIR="$DATA/plasma/wallpapers/$OLD_WP"
STATE="$DATA/atmosphere-widget"
MARKER="$STATE/migrated-to-$NEW_ID"
BACKUPS="$STATE/backups"
APPLETSRC="$CONF/plasma-org.kde.plasma.desktop-appletsrc"
LOCKRC="$CONF/kscreenlockerrc"

# the old folder is Atmosphere (not the stock widget) if it has our effect layers
is_ours() { [[ -f "$OLD_DIR/contents/ui/gui/AtmosphereLayers.qml" ]]; }

needed() {
    [[ -f "$MARKER" ]] && return 1
    { [[ -d "$OLD_DIR" ]] && is_ours; } && return 0
    [[ -d "$OLD_WP_DIR" ]] && return 0
    grep -qs "wallpaperplugin=$OLD_WP\|\[$OLD_WP\]\|WallpaperPlugin=$OLD_WP" "$APPLETSRC" "$LOCKRC" && return 0
    return 1
}

if [[ "${1:-}" = "--check" ]]; then needed && { echo "migration needed"; exit 0; } || { echo "nothing to migrate"; exit 1; }; fi
if ! needed; then exit 0; fi

echo "[+] Moving Atmosphere to its own plugin id ($NEW_ID)"
TS="$(date +%Y%m%d-%H%M%S)"
BK="$BACKUPS/before-rename-$TS"
mkdir -p "$BK"

# plasmashell must not be running while its config is edited
STOPPED=0
if pgrep -x plasmashell >/dev/null 2>&1; then
    STOPPED=1
    echo "    stopping plasmashell for a moment"
    if systemctl --user is-active plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user stop plasma-plasmashell.service
    else
        kquitapp6 plasmashell 2>/dev/null || true
    fi
    for _ in $(seq 1 20); do pgrep -x plasmashell >/dev/null 2>&1 || break; sleep 0.25; done
fi

MOVE_WIDGETS=0
if [[ -d "$OLD_DIR" ]] && is_ours; then
    mv "$OLD_DIR" "$BK/plasmoid-$OLD_ID"
    MOVE_WIDGETS=1
    echo "    old widget folder moved to $BK"
elif [[ -d "$OLD_DIR" ]]; then
    echo "    a stock Weather Widget Plus is installed - left as it is"
fi
if [[ -d "$OLD_WP_DIR" ]]; then
    mv "$OLD_WP_DIR" "$BK/wallpaper-$OLD_WP"
    echo "    old wallpaper folder moved to $BK"
fi

# point what's on the desktop / panels / lock screen at the new ids (settings stay with them)
for f in "$APPLETSRC" "$LOCKRC"; do
    [[ -f "$f" ]] || continue
    cp -a "$f" "$BK/$(basename "$f")"
    if [[ "$MOVE_WIDGETS" = 1 ]]; then
        sed -i "s/^plugin=$OLD_ID\$/plugin=$NEW_ID/" "$f"
    fi
    sed -i -e "s/^wallpaperplugin=$OLD_WP\$/wallpaperplugin=$NEW_WP/" \
           -e "s/^WallpaperPlugin=$OLD_WP\$/WallpaperPlugin=$NEW_WP/" \
           -e "s/\]\[$OLD_WP\]/][$NEW_WP]/g" "$f"
done
echo "    desktop and lock screen settings updated (copies of the originals in $BK)"

mkdir -p "$STATE"
date > "$MARKER"

# start plasmashell again if we stopped it
if [[ "$STOPPED" = 1 ]]; then
    rm -rf "$HOME/.cache/plasmashell/qmlcache" 2>/dev/null || true
    if systemctl --user cat plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user start plasma-plasmashell.service
    else
        (command -v kstart >/dev/null 2>&1 && kstart plasmashell >/dev/null 2>&1) \
            || nohup plasmashell >/dev/null 2>&1 &
    fi
fi
echo "    done - add widgets as \"Atmosphere Weather\" from now on"
