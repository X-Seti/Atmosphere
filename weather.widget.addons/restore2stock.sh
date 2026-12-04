#!/usr/bin/env bash
# X-Seti (Mooheda) - put the stock Weather Widget Plus back (from a copy of it at $SRC).
# Atmosphere now has its own id (org.mooheda.atmosphere), so the stock widget and Atmosphere can
# both be installed; this only refreshes the stock one. To remove Atmosphere: ./uninstall-addon.sh

SRC="$HOME/GitHub/Atmosphere/weather.widget.plus"
DST="$HOME/.local/share/plasma/plasmoids/weather.widget.plus"

echo "== Restoring widget to stock =="

rsync -av --delete "$SRC/" "$DST/"

echo "[+] Clearing Plasma cache..."
rm -rf ~/.cache/plasma* ~/.cache/org.kde.plasma.*

kquitapp6 plasmashell || true
sleep 2
plasmashell &

echo "== Restore complete =="
