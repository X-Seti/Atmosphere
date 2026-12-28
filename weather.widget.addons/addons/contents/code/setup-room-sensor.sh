#!/usr/bin/env bash
# X-Seti - Dec 2026 - Atmosphere: set up the room temperature sensor (Tuya / Smart Life, WiFi)
#
# Makes a small Python folder of its own in ~/.local/share/atmosphere-widget/room-sensor, a
# ~/.local/bin/room-sensor command, then asks for your Smart Life User Code and shows a QR code to scan.
# Usage: bash setup-room-sensor.sh            install and set up
#        bash setup-room-sensor.sh --update   only refresh the program (keeps your sensor)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/room-sensor.py"
DIR="$HOME/.local/share/atmosphere-widget/room-sensor"
mkdir -p "$DIR" "$HOME/.local/bin"
install -m644 "$SRC" "$DIR/room-sensor.py"
[ -x "$DIR/venv/bin/python" ] || python3 -m venv "$DIR/venv"
"$DIR/venv/bin/pip" install -q tinytuya tuya-device-sharing-sdk qrcode
printf '#!/bin/sh\nexec "%s/venv/bin/python" "%s/room-sensor.py" "$@"\n' "$DIR" "$DIR" > "$HOME/.local/bin/room-sensor"
chmod 755 "$HOME/.local/bin/room-sensor"
[ "${1:-}" = "--update" ] || "$HOME/.local/bin/room-sensor" setup
