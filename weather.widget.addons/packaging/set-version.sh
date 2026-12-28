#!/usr/bin/env bash
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - set the version everywhere, on release day
#
#   packaging/set-version.sh 1.3.0            change every file that names the version
#   packaging/set-version.sh 1.3.0 --check    only say what would be changed
#
# Do it just before tagging: with a version that has no tag yet, building the Arch package from a clone can't
# find its download. What's new comes from packaging/next-version.txt, one line each (the Debian and
# Fedora change logs), and the "## Next version" heading in Changelog.md gets the version and date.
# Needs packaging/store/RELEASE_NOTES-<version>.md. Afterwards: commit, push, then tag v<version>.
# After the tag, put the new download's checksum in packaging/arch (see PKGBUILD).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
NEW="${1:-}"
[[ "$NEW" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
[[ -f "$HERE/store/RELEASE_NOTES-$NEW.md" ]] || { echo "✗ packaging/store/RELEASE_NOTES-$NEW.md is missing"; exit 1; }

python3 - "$ROOT" "$NEW" "${2:-}" <<'P'
import json, os, re, sys, time
root, new, check = sys.argv[1], sys.argv[2], sys.argv[3] == "--check"
W = os.path.join(root, "weather.widget.addons")
old = json.load(open(W + "/addons/metadata.json"))["KPlugin"]["Version"]
if old == new: sys.exit(f"✗ already at {new}")
who = "X-Seti (Mooheda) <keithvc1972.dev@gmail.com>"
lines = [l.strip() for l in open(W + "/packaging/next-version.txt") if l.strip()]
day = lambda f: time.strftime(f)
name = "plasma6-applets-atmosphere-weather"

def swap(path, *pairs):
    p = os.path.join(root, path); s = t = open(p, encoding="utf-8").read()
    for a, b in pairs:
        if t.count(a) < 1: sys.exit(f"✗ {path}: can't find {a!r} - nothing more was changed")
        t = t.replace(a, b, 1)
    print(("  would change " if check else "  changed ") + path)
    if not check: open(p, "w", encoding="utf-8").write(t)

def wrap(text, first, rest, width=76):
    out, line = [], first
    for w in text.split():
        if len(line) + len(w) > width: out.append(line.rstrip()); line = rest
        line += w + " "
    return "\n".join(out + [line.rstrip()])

print(f"{old} -> {new}")
for m in ("addons", "wallpaper-plugin"):
    swap(f"weather.widget.addons/{m}/metadata.json", (f'"Version": "{old}"', f'"Version": "{new}"'))
swap("README.md", (f"**Version:** {old}", f"**Version:** {new}"))
swap("Changelog.md", ("## Next version", f"## {new} - {day('%Y-%m-%d')}"))
swap("weather.widget.addons/packaging/arch/PKGBUILD", (f"pkgver={old}", f"pkgver={new}"))
swap(f"weather.widget.addons/packaging/rpm/{name}.spec", (f"Version:        {old}", f"Version:        {new}"),
     ("%changelog\n", f"%changelog\n* {day('%a %b %d %Y')} {who} - {new}-1\n" + "\n".join("- " + l for l in lines) + "\n\n"))
swap("weather.widget.addons/packaging/debian/changelog", (f"{name} ({old})",
     f"{name} ({new}) unstable; urgency=medium\n\n" + "\n".join(wrap(l, "  * ", "    ") for l in lines) + f"\n\n -- {who}  {day('%a, %d %b %Y %H:%M:%S %z')}\n\n{name} ({old})"))
P
[[ "${2:-}" = "--check" ]] || echo "Done. Look it over (git diff), commit and push, then:  git tag v$NEW && git push origin v$NEW"
