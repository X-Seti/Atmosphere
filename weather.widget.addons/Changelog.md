# Changelog - X-Seti Atmosphere Weather Widget

All notable changes to the Atmosphere weather widget (Weather Widget Plus + X-Seti additions).

## [2026-12-02]

### Fixed
- **Desktop effects never started for real rain or snow.** The weather is a plain JS object
  that the providers fill in place, so the `isRaining` / `isSnowing` bindings were worked out
  once (with empty data) and never again. Effects only ran in test mode, while the diary (which
  checks every 30 s) still logged "RAIN STARTED". Added `weatherTick`, bumped whenever new
  weather arrives, on a place change and every 30 s; the effect bindings (rain, snow, sun,
  day/night, intensity, wind, cloud cover) follow it.
- **Met.no: most rain and all snow went undetected.** Detection mixed OpenWeatherMap, WMO and
  old numbers in one function; Met.no's own symbol numbers for light rain (46), showers
  (5, 40, 41), snow (13, 49, 50, 8, 44, 45) and the thunder variants didn't match, and 32/34
  (heavy sleet/snow with thunder) counted as clear sky. New `WeatherMap.effectInfo(code,
  provider)` in `code/weatherMapping.js` has one table per provider (Met.no, Open-Meteo/WMO,
  OpenWeatherMap) with rain/snow/clear and intensity; effects and diary logging both use it.
  Sleet and rain-and-snow count as rain.
- **Day and night were swapped** for the desktop effects: providers store `isDay` as
  part-of-day (0 = day, 1 = night, as the icons use) but `checkIsDaytime()` read 0 as night.
- **Diary file with no log path set** went to a folder literally named `$HOME` (single quotes
  stop `$HOME` and `~` expanding), and "Open diary" opened a missing file. Paths starting with
  `~/` or `$HOME/` now work; each entry is written by one command (folder, header if new, entry)
  so nothing can run out of order; notes with quotes, `$`, or backticks are written as typed.
- "Save & open" could open the editor before the new entry was written.
- Rain sound: with sounds on and no sound file (none ship yet) it retried every second for as
  long as it rained. Now it only plays when `contents/sounds/rain.mp3` exists, stops when
  sounds are switched off or the widget is removed, and the stop command no longer kills itself.
- "Enable weather sounds" is greyed out ("coming in a later version") and sounds stay off
  whatever the saved setting, until sound files are included.

### Changed
- `install-exclude.txt`: files the widget doesn't load (`WeatherEffects.qml`,
  `weather_addon.qml`, `DemoEffects.qml`, `ConfigDemoEffects.qml`, `WaterPhysics.qml`) are no
  longer installed.

## [2026-11-27]

### Added
- Toggle for automatic rain/snow diary entries ("Auto-log rain/snow to diary" in the
  right-click menu, and "Automatically log rain/snow start and stop" in Settings > Diary).
  When off, rain/snow is not tracked or logged; notations and the daily popup still work.
  New config key `diaryAutoWeatherEvents` (default on).
- `update.sh` - syncs `addons/` to the installed widget, restarts plasmashell only if
  something changed; `--dry-run`, `--no-restart`.
- `install-exclude.txt` - dev-only files kept out of installs.
- `TODO.md` at the repository root.

### Changed
- `install-addon.sh` now installs the complete widget from `addons/` (plugin id
  `weather.widget.plus`) instead of patching the stock widget's `main.qml` with old snippets.
  The stock widget no longer needs to be installed first. The previous install is backed up
  to `~/.local/share/atmosphere-widget/backups/` (newest 5 kept).
- `uninstall-addon.sh` restores the latest backup or removes the widget.
- `verify-addon.sh` checks the full-widget install and whether it matches the repo.
- Switching rain/snow auto-logging (or the whole diary) on or off resets the saved
  precipitation state, so re-enabling never writes a stale RAIN/SNOW STARTED entry.
- README rewritten for the full-widget install; feature list shows real status.

### Removed
- Old duplicate widget copy `AtmosphereWidget-v1.0-Sunrise/` (superseded by `weather.widget.addons/addons/`).
- `contents/code/diary.js-old`, `contents/ui/gui/WeatherEffects.qml-back`.

### Known issues
- Dynamic wallpapers, ambient sounds and the "feels like" tooltip don't work yet - see TODO.md.

---

## [2026-10-25]

### Added
- Rain/snow transition logger: RAIN/SNOW STARTED and STOPPED are appended to the diary
  when detected (checked every 30 s against the provider's data).
- Daily reminder popup minute (`diaryAutoPopupMinute`) alongside the hour.

---

## [2026-10-17]

### Added
- Desktop atmosphere overlay (`DesktopAtmosphere.qml`): rain, snow, wind, sun, night dimming
  across the whole screen.
- Wet-glass rain mode with beads, reflections and rivulets.
- Test previews for rain / snow / sunshine / night dimming (settings and right-click menu).
- Hide effects for fullscreen windows and for an exclude list of apps
  (uses kdotool or xdotool).

---

## [2026-06-13]

### Fixed
- Installer: imports injected once only; correct `contents/` copy paths; auto-detects
  `weather.widget.plus` or `org.kde.weatherWidget-3`.
- Stock widget bug: backtick template literals in comments rejected by the QML parser.
- Diary popup respects `diaryAutoPopupEnabled` / `diaryAutoPopupHour`.

---

## [2026-01-28]


### Added
- Five distinct diary entry formats to choose from:
  - **Legacy** - Original multi-line format (preserves compatibility with existing logs)
  - **Compact** - Single-line format with dash separators and divider line
  - **Detailed** - Full day names with extended information
  - **Markdown** - Bullet-point format for markdown compatibility
  - **Alternative Date** - Month-first date ordering (e.g., "Sat, January 28, 2026")
- Live format preview in configuration panel showing example of selected layout
- Unified "Weather Diary" configuration tab combining all diary-related settings
- File path browser with directory auto-creation
- Safety checks to prevent log file overwriting (append-only mode)
- Proper date formatting with readable day and month names
- File header auto-creation for new diary files
- Enhanced error handling and logging

### Changed
- Consolidated diary settings from multiple tabs into single "Weather Diary" tab
- Moved log file path configuration from "Logging" tab to "Weather Diary" tab
- Updated dropdown from 3 to 5 layout options
- Improved date/time formatting across all layouts
- Enhanced ConfigDiary.qml with dynamic layout descriptions
- Updated main.xml configuration schema for better organization

### Fixed
- **Critical:** Fixed "Weather: undefined" bug appearing in both DiaryDialog window and log entries
  - Now properly handles missing weather condition data
  - Falls back to "N/A" when condition is unavailable
- **Critical:** Fixed "Show notation log" right-click menu option not working
  - Added missing `executable` parameter to `openLogFile()` function
  - Properly passes executable context from DiaryDialog
- **Critical:** Fixed potential log file overwrite issue
  - Changed from single `>` to double `>>` append operator
  - Added file existence checks before writing
- Fixed date format showing ISO format (YYYY-MM-DD) instead of readable format
- Fixed missing null checks for weather data fields
- Fixed configuration options not appearing in settings panel
- Fixed ConfigDiary not being registered in config.qml

### Removed
- Separate "Logging" configuration tab (merged into "Weather Diary")
- Redundant ConfigLogs.qml file (functionality merged into ConfigDiary.qml)

---

## [Version 10] - 2025-01-25

### Initial Release
- Basic diary logging functionality
- Right-click menu for adding weather notations
- Automatic daily popup reminders
- Basic text editor integration (Kate, Pluma, Custom)
- Temperature, humidity, pressure, and weather condition logging
- Manual note entry support

---

## Format Examples

### Legacy Format (Layout 0)
```
Sat, 24 Jan 2026
Weather: Overcast
Temperature: 6°C
Humidity: 87%
Pressure: 976 hPa

Notes: User notes here

```

### Compact Format (Layout 1)
```
Sat, 24 Jan 2026 12:25 - Weather: Overcast
Temperature: 6°C - Humidity: 87% - Pressure: 976 hPa

Notes: User notes here

-----

```

### Detailed Format (Layout 2)
```
Wednesday, 28 January 2026 12:25 - Weather: Overcast
Temperature: 6°C - Humidity: 87% - Pressure: 976 hPa

Notes: User notes here

```

### Markdown Format (Layout 3)
```
Sat, 24 Jan 2026 22:54
* Weather: Overcast
* Temperature: 6°C
* Humidity: 87%
* Pressure: 976 hPa

Notes: User notes here

```

### Alternative Date Format (Layout 4)
```
Sat, January 28, 2026 15:14
Weather: Overcast
Temperature: 6°C
Humidity: 87%
Pressure: 976 hPa

Notes: User notes here

```

---

## Configuration Changes

### Files Modified
- `contents/code/diary.js` - Date formatting, 5 layouts, safety checks
- `contents/ui/config/ConfigDiary.qml` - Unified settings panel with 5 layouts
- `contents/ui/gui/DiaryDialog.qml` - Fixed undefined condition handling
- `contents/ui/config.qml` - Added Weather Diary tab, removed Logging tab
- `config/main.xml` - Reorganized configuration groups

### Files Added
- None (all changes are modifications to existing files)

### Files Removed
- `contents/ui/config/ConfigLogs.qml` - Merged into ConfigDiary.qml

---

## Upgrade Notes

### From Version 10 to 2026-01-28
- Existing logs will be preserved (append-only mode ensures no data loss)
- Default layout is set to "Legacy" (Layout 0) to maintain compatibility
- Log file path setting has moved from "Logging" tab to "Weather Diary" tab
- All previous diary entries remain readable and unchanged
- Configuration will automatically migrate to new schema

---

## Known Issues
- None currently

---

## Credits
- **X-Seti Addon:** X-Seti (2025)
- **Weather Widget Plus:** Martin Kotelnik (Original widget)
- **License:** GNU General Public License v2.0 or later

---

## Support
For bug reports and feature requests, please refer to the project documentation.
