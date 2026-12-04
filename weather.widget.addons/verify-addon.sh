#!/usr/bin/env bash
# X-Seti - Nov 2026 - Atmosphere weather widget verifier
#
# Checks the installed widget matches this repo and has the Atmosphere parts.
# Exit code 0 = OK, 1 = problems found.

HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/addons"
EXCLUDE_FILE="$HERE/install-exclude.txt"
DST="$HOME/.local/share/plasma/plasmoids/org.mooheda.atmosphere"
fail=0

ok()  { echo "  ✓ $*"; }
bad() { echo "  ✗ $*"; fail=1; }

echo "=== Atmosphere weather widget verifier ==="

echo "[1] Install location"
if [[ -d "$DST" ]]; then ok "$DST"; else bad "not installed at $DST (run ./install-addon.sh)"; echo "=== Verification FAILED ==="; exit 1; fi
grep -q '"Id": *"org.mooheda.atmosphere"' "$DST/metadata.json" 2>/dev/null && ok "metadata.json id org.mooheda.atmosphere" || bad "metadata.json missing or wrong id"

echo "[2] Atmosphere files"
for f in contents/code/diary.js contents/ui/gui/DiaryDialog.qml contents/ui/gui/DesktopAtmosphere.qml \
         contents/ui/config/ConfigDiary.qml contents/ui/config/ConfigEffects.qml contents/config/main.xml; do
    [[ -f "$DST/$f" ]] && ok "$f" || bad "missing $f"
done

echo "[3] Config schema"
for k in diaryLoggingEnabled diaryAutoWeatherEvents desktopAtmosphereEnabled glassModeEnabled; do
    grep -q "name=\"$k\"" "$DST/contents/config/main.xml" 2>/dev/null && ok "$k" || bad "main.xml has no $k"
done

echo "[4] main.qml"
n=$(grep -c 'import "../code/diary.js" as Diary' "$DST/contents/ui/main.qml" 2>/dev/null); n=${n:-0}
[[ "$n" = 1 ]] && ok "diary import (once)" || bad "diary import found $n times"
grep -q 'function checkPrecipitationTransition' "$DST/contents/ui/main.qml" && ok "rain/snow logger present" || bad "rain/snow logger missing"

echo "[5] In sync with repo"
if command -v rsync >/dev/null 2>&1 && [[ -d "$SRC" ]]; then
    diffs="$(rsync -a --delete --delete-excluded --dry-run --itemize-changes --exclude-from="$EXCLUDE_FILE" "$SRC/" "$DST/" | grep -v '^\.d' || true)"
    if [[ -z "$diffs" ]]; then ok "installed copy matches addons/"
    else
        echo "  ! $(echo "$diffs" | wc -l) difference(s) - run ./update.sh:"
        echo "$diffs" | head -10 | awk '{print "      " $2}'
    fi
else
    echo "  (skipped: rsync or addons/ not available)"
fi

if [[ $fail -eq 0 ]]; then echo "=== Verification OK ==="; else echo "=== Verification FAILED ==="; fi
exit $fail
