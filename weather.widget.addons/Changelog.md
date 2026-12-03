# Changelog - X-Seti Atmosphere Weather Widget

All notable changes to the Atmosphere weather widget (Weather Widget Plus + X-Seti additions).

## [2026-12-03] - Clouds, the real sun, planets, meteors, aurora, eclipses, rainbows, wildlife, fireworks

### Added
- **Drifting clouds** (`gui/SkyExtras.qml`, `effects/sky/clouds.frag`): as much of the sky covered
  as the forecast cloud cover, drifting with the wind's direction and speed, lit by the sun (warm
  at sunrise and sunset) or the moon, dark at night; their **shadows** pass over the wallpaper in
  sunshine. Over windows (no Atmosphere wallpaper) they're only faint wisps.
- **The sun where it really is**: its glow, the sun beams and the sunrise/sunset glow follow its
  real position and height; night falls with real twilight (darkening as the sun sinks to 6
  degrees below the horizon, dark by 12).
- **Astronomy** (`weatherMapping.js`): the sun (Meeus, of date), a better moon (main
  perturbations) and the planets (Paul Schlyter's method) - within 0.1 degrees of PyEphem;
  the sidereal time now uses the standard formula (the old constant was 0.3 degrees off).
- **Planets**: Venus (in twilight), Mars, Jupiter and Saturn where they really are, as steady
  points sized by brightness.
- **Shooting stars**: about six an hour on dark clear nights; up to ~150 an hour during the big
  showers (Quadrantids, Lyrids, Eta Aquariids, Perseids, Draconids, Orionids, Leonids, Geminids,
  Ursids), with the odd green fireball; moonlight hides the faint ones.
- **Aurora** (`effects/sky/aurora.frag`): folding green curtains with violet tops when a
  geomagnetic storm reaches your geomagnetic latitude - the planetary K-index is fetched from
  NOAA's Space Weather Prediction Center every 30 minutes.
- **Eclipses**: NASA's eclipse list for 2026-2030; how much of the sun the moon covers where you
  are is worked out from their positions (the sky darkens, the corona shows when total); in a
  lunar eclipse the moon goes dark and coppery red.
- **Rainbow**: opposite a low sun (under 42 degrees) after rain, or in light rain with sun -
  primary and faint secondary bows at their real 42 / 51 degree radii.
- **Hail** (Open-Meteo / OpenWeatherMap report it) bouncing off the bottom of the screen; **sleet**
  (wet flakes in the rain); **freezing rain** (or rain below 0 C) glazes the screen edges with clear
  ice and little icicles.
- **Heat shimmer** low on the wallpaper at 28 C and up (`effects/sky/shimmer.frag`); **morning
  dew** on the glass after a clear, damp night; **steam** rising when the sun comes out after rain.
- **Living things** (`gui/LifeLayer.qml`): bird flocks at dawn and dusk, a starling murmuration at
  dusk in winter, swifts on summer evenings, bats at dusk on warm evenings, and butterflies (10
  species, `tools/make_life_assets.py`) and bees on warm sunny calm days.
- **Fireworks** on Bonfire Night (UK), New Year's Eve (a barrage at midnight), the 4th of July
  (USA) and Canada Day; **holiday touches**: a Halloween evening glow with bats, Christmas fairy
  lights along the top from 18 December, and a sleigh crossing the moon on Christmas Eve.
- On/off for each in Desktop Effects > More effects, and 20 new test previews.

### Fixed
- The "Warnings" and "Rain coming" switches were ignored (always on).

## [2026-12-03] - Idle: wet everything

### Added
- **When you're away** (Settings > Desktop Effects, on by default, after 3 minutes): while it
  rains or snows and the computer is left alone, a click-through layer above everything
  (`gui/IdleWet.qml`, "Weather Atmosphere Idle") covers windows, icons and panels: rain turns a
  screenshot of the screen into wet glass (frost, lens drops, wiped channels); snow mists it
  and falls in front. Moving the mouse removes it within a second; the screenshot (Spectacle,
  background capture, in `$XDG_RUNTIME_DIR`) is deleted. Skipped for fullscreen / excluded
  apps and while something inhibits the screen saver. Test preview: "Test idle wet screen".
- `code/window-watch.py`: the KWin script reports mouse movement and window activation;
  the helper writes `$XDG_RUNTIME_DIR/atmosphere-idle.json` (last activity, screen-saver
  inhibit) and adds keyboard activity where `GetSessionIdleTime` works (X11). It also keeps the
  idle layer above everything.

### Fixed
- Fog no longer shows a repeating tile pattern or dark bands: a smoother fog texture drawn
  3-5x larger in two banks at scales that don't line up, plus thicker fog near the ground.
  The frost edge keeps its own rougher noise (`effects/sky/noise.png`).
- Effects no longer linger after a test preview: for two minutes after switching "Force
  effect" back to Off, fog, frost, sun, mist and the wet glass clear in seconds instead of minutes.
- Autumn leaves are real leaves, in three regional sets of 30 (`effects/sky/leaves/uk|us|ca/`,
  made by `tools/make_leaf_assets.py`): UK & Europe (English oak, sycamore, horse chestnut,
  beech, silver birch, ash, hawthorn, field maple, lime, hazel, rowan, sweet chestnut), USA (red
  and white oak, red and sugar maple, sweetgum, tulip tree, sassafras, hickory, aspen, American
  sycamore, dogwood, ginkgo, elm, birch) and Canada (mostly sugar and red maple, with silver
  maple, trembling aspen, paper birch, red oak, basswood, ash, beech, elm, willow, mountain ash).
  The set follows your weather location (Settings > Desktop Effects > Autumn leaves to choose
  one). They fall in sizes from small to large, spinning and tumbling over.
- Spring blossom is real blossom: 30 kinds falling together (`effects/sky/petals/`, made by
  `tools/make_petal_assets.py`) - pink cherry, double cherry, almond, plum, peach, crab apple and
  magnolia; white apple, pear, blackthorn, hawthorn, white cherry, star magnolia, elderflower,
  horse chestnut and dogwood; blue and lilac ceanothus, wisteria, jacaranda, lilac and foxglove
  tree - single petals and whole flowers, tumbling like the leaves.
- Snow: 30 kinds of flake (`effects/sky/snow/`, `tools/make_snow_assets.py`) - soft fluffy
  clumps and graupel for most small flakes, star and ferny dendrite crystals, sectored and
  hexagonal plates, needles, columns and aggregates for the bigger, nearer ones; they turn as
  they fall, and near flakes fall faster.
- Icicles: 30 shapes (`effects/ice/`, `tools/make_ice_assets.py`) - needles, carrots, cones,
  rippled and bumpy ones, twins, some with a drop at the tip - growing longer and thicker as they
  freeze, up to about 50 px.
- Rain: 30 drop outlines on the glass instead of 8 (round, oval, flattened, teardrop, running,
  lopsided, merged pairs and triplets, satellite droplets) and 30 falling rain streaks when the
  glass is off, with more of them in heavy rain (`tools/make_rain_assets.py`).
- **Night** (Settings > Desktop Effects > Night): Darkness (default 75%) - with the Atmosphere
  wallpaper the night can be close to black; Colour fades (default 85%) - the wallpaper goes
  towards black and white with a faint blue-grey cast; Gets dark: after sunset like real
  twilight (new default) or gradually, darkest around midnight; a bright moon on a clear night
  lightens it a little. Over windows (overlay, no wallpaper) the darkness stays at most 45%.
- Effects start in the right state: no slow 20 s fade from "daytime" when the widget or the
  wallpaper starts at night.
- *Preview in daylight* (next to Force effect, on by default): every test preview shows in
  daylight - rain, snow, thunder, icicles and the rest no longer look dark when you test at
  night - except the night previews (night dimming, moon and stars, summer night). Untick it to
  see a preview at the real time of day.
- Fixed: with Dynamic Wallpapers on, the widget could switch the desktop's wallpaper type from
  Atmosphere back to plain "Image" at every login or plasmashell restart (it starts a few seconds
  before the wallpaper reports in, and then used `plasma-apply-wallpaperimage`, which changes the
  type). It now checks Plasma's desktop settings and never does that while a desktop uses the
  Atmosphere wallpaper - so the night blur, colour fade and full darkness, which only the
  wallpaper can do, stay on.
- **Night, darker and softer**: default darkness 85%; new *Wallpaper blur* (default 40%) - the
  picture goes out of focus at night while the moon and stars stay sharp; new *Icons dimmed*
  (default 30%) - a faint click-through layer (`gui/NightDim.qml`, "Weather Atmosphere Dim") that
  the KWin script keeps just above the desktop and below every window, so the desktop icons dim
  with the night but windows and panels don't (with the Atmosphere wallpaper).
  The moon and stars are drawn on that layer, above the dimming, so they stay bright (the
  wallpaper leaves them out while it's in use).
- **Fireflies** flash like real ones - a short burst of light every 3-7 s each, some double -
  in a soft glow, thickest low down near the "ground"; *Fireflies* setting for how many (5-120,
  default 30). They show on warm summer nights on top of the night darkness and blur.
- **Wind shows what it carries** instead of thin grey lines (which looked like glitches,
  especially at night): in a breeze (5 m/s and up, no rain or snow) dust specks and puffs,
  dandelion and thistle fluff, twigs, grass, straw and bits of leaf tumble across with the
  gusts - 30 kinds (`effects/sky/debris/`, made by `tools/make_debris_assets.py`), with your
  region's leaves in autumn and blossom petals in spring; fewer at night. On/off in More effects.
- **The moon where it really is**: its position is worked out for your place and time
  (`moonSky()` in `weatherMapping.js`, low-precision formulas from Meeus' "Astronomical
  Algorithms", within about a degree of PyEphem). The desktop is the half of the sky you face -
  south, or north south of the equator - with the east horizon on one side and the west on the
  other, 180 degrees between; the moon rises on the east side, climbs as high as it really does
  and sets on the west, about 50 minutes later each day. It shows by day too (paler), and is
  turned so its lit side faces the sun.
- **A realistic moon**: 24 phase images (`effects/sky/moon/`, made by
  `tools/make_moon_assets.py`) drawn from real lunar geography - the maria in their places,
  Tycho and Copernicus with their rays, Aristarchus, Kepler, dark-floored Plato and Grimaldi,
  craters with relief along the terminator, a soft terminator, earthshine on a crescent's dark
  side - with a glow that grows with the phase.
- Severe-weather edge glow settings (Desktop Effects > More effects, under Warnings): glow
  width 10-300 px (default 70), strength 10-100% (default 55%), colour red / amber / yellow,
  and pulse on or off.
- Changing the test preview clears the settled snow, icicles, drips and puddles at once (they
  used to stay as a line along the bottom of the screen and melt over minutes); a test also no
  longer counts as real wet weather for growing icicles.

## [2026-12-02] - Sky, water and ice, seasons, notifications

### Added
- **Sky and air** (`gui/SkyLayers.qml`, shared by the overlay and the wallpaper): fog drifting in
  two layers; ice ferns creeping in from the screen edges when it's freezing (`effects/sky/frost.frag`);
  lightning flashes and bolts in thunderstorms; sun beams from the sun's position and a soft
  sunrise / sunset glow (replaces the old hard-edged glint); a grey tint on overcast days; stars
  and the moon with its real phase on clear nights; a red edge glow for severe weather; a faint
  mist when rain or snow is forecast next.
- **Seasons**, hemisphere-aware from the place's latitude: autumn leaves, spring petals,
  fireflies on summer nights at 12 C or warmer.
- **Water and ice** on the window layer (`gui/SnowCaps.qml`): drips from window bottoms after rain,
  icicles that grow when it freezes after wet weather (melt, drip, fall off when a window moves),
  puddles with ripples along the screen bottom or a bottom panel; strong wind blows snow off.
- **Wallpaper**: window shadows in sunshine at the sun's angle; picture desaturated on overcast
  days; rain on glass pulses with Global Player's bass; works as a lock screen wallpaper.
- **Notifications** (Settings > Desktop Effects > Notifications, off by default): rain/snow
  coming, severe weather, freezing, fog - via `notify-send`, once per event, 3-hour quiet period.
- "More effects" switches for every new effect, and test previews: fog, frost, thunderstorm,
  sunrise, sunset, overcast, moon, autumn, spring, summer night, severe glow, rain coming,
  icicles, windy snow (frost and icicles grow fast in test mode).
- `weatherMapping.js`: `effectInfo()` also reports fog / thunder / severe; `moonPhase()`, `season()`.
- `install-wallpaper.sh` copies `SkyLayers.qml` and `effects/sky/` and compiles its shader.

## [2026-12-02] - Settling snow

### Added
- **Snow settles on windows, panels and the bottom of the screen** (Settings > Desktop Effects,
  on by default): a transparent, click-through layer above windows (`gui/SnowCaps.qml`) builds
  uneven drifts on the parts of window tops you can see (not where another window covers the
  edge), on top of a bottom panel, or along the screen bottom when there's no panel there.
  Moving, resizing or closing a window knocks its snow off in falling clumps; when the snow stops
  it melts over several minutes. Desktop icons can't hold snow - Plasma doesn't say where they are.
- `code/window-watch.py`: the KWin script now also reports every visible window and panel on the
  current desktop in stacking order (`$XDG_RUNTIME_DIR/atmosphere-windows.json`, written at most
  every 80 ms while dragging), and keeps the snow layer above other windows, full screen and out of
  the taskbar / window switcher. The helper is shared by the snow layer and the overlay and stays
  running for the session (it stops with plasmashell).

## [2026-12-02] - Atmosphere wallpaper, rain on glass

### Added
- **Atmosphere wallpaper plugin** (`wallpaper-plugin/`, installed to
  `~/.local/share/plasma/wallpapers/org.xseti.atmosphere` by `install-wallpaper.sh`, which
  `install-addon.sh` and `update.sh` now call). Choose it as the wallpaper type in Desktop and
  Wallpaper settings and pick your picture there. It draws all the weather effects *under* the
  desktop icons, widgets and panels, so they stay sharp. Gets the weather from the widget via
  `$XDG_RUNTIME_DIR/atmosphere-weather.json` (written every few seconds when it changes) and
  answers with a heartbeat, so the widget hides its own full-screen overlay while it's in use.
- **Rain on glass** (wallpaper + "Turn desktop into wet glass"): each drop is a lens showing your
  picture upside down and shrunk (`effects/rain/droplens.frag`); the glass frosts - the picture
  blurred - and gathers thousands of tiny droplets; running drops wipe partly clear, wavy channels
  that mist over again in about a minute (`effects/rain/glass.frag`).
- **Frost**, **Drop brightness** and **Drop contrast** in the widget's Settings > Desktop Effects
  (under "Turn desktop into wet glass"): brightness/contrast -50 to +50 with reset, change the
  raindrops (lens, rim, glint) only. The widget sends them to the wallpaper; drop brightness and
  contrast also apply to the overlay window.
- The Desktop Effects and Diary settings pages scroll (scrollbar and mouse wheel), like the
  other pages.
- Realistic drop images: mostly clear, dark refraction rim, light gathered low inside, one sharp
  glint, 8 irregular shapes (some merged pairs); dense tileable condensation texture.
  Made by `tools/make_rain_assets.py` (numpy + Pillow).
- Shaders are recompiled with your own Qt's `qsb` at install time when available
  (Arch: `qt6-shadertools`); the bundled `.qsb` files are the fallback.
- Dynamic wallpapers hand their picture to the Atmosphere wallpaper when it's in use
  (`atmosphere-dynamic-image`) instead of `plasma-apply-wallpaperimage`, which would switch the
  desktop back to the plain image wallpaper.

### Changed
- The effects moved from `DesktopAtmosphere.qml` into `gui/AtmosphereLayers.qml`, shared by the
  overlay window and the wallpaper. `DesktopAtmosphere.qml` is now the window plus the
  hide-for-apps logic.

### Fixed
- Wet-glass drops teleporting: when a drop was absorbed by another, the physics loop carried on
  and wrote its position into the next drop in the list (which then jumped, and painted a long
  stray channel). Running drops also wandered sideways too much.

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
- Rain looked upside down: wet-glass drops drew their trail below them (ahead of where they
  were going); it is now above them, fading towards where the drop started. Streak rain now has
  a bright head and a faded tail, leaning along its path.
- Wind pushed rain streaks, snow and wind gusts the wrong way (a west wind blew them left);
  wet glass already had it right. Wind gusts stay horizontal instead of turning vertical in
  north/south winds.
- Rain sound: with sounds on and no sound file (none ship yet) it retried every second for as
  long as it rained. Now it only plays when `contents/sounds/rain.mp3` exists, stops when
  sounds are switched off or the widget is removed, and the stop command no longer kills itself.
- "Enable weather sounds" is greyed out ("coming in a later version") and sounds stay off
  whatever the saved setting, until sound files are included.

### Added
- **Midnight dimming**: the night dim now grows from nothing at sunset to its deepest around
  midnight and fades before sunrise, using the provider's sunrise/sunset (fixed 06:00/20:00
  without them); a little darker under heavy cloud. "Test night dimming" shows the deepest level.
- **Dynamic wallpapers work**: the old `plasmoid-set-wallpaper` command didn't exist. Now uses
  Plasma's `plasma-apply-wallpaperimage`; each period's image is darkened with ImageMagick by its
  shade factor, more towards midnight, and 10% for rain/snow/heavy cloud (steps of 5%), cached in
  `~/.cache/atmosphere/` (newest 12 kept). Re-applied only when the period, image or shade changes.
- **"Use sunrise/sunset"** now sets the wallpaper periods: morning sunrise-12:00, afternoon
  12:00 to 90 min before sunset, evening until an hour after sunset, then night.
- **"Feels like" tooltip** works: apparent temperature (Steadman / BoM) from temperature,
  humidity and wind for every provider; the option no longer depends on the effects switch.
- **Hide effects for excluded and fullscreen apps on Wayland**: new `code/window-watch.py`
  loads a small KWin script that reports the active window and fullscreen state (one copy per
  session, stops with plasmashell). Falls back to `kdotool` / `xdotool` when KWin scripting
  isn't available. New "Hide effects while a fullscreen app is focused" checkbox; with the
  exclude list switched off, excluded apps no longer hide the effects.

### Changed
- `install-addon.sh` checks for python-dbus/python-gobject, ImageMagick and
  `plasma-apply-wallpaperimage` instead of xdotool/kdotool.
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
