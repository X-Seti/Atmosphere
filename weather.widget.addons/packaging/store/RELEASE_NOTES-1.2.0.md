Atmosphere Weather 1.2.0 for KDE Plasma 6 - the weather where you live, on your desktop: a forecast widget with a colourful meteogram (dew point, humidity, damp air) and a weather diary, and the real weather playing out across your screen and wallpaper.

### Install - pick one
- **KDE Store:** right-click the panel or desktop > Add Widgets > Get New Widgets, search "Atmosphere Weather". For the wallpaper: Desktop and Wallpaper > Get New Plugins, search "Atmosphere".
- **The files below:** `kpackagetool6 -t Plasma/Applet -i org.mooheda.atmosphere-1.2.0.plasmoid` and `kpackagetool6 -t Plasma/Wallpaper -i org.mooheda.atmosphere.wallpaper-1.2.0.zip`
- **Debian 13+ / Ubuntu 25.04+:** `sudo apt install ./plasma6-applets-atmosphere-weather_1.2.0_all.deb`
- **Fedora 40+ / openSUSE:** `sudo dnf install ./plasma6-applets-atmosphere-weather-1.2.0-1.noarch.rpm`
- **Arch / Garuda:** `cd weather.widget.addons/packaging/arch && makepkg -si` in a clone of the repo (AUR package coming)
- **From the repo:** `git clone https://github.com/X-Seti/Atmosphere && cd Atmosphere/weather.widget.addons && ./install-addon.sh` (installs both, and moves an older Atmosphere install over to the new id, keeping its settings)

Used the older Atmosphere from git? After installing a package, run `/usr/share/atmosphere-weather/migrate-old-id.sh` once to move your placed widget and wallpaper over, keeping their settings.

Then add **Atmosphere Weather** to a panel or the desktop, and for the effects under your icons choose Wallpaper type **Atmosphere** in Desktop and Wallpaper.

### New in 1.2.0
- **Rain radar:** a Chart / Radar switch above the meteogram: the last two hours to play back, the next two hours of rain, and a line such as "Light rain starting around 23:45, for about 15 minutes".
- **Room sensor:** indoor temperature and humidity from a Tuya / Smart Life WiFi thermometer, read over your own network, in the popup, hover details and diary.
- **Hover details:** pick the lines, see indoor readings, and watch it snow, rain or storm behind the text.
- **Diary window:** choose its text size.
- **Icon styles:** *Colorful*, *Cartoon*, *Realistic* or the *Basic* outlines, in the meteogram, daily forecast and, if you like, the panel.
- **Important fixes - please update:** plasmashell's memory no longer grows for as long as it runs; no more constant CPU use with the effects off; no more crash at start on Qt 6.10.
- **Christmas lights** hang from under a top panel.
- **OpenWeatherMap places:** the sun, moon and stars are now where they should be.

### Highlights
- **Meteogram:** dew-point line, humidity every two hours, shaded "damp air" where mist, dew or condensation is likely; a colourful scheme where colour means something (temperature blue to red with a colour bar, humidity dry to damp, rain by intensity, wind by strength, icons by the weather, night hours tinted) - or your Plasma theme's colours; a colour setting for every part.
- **Hover summary:** dew point, how the air feels (dry to saturated), daylight length, moon phase, and meteor showers or aurora chances when there are any.
- **Weather diary:** notations stamped with the weather, five formats, a daily reminder, automatic rain/snow logging.
- **On your desktop:** rain (or rain on glass that bends your picture), settling snow, fog, drifting clouds and their shadows, frost, icicles, drips and puddles, lightning, hail, sleet and freezing-rain glaze, heat shimmer, dew, steam after rain; the sun and moon where they really are, rainbows, stars, shooting stars and meteor showers, planets, aurora from live NOAA data, eclipses; autumn leaves from your region's trees, blossom, fireflies, birds and murmurations, swifts, bats, butterflies and bees; fireworks and holiday touches on the right dates; real twilight and night dimming.
- **Depth** (optional): near things larger and faster, far things smaller and fainter.
- **Settings** in ten tabs, with strength, amount and speed settings for the effects, and **Force effect** to try any of 41 effects at once.
- **Atmosphere wallpaper:** the effects under your icons and panels, plus window and cloud shadows in sunshine, and the weather on the lock screen.

### Notes
- The radar map comes from RainViewer (free for personal use) and the short rain forecast from Open-Meteo; your place, rounded to about 1 km, is sent to them only while the radar is open. Map outlines: Natural Earth.
- Atmosphere Weather has its own id (`org.mooheda.atmosphere`), so it sits alongside a stock Weather Widget Plus.
- Optional extras: `python-dbus` + `python-gobject` (hide effects over fullscreen / excluded apps), `qt6-shadertools` (shaders compiled for your Qt), ImageMagick (dynamic wallpapers).

Based on Weather Widget Plus by Tully Turk, Kate Buckley and Martin Kotelnik. By X-Seti (Mooheda). GPL-2.0-or-later.

Full change log: [weather.widget.addons/Changelog.md](https://github.com/X-Seti/Atmosphere/blob/main/weather.widget.addons/Changelog.md)
