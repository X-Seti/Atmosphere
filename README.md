# Atmosphere Weather Widget - X-Seti

Weather Widget Plus for KDE Plasma 6 with a living atmosphere: a weather diary,
rain/snow/sun effects across the desktop, and wet-glass rain.

Everything lives in `weather.widget.addons/addons/`, a complete widget (plugin id
`weather.widget.plus`, based on Weather Widget Plus 4.4). The installer copies it over
any existing Weather Widget Plus, so the stock widget does **not** need installing first.

![samples](weather.widget.addons/tools/samples.webp)

## Features

| Feature | Status |
|---|---|
| Weather from met.no / Open-Meteo / OpenWeatherMap, meteogram, panel + tray layouts | Done (upstream) |
| Weather diary: notations with current weather, 5 entry formats, open in editor | Done |
| Daily diary reminder popup at a chosen time | Done |
| Auto-log rain/snow start and stop to the diary (toggle in right-click menu / settings) | Done |
| Desktop atmosphere: rain, snow, wind, sun glint, night dimming | Done |
| Wet-glass rain (beads, reflections, rivulets) | Done |
| Test previews for rain / snow / sun / night | Done |
| Hide effects for fullscreen apps or an exclude list | Done |
| Theme-aware (light/dark) | Done |
| Dynamic wallpapers by time/weather | Not working - see [TODO](TODO.md) |
| Ambient weather sounds | Not working - see [TODO](TODO.md) |
| "Feels like" hover tooltip | Not done - see [TODO](TODO.md) |

## Install

```bash
git clone https://github.com/X-Seti/Atmosphere
cd Atmosphere/weather.widget.addons
./install-addon.sh
```

Then right-click the desktop or panel > **Add Widgets** > **Weather Widget Plus**.

The installer backs up any existing `~/.local/share/plasma/plasmoids/weather.widget.plus`
to `~/.local/share/atmosphere-widget/backups/<date>/` (newest 5 kept), installs the widget,
clears Plasma's QML cache and restarts plasmashell. Use `--no-restart` to skip the restart.

## Update (after `git pull` or local edits)

```bash
cd weather.widget.addons
./update.sh              # sync changes, restart plasmashell only if something changed
./update.sh --dry-run    # show what would change
./update.sh --no-restart
```

## Check / uninstall

```bash
./verify-addon.sh        # checks the install and whether it matches the repo
./uninstall-addon.sh     # restore the latest backup, or remove the widget
```

Uninstalling never touches your diary file.

## Weather diary

Settings > **Diary**:

- Diary file (default `~/weather_diary.txt`), always appended, never overwritten
- Entry format: Legacy, Compact, Detailed, Markdown, Alternative Date
- Editor for "Show notation log": Kate, Pluma or a custom command
- Daily reminder popup at a set hour and minute
- **Automatically log rain/snow start and stop**: turn off to stop the automatic
  RAIN/SNOW STARTED and STOPPED entries. Also a tick-box in the widget's right-click menu
  ("Auto-log rain/snow to diary"). Your own notations and the daily popup are unaffected.

Right-click menu: **Add a weather notation**, **Show notation log**, the auto-log toggle,
effect previews, and desktop atmosphere / wet glass / exclude-list toggles.

## Requirements

- KDE Plasma 6
- `rsync` (installer)
- Optional: `kdotool` (Wayland) or `xdotool` (X11) for the exclude-apps list;
  Kate or Pluma, or set a custom editor, for opening the diary

## Repository layout

```
weather.widget.addons/
  addons/                 the complete widget (installed as weather.widget.plus)
  install-addon.sh        install / reinstall with backup
  update.sh               quick sync from repo to installed widget
  verify-addon.sh         check the install
  uninstall-addon.sh      restore backup or remove
  install-exclude.txt     dev-only files not installed
  Changelog.md
  docs/                   icon mapping, water physics notes, original upstream README
  tools/                  plasmareset, daily_logger.py, ds
TODO.md
functions_documentation.md
```

## Credits

Based on Weather Widget Plus by Tully Turk, Kate Buckley and Martin Kotelnik
(https://github.com/tully-t/weather-widget-plus, https://github.com/blackadderkate/weather-widget-2).
Atmosphere additions by X-Seti. GPL v2 or later.
