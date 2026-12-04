#!/usr/bin/env bash
# X-Seti - Nov 2026 - Atmosphere weather widget uninstaller
#
# Restores the most recent backup made by install-addon.sh (normally the widget
# you had before installing Atmosphere), or removes the widget completely.
#
# Usage:
#   ./uninstall-addon.sh            ask: restore latest backup or remove
#   ./uninstall-addon.sh --restore  restore latest backup without asking
#   ./uninstall-addon.sh --remove   remove the widget without asking
# Your diary file is never touched.
set -euo pipefail

DST="$HOME/.local/share/plasma/plasmoids/org.mooheda.atmosphere"
BACKUP_ROOT="$HOME/.local/share/atmosphere-widget/backups"
MODE=""

for arg in "$@"; do
    case "$arg" in
        --restore) MODE="restore" ;;
        --remove)  MODE="remove" ;;
        -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg"; exit 1 ;;
    esac
done

echo "== Atmosphere weather widget uninstaller =="

LATEST="$(ls -1dt "$BACKUP_ROOT"/*/ 2>/dev/null | head -1 || true)"
LATEST="${LATEST%/}"

if [[ -z "$MODE" ]]; then
    if [[ -n "$LATEST" ]]; then
        echo "Latest backup: $LATEST"
        read -r -p "Restore it (r) or remove the widget completely (x)? [r/x] " ans
        case "${ans:-r}" in
            x|X) MODE="remove" ;;
            *)   MODE="restore" ;;
        esac
    else
        read -r -p "No backup found. Remove the widget completely? [y/N] " ans
        [[ "${ans:-n}" =~ ^[yY]$ ]] || { echo "Cancelled."; exit 0; }
        MODE="remove"
    fi
fi

if [[ "$MODE" = "restore" ]]; then
    [[ -n "$LATEST" ]] || { echo "✗ No backup in $BACKUP_ROOT"; exit 1; }
    echo "[+] Restoring $LATEST"
    rm -rf "$DST"
    # a backup from before the rename goes back under the id it was made with
    BID="$(grep -o '"Id": *"[^"]*"' "$LATEST/metadata.json" 2>/dev/null | sed 's/.*"\([^"]*\)"$/\1/')"
    cp -a "$LATEST" "$HOME/.local/share/plasma/plasmoids/${BID:-org.mooheda.atmosphere}"
else
    if [[ -d "$DST" ]]; then
        echo "[+] Removing $DST"
        rm -rf "$DST"
    else
        echo "[i] Nothing installed at $DST"
    fi
fi

# the Atmosphere wallpaper goes too (switch the desktop to another wallpaper type first)
rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/org.mooheda.atmosphere.svg"

for wp in org.mooheda.atmosphere.wallpaper org.xseti.atmosphere; do
    if [[ -d "$HOME/.local/share/plasma/wallpapers/$wp" ]]; then
        echo "[+] Removing the Atmosphere wallpaper - pick another wallpaper type in Desktop and Wallpaper settings"
        rm -rf "$HOME/.local/share/plasma/wallpapers/$wp"
    fi
done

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

echo "== Uninstall complete (backups kept in $BACKUP_ROOT) =="
