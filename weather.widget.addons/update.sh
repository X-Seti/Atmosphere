#!/usr/bin/env bash
# X-Seti - Nov 2026 - Atmosphere weather widget updater
#
# Syncs addons/ from this repo to the installed widget, and wallpaper-plugin/ to the installed
# Atmosphere wallpaper (install-wallpaper.sh), without prompts or backups (the repo is your
# history). Restarts plasmashell only if something changed.
#
# Usage:
#   ./update.sh              update and restart plasmashell if needed
#   ./update.sh --dry-run    show what would change
#   ./update.sh --no-restart copy files only
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/addons"
EXCLUDE_FILE="$HERE/install-exclude.txt"
DST="$HOME/.local/share/plasma/plasmoids/org.mooheda.atmosphere"
DRY_RUN=0
RESTART=1

for arg in "$@"; do
    case "$arg" in
        --dry-run|-n) DRY_RUN=1 ;;
        --no-restart) RESTART=0 ;;
        -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg"; exit 1 ;;
    esac
done

echo "== Atmosphere weather widget update =="

# an install under the old id (weather.widget.plus): move it over (once), then install fresh
if [[ "$DRY_RUN" = 0 ]] && "$HERE/migrate-old-id.sh" --check >/dev/null 2>&1; then
    "$HERE/migrate-old-id.sh"
    mkdir -p "$DST"
fi
if [[ ! -d "$DST" ]]; then
    echo "✗ Not installed at $DST - run ./install-addon.sh first"
    exit 1
fi
command -v rsync >/dev/null 2>&1 || { echo "✗ rsync is required"; exit 1; }

OPTS=(-a --delete --delete-excluded --itemize-changes --exclude-from="$EXCLUDE_FILE")
[[ "$DRY_RUN" = 1 ]] && OPTS+=(--dry-run)

CHANGES="$(rsync "${OPTS[@]}" "$SRC/" "$DST/" | grep -v '^\.d' || true)"
[[ -n "$CHANGES" ]] && echo "$CHANGES" | awk '{ if ($1 ~ /^\*deleting/) print "    - " $2; else print "    ~ " $2 }'

# the Atmosphere wallpaper plugin (shares the effect layers and rain images)
WP_ARGS=()
[[ "$DRY_RUN" = 1 ]] && WP_ARGS+=(--dry-run)
WP_OUT="$("$HERE/install-wallpaper.sh" "${WP_ARGS[@]}")"
echo "$WP_OUT" | grep -v '^WALLPAPER-CHANGED$' || true
if echo "$WP_OUT" | grep -q '^WALLPAPER-CHANGED$'; then
    CHANGES="${CHANGES}${CHANGES:+$'\n'}wallpaper"
fi

if [[ -z "$CHANGES" ]]; then
    echo "✅ Already up to date."
    exit 0
fi

if [[ "$DRY_RUN" = 1 ]]; then
    echo ""
    echo "(dry-run) Would update $(echo "$CHANGES" | wc -l) item(s) and restart plasmashell."
    exit 0
fi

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
    echo "✅ Update complete."
else
    echo "✅ Files updated (--no-restart: restart plasmashell to load them)."
fi
