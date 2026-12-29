![Atmosphere Weather Widget Plus: snow, rain, butterflies, petals, leaves and hail on the desktop](docs/screenshots/banner-title.png)

# Atmosphere Weather - X-Seti (Mooheda)

A weather widget for KDE Plasma 6 that brings the weather onto your desktop. Alongside the
forecast, meteogram and weather diary, the real weather where you live plays out across your
screen: rain on the glass, settling snow, fog, drifting clouds, the sun and moon where they
really are in the sky, rainbows, aurora, birds at dusk, and much more.

- **Plugin id:** `org.mooheda.atmosphere` - **Version:** 1.3.2 - **Licence:** GPL-2.0-or-later
- **Repository:** https://github.com/X-Seti/Atmosphere
- **Changes:** [Changelog.md](Changelog.md)
- Based on [Weather Widget Plus](https://github.com/tully-t/weather-widget-plus) by Tully Turk,
  Kate Buckley and Martin Kotelnik. Atmosphere Weather has its own id, so it installs alongside a
  stock Weather Widget Plus, and a KDE Store update of that widget can't overwrite it.

![The Atmosphere Weather widget: 1.3.0](docs/screenshots/Atmosphere_widget_1.3.0.png)

| Rain on the glass | Snow | Hail |
|:---:|:---:|:---:|
| <img src="docs/screenshots/rain.png" width="260" alt="Raindrops on the glass over a purple wallpaper"> | <img src="docs/screenshots/snow.png" width="260" alt="Snowflakes falling"> | <img src="docs/screenshots/hail.png" width="260" alt="Hailstones bouncing"> |
| **Butterflies and bees** | **Spring blossom** | **Autumn leaves** |
| <img src="docs/screenshots/butterflies.png" width="260" alt="Butterflies fluttering"> | <img src="docs/screenshots/petals.png" width="260" alt="Blossom petals drifting down"> | <img src="docs/screenshots/leaves.png" width="260" alt="Autumn leaves drifting down"> |

---

## Contents

1. [Install, update, uninstall](#install-update-uninstall)
2. [The widget](#the-widget)
3. [Meteogram](#meteogram)
4. [Maps, the Now view and warnings](#maps-the-now-view-and-warnings)
5. [Hover summary](#hover-summary)
6. [Weather diary](#weather-diary)
7. [Desktop effects](#desktop-effects) - one section per settings tab
8. [The Atmosphere wallpaper](#the-atmosphere-wallpaper)
9. [Testing effects (Force effect)](#testing-effects-force-effect)
10. [Right-click menu](#right-click-menu)
11. [Where the data comes from](#where-the-data-comes-from)
12. [Requirements](#requirements)
13. [Files it uses](#files-it-uses)
14. [Repository layout](#repository-layout)
15. [Troubleshooting](#troubleshooting)
16. [Credits](#credits)

---

## Install, update, uninstall

```bash
git clone https://github.com/X-Seti/Atmosphere
cd Atmosphere/weather.widget.addons
./install-addon.sh
```

Then right-click the desktop or panel > **Add Widgets** > **Atmosphere Weather**.

For the effects to sit *under* your icons and panels (and for rain on glass that bends your
picture), right-click the desktop > **Desktop and Wallpaper** > Wallpaper type **Atmosphere**,
and choose your picture there. The installer puts the wallpaper in place too.

The installer backs up any existing install to `~/.local/share/atmosphere-widget/backups/<date>/`
(the newest 5 are kept), installs the widget and the wallpaper, clears Plasma's QML cache and
restarts plasmashell (`--no-restart` skips that).

**Upgrading from an older Atmosphere** (installed under the old id `weather.widget.plus`): the
installer and `update.sh` move it over once, by themselves (`migrate-old-id.sh`). The old folders
go into the backups, and the widgets and wallpaper already on your desktop, panels and lock screen
are pointed at the new ids, so they keep all their settings. Your Plasma config files are copied
to the backup folder first. A stock Weather Widget Plus is never touched.

| Command | What it does |
|---|---|
| `./install-addon.sh` | install or reinstall, with a backup |
| `./update.sh` | after `git pull` or local edits: sync, and restart plasmashell only if something changed |
| `./update.sh --dry-run` | show what would change |
| `./verify-addon.sh` | check the install and that it matches the repo |
| `./uninstall-addon.sh` | restore the latest backup, or remove the widget (and the wallpaper) |
| `./install-wallpaper.sh` | install / update only the wallpaper (the scripts above call it) |
| `packaging/build-release.sh` | build the KDE Store packages into `dist/` |
| `packaging/build-deb.sh` / `build-rpm.sh` / `build-arch.sh` | build the Debian/Ubuntu, Fedora/openSUSE and Arch packages |

Uninstalling never touches your diary file.

---

## The widget

Everything Weather Widget Plus does is still here:

- Weather from **met.no**, **Open-Meteo** or **OpenWeatherMap**, for as many places as you like
  (searchable built-in place database).
- Panel, desktop and system-tray layouts; icon and/or text; horizontal or vertical; fine control
  of fonts, sizes and margins.
- Units for temperature, pressure, wind and rain; local, UTC or the place's own time zone.
- A popup with the current weather, the meteogram and a daily forecast table.
- Weather is cached, so the widget shows the last forecast straight away and when offline.
  Middle-click the widget to reload now.

---

## Meteogram

The graph in the popup, with these additions:

- **Dew point**: a line on the same scale as the temperature.
- **Humidity**: relative humidity (RH %) every two hours along the top, with a droplet where the
  air is damp (90 % or more, or within 2 degrees of its dew point).
- **Damp air**: where the temperature comes within about 2.5 degrees of the dew point - mist, dew,
  fog or condensation likely - the gap between the two lines is shaded, more strongly the closer
  they get. A small key in the corner explains both.
- **Colourful scheme** (default), where colour carries meaning:
  - the temperature line and scale go blue (freezing), green (mild), yellow (warm), orange, red
    (hot), with a **colour bar** beside the scale showing the same colours;
  - humidity numbers go from sandy (dry) to blue (damp);
  - rain bars deepen with intensity, from light blue to violet;
  - wind arrows go green (calm) to red (strong);
  - weather icons are coloured by the weather: sun gold, rain blue, snow ice-white, thunder
    violet, fog grey, clear nights pale blue;
  - night hours have a faint blue wash; hours are gold by day and blue at night;
  - pressure is lavender, so it never looks like a mild temperature line.

Settings > **Meteogram**:

| Setting | |
|---|---|
| Dew point / Humidity / Damp air | show or hide each |
| Line widths | temperature, pressure, dew point (1-6) |
| Colour scheme | **Colourful** or **Plasma theme** (the original look) |
| Colour bar | the temperature colour bar beside the scale |
| Colours | a colour for every part - grid, midnight lines, temperature above / below 0, pressure, dew point, damp air, humidity numbers, rain bars, rain amounts, temperature scale, hours and days, weather icons, wind arrows. A colour you pick wins over the scheme; **Theme colour** undoes it. |

Plus the upstream settings: meteogram width and height, Open-Meteo forecast length, font sizes,
and the temperature / pressure labels.

All three providers supply humidity for every forecast hour; Open-Meteo also sends the dew point,
and for the others it is worked out from temperature and humidity (Magnus formula).

---

## Maps, the Now view and warnings

Three buttons at the top of the popup: **Chart** (the meteogram), **Radar** (maps) and **Now**. Nothing is
fetched for a view unless you're looking at it.

**Radar** - one map with a **Layer** menu. Play it, drag along the timeline, zoom, or point at the map to have
that spot explained in plain words:

- **Rain:** the last two hours of radar, then the forecast for the next 2, 6, 12 or 24 hours.
- **Pressure** (isobars, highs and lows, wind), **Cloud**, **Temperature**, **Snow**, **Storm risk**, **Jet stream**.
- **Sea:** waves, tides and currents, or temperature, with the 31 areas of the shipping forecast.
- Next 24, 48 or 72 hours, and a choice of forecast model: Met Office, ECMWF, GFS, ICON, Météo-France or the best mix.

**Now** - one place in detail:

- The **station plot**: the symbol weather maps use, with every part explained. From the forecast, or as measured at the
  nearest airfield that reports.
- **Pressure**, as a barograph draws it, 24 hours back and ahead.
- **Tide**, for the nearest port or a place you search for: a rough guide, not for navigation or safety.
- **How sure?** - 51 runs of the same forecast, ten days ahead. Close together is sure, spread out isn't.
- **My forecast** - five questions about tomorrow, marked the next night.

**Official warnings** - when one covers your exact place in the UK, USA or Canada, a coloured button at the foot of the
popup opens the full official text. Checked every four minutes. Turn it off in Settings > Desktop Effects >
Wallpapers & alerts. Don't rely on it alone when it matters.

---

## Hover summary

Hover over the widget for a summary of the weather now:

- wind direction and speed, pressure, and the "feels like" temperature (if turned on);
- humidity and cloud cover;
- **dew point**, and what the **air** is like: dry, comfortable, humid, damp (dew and condensation
  likely) or saturated (mist or fog likely);
- sunrise and sunset, and the **daylight** length;
- the **moon**: its phase icon, name, and how much of it is lit;
- only when there is one: an active **meteor shower** with its rate, or an **aurora** chance
  tonight (from the live Kp index);
- the "near future" forecast.

---

## Weather diary

Settings > **Diary**:

- Write **notations**: a note stamped with the current weather (right-click > Add a weather
  notation). The diary file (default `~/weather_diary.txt`) is only ever appended to.
- Entry formats: Legacy, Compact, Detailed, Markdown, Alternative Date.
- Open the log in Kate, Pluma or an editor of your choice (right-click > Show notation log).
- A **daily reminder** popup at a time you choose.
- **Automatically log rain/snow** starting and stopping (also a tick-box in the right-click menu).

---

## Desktop effects

Settings > **Desktop Effects** has ten tabs in two rows. Every effect follows your **real local
weather** (checked every 30 seconds and whenever new weather arrives), the **real sun and moon**
for your place, the **season** (flipped south of the equator) and the **date**. Each one can be
switched off, and most have strength or amount settings.

### General

- **Weather effects** - the master switch for everything below.
- **Particles** - rain, snow and the other falling things.
- **Depth** (off by default) - each falling thing gets a distance: near ones larger and faster,
  far ones smaller, slower and fainter, near ones passing in front. **Depth strength** sets how
  much (at full: about 2.5x near, 0.4x far). Applies to leaves, petals, snow, rain, wind-blown
  bits and fireflies.
- **Desktop** - draw the effects across the whole screen.
- **Auto-hide** - hide the effects while a fullscreen app (video, game) or an app on your
  **exclude list** is in front (vlc, mpv, steam, obs ...). Works on Wayland and X11 through a small
  KWin helper. To find an app's name: run `cat $XDG_RUNTIME_DIR/atmosphere-window.json` and click
  the app within a second.
- **When you're away** - leave the computer while it rains or snows (3 minutes by default) and the
  weather covers everything, windows and panels too: rain turns the whole screen into wet glass,
  snow mists it over. Move the mouse and it's gone at once. Optionally see your windows blurred
  through the glass (a Spectacle screenshot kept in memory and deleted when you're back).
- **Force effect** - test any effect now: see [Testing effects](#testing-effects-force-effect).

### Rain & glass

- **Rain on the glass** - beads on a pane of glass with reflections, running rivulets and, with the
  wallpaper, drops that act as lenses (your picture upside down in each), frosted glass, and clear
  channels wiped by running drops that mist over again. Off: rain streaks falling outside.
- **Frost**, **Drop brightness**, **Drop contrast** for the glass.
- **Rain amount** and **Rain speed** (25-250 %; the wind's slant stays the same).
- **Drips** from the bottoms of windows after rain; **Puddles** with ripples along the bottom of the
  screen or on a bottom panel.
- **Rain coming** - a faint mist when the forecast says rain or snow is next.
- **Hail, sleet, freezing rain** - bouncing hail, wet sleet, and clear ice glazing the edges.
- **Window shadows** - in sunshine your windows cast soft shadows on the wallpaper, falling away
  from the sun.
- **Music** - rain on glass pulses with the bass while Global Player is playing.

### Snow & ice

- **Settling snow** - builds up on the tops of windows, on a bottom panel and along the bottom of
  the screen; moving a window knocks it off; it melts after the snow stops.
- **Snow amount** and **Snow speed**.
- **Frosted edges** - ice ferns creep in from the screen edges when it's freezing.
- **Icicles** - grow under windows when it freezes within 3 hours of rain or snow; they drip as they
  melt and break off when the window moves.

### Sun & moon

- **Sun** - a soft glow where the sun really is, with gentle shafts of light (shader), and a warm
  glow low in the sky around sunrise and sunset. **Glow**, **Sun rays** and **Sun size** settings.
- **Moon** - with today's real phase (24 images drawn from real lunar geography), where it really
  is, with a soft halo and, through thin cloud, a faint coloured corona. **Halo** and **Moon size**.
- **Where the sky sits** - the **Horizon line** and the **Overhead** point on your screen, so the sun
  and moon sit where they look right on your wallpaper. The sky is the half you face (south, or
  north south of the equator): east on one side, west on the other.
- **Rainbow** - opposite a low sun after or in light rain, drawn the way games do: soft spectral
  bands, the fainter reversed second bow, pastel bands inside, the brighter sky inside the bow and
  the darker band between the bows. **Width**, **Size**, and **Position** (opposite the sun, or placed
  yourself: across and centre height).
- **Eclipses** - solar and lunar eclipses as they happen where you are; the moon turns coppery red in
  a total lunar eclipse.
- **Heat shimmer** - low on the wallpaper on hot days (28 C+).

### Night sky

- **Night** - it gets dark about an hour after sunset (real twilight from the sun's height), or
  gradually, darkest around midnight. **Darkness**, **Colour fades** (towards black and white),
  **Wallpaper blur**, and **Icons dimmed** (the moon and stars stay bright above the dimming). A
  bright moon on a clear night lightens it a little.
- **Stars** on clear nights.
- **Shooting stars** - a few an hour on any dark clear night, many more during meteor showers
  (Perseids, Geminids ...). **How many**.
- **Planets** - Venus, Mars, Jupiter and Saturn where they really are, as bright as they really are.
- **Aurora** - when a geomagnetic storm reaches your latitude, from the live NOAA Kp index.
  **Brightness**.

### Clouds & fog

- **Clouds** - drift with the wind, as much sky covered as the forecast says (shader). **Density**,
  and **Colour**: natural (lit by the sun and moon, golden at sunrise and sunset), white, grey or
  stormy. Overcast is a soft veil the wallpaper shows through, fainter at night.
- **Cloud shadows** pass over the wallpaper in sunshine.
- **Overcast** days look grey and a little darker.
- **Fog** - rolling, drifting banks, thicker near the ground, pale by day and a dim blue-grey at
  night (shader). **Fog thickness**.
- **Dew** on the glass after a clear, damp night.
- **Steam** rising when the sun comes out after rain - 30 different plumes, each rising differently.
  **Steam amount**.

### Storms

- **Lightning** - a jagged bolt with branches, different every strike, and a flash that lights the
  sky unevenly as if inside the clouds (shader). **Brightness**.
- **Wind** - above 8 m/s snow is blown off windows and rain falls sideways; a breeze blows dust,
  seed fluff, twigs and leaves across.
- **Severe weather glow** - a pulsing edge glow for thunderstorms, severe weather or gales.
  **Width**, **Strength**, **Colour** (red, amber, yellow).

### Wildlife & seasons

- **Seasons** - autumn leaves, spring blossom (30 kinds), fireflies on warm summer nights. The leaves
  are from the trees where you live - **UK & Europe**, **USA** or **Canada** (30 kinds each), picked
  from your location or chosen. **Fireflies** count.
- **Birds** - flocks at dawn and dusk, starling murmurations in winter, swifts in summer.
- **Bats** at dusk on warm evenings.
- **Butterflies and bees** on warm sunny days.

### Holidays

- **Fireworks** on Bonfire Night, New Year, July 4th (USA) and Canada Day (Canada).
- **Seasonal Holidays** (a settings page of its own) - lit-up shapes, a string of lights and a few falling shapes for ten
  holidays and your own dates, in 17 styles or from your own pictures in `~/.local/share/atmosphere/holidays`; a Halloween
  evening glow, and a sleigh on Christmas Eve.

### Wallpapers & alerts

- **Notifications** (off by default) - a normal Plasma popup when rain or snow is on the way, for
  severe weather, freezing, or fog; once when each starts, not again for 3 hours. Do Not Disturb
  applies.
- **Feels like** temperature in the hover summary.
- **Dynamic wallpapers** - a morning, afternoon, evening and night picture, changed at sunrise /
  sunset (or fixed times), each darkened for its time of day, towards midnight, and for rain, snow
  or heavy cloud. With the Atmosphere wallpaper the picture changes inside it, keeping the weather.
- **Sounds** - ambient weather sounds are planned; the option is there but off for now.

---

## The Atmosphere wallpaper

A wallpaper plugin that shows your picture with the live weather drawn on it. Plasma draws your
icons, desktop widgets and panels on top of the wallpaper, so they always stay sharp and the
weather is *behind* them. Choose it in Desktop and Wallpaper > Wallpaper type **Atmosphere**, and
pick your picture, positioning and background colour there.

Only the wallpaper can do: rain on glass that bends and frosts your picture, window shadows in
sunshine, cloud shadows, heat shimmer, the night blur and colour fade, and rain pulsing with
Global Player's music. For the weather on your **lock screen** too, choose Atmosphere in System
Settings > Screen Locking > Appearance (it shows the last weather the widget wrote).

The widget and the wallpaper share the weather through a small file in `$XDG_RUNTIME_DIR`, so
the wallpaper always matches the widget, including test effects.

---

## Testing effects (Force effect)

Settings > Desktop Effects > General > **Force effect** shows any effect now, without waiting for
the weather (in daylight, except the night ones - "Preview in daylight"). Set it back to **Off**
when you're done, or use **Stop effect test** in the right-click menu. Your settings (amounts,
speeds, colours, depth) still apply during a test.

Rain, snow, sunshine, night dimming, fog, frost, thunderstorm, sunrise, sunset, overcast, moon and
stars, autumn leaves, spring petals, summer night (fireflies), severe-weather glow, rain coming,
icicles, windy snow, idle wet screen, drifting clouds, shooting stars, rainbow, planets, aurora,
hail, sleet, freezing rain, heat shimmer, morning dew, steam after rain, birds at dusk, starling
murmuration, bats, butterflies and bees, **depth** (at full strength), fireworks, Halloween,
Christmas, solar eclipse, lunar eclipse.

---

## Right-click menu

- **Add a weather notation** / **Show notation log**
- **Auto-log rain/snow to diary** (tick-box)
- **Stop effect test** (only while a test is running)
- **Enable / Disable desktop atmosphere**
- **Turn desktop into wet glass** (on / off)
- **Exclude list** on / off

---

## Where the data comes from

- **Weather:** met.no, Open-Meteo or OpenWeatherMap - whichever you choose per place.
- **Maps, tides, many runs, the Now view:** Open-Meteo (CC BY 4.0, free for personal use). **Radar:** RainViewer.
  **Outlines:** Natural Earth.
- **Measured weather:** airfield reports (METAR) from the US Aviation Weather Center.
- **Warnings:** MeteoAlarm (UK: Met Office and flood agencies), the US National Weather Service, Environment Canada.
  For the UK the whole country's list is fetched and searched on your computer, so your place isn't sent.
- Your place is rounded to about 1 km before it's sent to any of these.
- **Aurora:** the planetary Kp index from NOAA's Space Weather Prediction Center
  (`services.swpc.noaa.gov`), fetched every 30 minutes.
- **Sun, moon, planets, eclipses, meteor showers:** worked out on your computer (standard
  astronomical formulas, checked against PyEphem), with no network use.

---

## Requirements

- KDE Plasma 6
- `rsync` (the install scripts)
- To hide effects over fullscreen / excluded apps: `python-dbus` and `python-gobject`
  (Arch: `python-dbus python-gobject`; Debian/Ubuntu: `python3-dbus python3-gi`); without them it
  falls back to `kdotool` / `xdotool` (exclude list only)
- So the shaders match your Qt exactly: `qt6-shadertools` (`qsb`); without it the bundled
  compiled shaders are used
- For darkened dynamic wallpapers: ImageMagick (`magick` or `convert`)
- Kate or Pluma (or a custom editor) to open the diary
- Optional: Spectacle, to see your windows through the wet glass when you're away

---

## Files it uses

| Where | What |
|---|---|
| `~/.local/share/plasma/plasmoids/org.mooheda.atmosphere` | the widget |
| `~/.local/share/plasma/wallpapers/org.mooheda.atmosphere.wallpaper` | the wallpaper |
| `~/.local/share/icons/hicolor/scalable/apps/org.mooheda.atmosphere.svg` | the app icon |
| `~/weather_diary.txt` (or your choice) | the diary |
| `~/.local/share/atmosphere-widget/backups/` | backups from the installer and the id move |
| `~/.cache/atmosphere/` | darkened dynamic wallpapers (newest 12) |
| `$XDG_RUNTIME_DIR/atmosphere-*.json` | the live weather shared with the wallpaper, and the active window (in memory, gone at logout) |

---

## Repository layout

```
weather.widget.addons/
  addons/                 the complete widget (installed as org.mooheda.atmosphere)
    contents/ui/gui/      the effect layers (AtmosphereLayers, SkyLayers, SkyExtras, LifeLayer,
                          SnowCaps, IdleWet, OverlayWindow, NightDim, HelperWatch, DiaryDialog ...)
    contents/ui/effects/  images and shaders (rain, sky, ice; *.frag + compiled *.qsb)
    contents/code/        weather mapping and astronomy, diary, units, window watcher
  wallpaper-plugin/       the Atmosphere wallpaper (installed as org.mooheda.atmosphere.wallpaper)
  install-addon.sh        install / reinstall with backup
  update.sh               quick sync from repo to the installed widget
  verify-addon.sh         check the install
  uninstall-addon.sh      restore a backup or remove
  install-wallpaper.sh    install / update the wallpaper
  migrate-old-id.sh       move an install from the old ids
  install-exclude.txt     dev-only files that aren't installed
  packaging/              build-release.sh (builds the KDE Store packages into dist/), store text, release notes
  dist/                   the release packages: .plasmoid, wallpaper .zip, .deb, .rpm, checksums, release notes
  Changelog.md
  docs/                   icon mapping, water physics notes, the original upstream README
  tools/                  asset generators (clouds, steam, rain, life ...), helpers
TODO.md
```

---

## Troubleshooting

- **Nothing happens after an update** - `./update.sh` restarts plasmashell only when files changed;
  run `./install-addon.sh` to force a clean install and restart.
- **Effects are over my windows, not under them** - use the Atmosphere wallpaper (Desktop and
  Wallpaper > Wallpaper type).
- **An app should hide the effects** - add it to the exclude list (see Auto-hide above for how to
  find its name).
- **Shaders look wrong or don't show** - install `qt6-shadertools` and run `./update.sh`, so the
  shaders are compiled for your Qt.
- **Check the install** - `./verify-addon.sh`.
- **Errors** - `journalctl --user -b | grep -i atmosphere`, or run `plasmashell --replace` in a
  terminal and watch its output.

---

## Credits

**Atmosphere Weather** by X-Seti (Mooheda) - weather effects, the Atmosphere wallpaper, diary,
meteogram additions and everything else listed above.

Based on **Weather Widget Plus** by Tully Turk, Kate Buckley and Martin Kotelnik
(https://github.com/tully-t/weather-widget-plus), itself a fork of
[weather-widget-2](https://github.com/blackadderkate/weather-widget-2) by blackadderkate and
[plasma-applet-weather-widget](https://store.kde.org/p/998917) by Kotelnik / clearmartin.
Weather icons: [Weather Icons](https://erikflowers.github.io/weather-icons/) by Erik Flowers.

Licence: GNU General Public License v2 or later.
