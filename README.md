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
| Desktop atmosphere: rain, snow, wind, sun glint - 30 kinds each of snowflake, raindrop, rain streak, icicle, leaf (per region) and blossom | Done |
| Midnight dimming: none at sunset, deepest around midnight, gone by sunrise (real sun times) | Done |
| Wet-glass rain (beads, reflections, rivulets) | Done |
| Atmosphere wallpaper: effects under the icons and panel; rain on glass bends your picture, frosts it, and running drops wipe clear channels | Done |
| Snow settles on window tops, the panel and the screen bottom; knocked off when a window moves, melts afterwards | Done |
| Sky and air: fog, frosted screen edges, lightning, sun beams and sunrise/sunset glow, grey overcast days, moon (real phase) and stars | Done |
| Water and ice: drips from window bottoms, icicles, puddles with ripples, wind that blows snow off and rain sideways | Done |
| Seasons (hemisphere-aware): autumn leaves, spring petals, summer-night fireflies | Done |
| Severe-weather edge glow, "rain coming" mist, optional notification popups | Done |
| Wallpaper extras: window shadows in sunshine, overcast desaturation, rain that pulses with Global Player's bass, lock screen | Done |
| Drifting clouds and their shadows, the sun and moon at their real places, planets, shooting stars (meteor showers), aurora (live NOAA data), solar and lunar eclipses, rainbows | Done |
| Hail, sleet, freezing-rain glaze, heat shimmer, morning dew, steam after rain | Done |
| Birds, murmurations, swifts, bats, butterflies and bees; fireworks and holiday touches on the right dates | Done |
| Idle: after a while with no input, rain/snow cover everything (windows, icons, panels) until you move the mouse | Done |
| Test previews for every effect (rain, snow, fog, frost, thunder, sunrise, moon, seasons, ...) | Done |
| Hide effects for fullscreen apps or an exclude list (Wayland and X11, through KWin) | Done |
| Theme-aware (light/dark) | Done |
| Dynamic wallpapers: morning / afternoon / evening / night images, darkened for the time of day, towards midnight and for rain/snow/heavy cloud | Done |
| "Feels like" temperature in the hover tooltip | Done |
| Ambient weather sounds | Planned - option shown but switched off until sounds are included |

## Install

```bash
git clone https://github.com/X-Seti/Atmosphere
cd Atmosphere/weather.widget.addons
./install-addon.sh
```

Then right-click the desktop or panel > **Add Widgets** > **Weather Widget Plus**.

For the effects to sit *under* your desktop icons and panel (and for rain on glass), also
right-click the desktop > **Desktop and Wallpaper** > Wallpaper type **Atmosphere**, and choose
your picture there. The installer puts the wallpaper plugin in place for you
(`./install-wallpaper.sh` does just that part).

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

## Atmosphere wallpaper

A wallpaper plugin that shows your picture with the widget's live weather on it. Because Plasma
draws icons, desktop widgets and panels on top of the wallpaper, they always stay sharp. Settings
(Desktop and Wallpaper): picture, positioning, background colour. Frost and drop brightness /
contrast are in the weather widget: Settings > Desktop Effects, under "Turn desktop into wet glass".

With **Turn desktop into wet glass** on in the widget, rain becomes rain on glass: drops act as
lenses (your picture upside down inside each one), the glass frosts and fills with tiny droplets,
and drops that run down wipe channels you can see through, which mist over again. Snow, wind,
sunshine and midnight dimming are drawn on the wallpaper too. While the wallpaper is in use the
widget doesn't open its own full-screen overlay.

Extras only the wallpaper can do: in sunshine your windows cast soft shadows on the picture,
falling away from the sun (long in the morning and evening, short at noon); on overcast days the
picture loses some colour; and while **Global Player** plays, rain on glass pulses with the bass
(it reads `$XDG_RUNTIME_DIR/gpd-levels.json`). To get the weather on the **lock screen** too,
choose Atmosphere in System Settings > Screen Locking > Appearance (the effects there freeze at
the last weather the widget wrote while you were logged in).

## Desktop effects

Settings > **Desktop Effects**:

- Rain and snow start by themselves when your weather provider reports them (checked every
  30 s and whenever new weather arrives); light rain, showers, drizzle and sleet count as rain.
  **Test effect** previews rain, snow, sunshine or night without waiting for the weather.
- **Night** gets dark about an hour after sunset and light again before sunrise (or, if you
  choose, gradually, darkest around midnight), from your weather data's sunrise and sunset.
  *Darkness* sets how dark (with the Atmosphere wallpaper it can be close to black), *Colour
  fades* how far the wallpaper goes towards black and white - at night you can't see colour -
  and a bright moon on a clear night lightens it a little.
- **Auto-hide** for an exclude list (vlc, mpv, steam, ...) and for fullscreen apps. A small
  helper (`contents/code/window-watch.py`) asks KWin which window is active, so it works on
  Wayland and X11. To find an app's name: run
  `cat $XDG_RUNTIME_DIR/atmosphere-window.json` and click the app within a second.
- **Dynamic wallpapers**: choose a morning, afternoon, evening and night image. Periods follow
  sunrise/sunset (or fixed 06:00 / 12:00 / 17:00 / 20:00); each image is darkened for its time of
  day, further towards midnight and for rain, snow or heavy cloud, and applied with Plasma's
  `plasma-apply-wallpaperimage`. Darkened copies are kept in `~/.cache/atmosphere/` (newest 12).
  Your wallpaper isn't put back when you switch this off - set it again in Plasma's settings.
- **Settling snow**: snow builds up on the visible tops of windows, on a bottom panel and along the
  bottom of the screen; moving a window knocks it off, and it melts when the snow stops. It's drawn
  in a click-through layer above your windows, kept there by the same KWin helper. Desktop icons
  can't hold snow.
- **When you're away**: leave the computer alone while it rains or snows (3 minutes by
  default) and the weather covers everything - windows, icons and panels too. Rain turns the
  whole screen into wet glass with your windows blurred behind it; snow mists the screen over
  and falls in front. Move the mouse and it's gone at once. Keys count too where the session
  reports them (X11; on Wayland Plasma only reports the mouse). Not shown during fullscreen or
  excluded apps, or while a video / call keeps the screen awake. "See your windows through the
  wet glass" takes a screenshot with Spectacle when you go idle, kept in `$XDG_RUNTIME_DIR`
  (memory) and deleted as soon as you're back; without Spectacle the drops and snow are drawn
  straight over the windows.
- **More effects** (each can be switched off):
  - *Fog* drifts across the desktop in fog or mist.
  - *Frosted edges*: when it's freezing, ice ferns creep in from the screen edges over ~10 minutes.
  - *Lightning* flashes (with the odd visible bolt) in thunderstorms.
  - *Sun*: soft beams from where the sun is, and a warm glow low in the sky for 40 minutes
    either side of sunrise and sunset.
  - *Overcast*: heavily clouded days look grey and a little darker.
  - *Night sky*: on clear nights the moon, with today's real phase, crosses the sky among
    twinkling stars.
  - *Seasons*, from the date and your place's latitude (flipped south of the equator): autumn
    leaves, spring blossom (30 kinds: pink cherry and almond, white apple, pear, hawthorn and
    blackthorn, blue ceanothus and wisteria, lilac ...), fireflies on warm summer nights. The leaves come from the trees where
    you are - UK & Europe, USA or Canada (30 kinds and colours each), picked from your weather
    location or chosen under *Autumn leaves*.
  - *Warnings*: a pulsing red edge glow for thunderstorms, severe weather or gales (17 m/s+).
  - *Rain coming*: a faint mist when the forecast says rain or snow is next.
  - *Wind*: above 8 m/s snow is blown off windows and rain falls sideways.
  - *Drips*, *Icicles*, *Puddles*: after rain, water gathers on window bottoms and drips off;
    when it freezes within 3 hours of rain or snow, icicles grow there (they drip as they melt
    and break off when the window moves); puddles with ripples form along the bottom of the
    screen or on a bottom panel.
- **Notifications** (off by default): a normal Plasma popup when rain or snow is on the way,
  for severe weather, when it drops below freezing, or for fog - once when each starts, then not
  again for 3 hours. Do Not Disturb applies.
- **Feels like** adds the apparent temperature (from temperature, humidity and wind) to the
  hover tooltip.

Right-click menu: **Add a weather notation**, **Show notation log**, the auto-log toggle,
effect previews, and desktop atmosphere / wet glass / exclude-list toggles.

## Requirements

- KDE Plasma 6
- `rsync` (installer)
- For hiding effects over excluded / fullscreen apps: `python-dbus` and `python-gobject`
  (Arch: `python-dbus python-gobject`; Debian/Ubuntu: `python3-dbus python3-gi`). Without
  them it falls back to `kdotool` / `xdotool` (exclude list only)
- For the Atmosphere wallpaper's shaders to match your Qt exactly: `qt6-shadertools` (`qsb`);
  without it the bundled compiled shaders are used
- For darkened dynamic wallpapers: ImageMagick (`magick` or `convert`); without it the
  images are applied as they are
- Kate or Pluma, or set a custom editor, for opening the diary

## Repository layout

```
weather.widget.addons/
  addons/                 the complete widget (installed as weather.widget.plus)
  wallpaper-plugin/       the Atmosphere wallpaper (installed as org.xseti.atmosphere)
  install-wallpaper.sh    installs / updates the wallpaper (called by the scripts below)
  wallpaper/Purple/       pictures
  install-addon.sh        install / reinstall with backup
  update.sh               quick sync from repo to installed widget
  verify-addon.sh         check the install
  uninstall-addon.sh      restore backup or remove
  install-exclude.txt     dev-only files not installed
  Changelog.md
  docs/                   icon mapping, water physics notes, original upstream README
  tools/                  make_rain_assets.py (drop images), plasmareset, daily_logger.py, ds
TODO.md
functions_documentation.md
```

## Credits

Based on Weather Widget Plus by Tully Turk, Kate Buckley and Martin Kotelnik
(https://github.com/tully-t/weather-widget-plus, https://github.com/blackadderkate/weather-widget-2).
Atmosphere additions by X-Seti. GPL v2 or later.
