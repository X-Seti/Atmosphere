Atmosphere Weather 1.3.2 for KDE Plasma 6 - the weather where you live, on your desktop: a forecast widget with a colourful meteogram (dew point, humidity, damp air) and a weather diary, and the real weather playing out across your screen and wallpaper.

### Install - pick one
- **KDE Store:** right-click the panel or desktop > Add Widgets > Get New Widgets, search "Atmosphere Weather". For the wallpaper: Desktop and Wallpaper > Get New Plugins, search "Atmosphere". (The store gets 1.3.2 about a week after GitHub; until then it has 1.2.0.)
- **The files below:** `kpackagetool6 -t Plasma/Applet -i org.mooheda.atmosphere-1.3.2.plasmoid` and `kpackagetool6 -t Plasma/Wallpaper -i org.mooheda.atmosphere.wallpaper-1.3.2.zip`
- **Debian 13+ / Ubuntu 25.04+:** `sudo apt install ./plasma6-applets-atmosphere-weather_1.3.2_all.deb`
- **Fedora 40+ / openSUSE:** `sudo dnf install ./plasma6-applets-atmosphere-weather-1.3.2-1.noarch.rpm`
- **Arch / Garuda:** `cd weather.widget.addons/packaging/arch && makepkg -si` in a clone of the repo (AUR package coming)
- **From the repo:** `git clone https://github.com/X-Seti/Atmosphere && cd Atmosphere/weather.widget.addons && ./install-addon.sh` (installs both, and moves an older Atmosphere install over to the new id, keeping its settings)

Used the older Atmosphere from git? After installing a package, run `/usr/share/atmosphere-weather/migrate-old-id.sh` once to move your placed widget and wallpaper over, keeping their settings.

Then add **Atmosphere Weather** to a panel or the desktop, and for the effects under your icons choose Wallpaper type **Atmosphere** in Desktop and Wallpaper.

### New in 1.3.2
- **Seasonal Holidays** has its own settings page. Pick from Christmas, Chinese New Year, Valentine's Day, St Patrick's Day, Holi, Easter, Eid, Halloween, Diwali and Hanukkah, or add your own dates. Lit-up shapes hang from the top of the screen in 17 styles, each holiday has its own string of lights, and the colours can change.
- **Your own pictures:** drop PNG, SVG or WebP files in a holiday's folder and the little lights find their edges.
- **Slower clouds,** with the wind deciding how fast.
- **Fixed:** rain, puddles and snow no longer lie over the window you're using.
- **Lighter:** nothing is drawn on the wallpaper while a full-size window hides it. On an Orange Pi 5, rain went from more than a whole processor core to about 4% of one.

### Also new since 1.2.0
- **Weather maps:** the radar button's Layer menu now has pressure (isobars, highs and lows, wind), cloud, temperature, snow, storm risk and the jet stream, and for the sea waves, tides and currents, and temperature with the shipping forecast areas. Play them up to 72 hours ahead, and point anywhere to have it explained.
- **Rain forecast on the radar:** it plays on from "now", for the next 2, 6, 12 or 24 hours.
- **Choose the forecast:** Met Office, ECMWF, GFS, ICON or Météo-France, or the best mix. Where they agree, it's more likely right.
- **Now view:** a third button. Your place as the station symbol weather maps use, every part explained, from the forecast or measured at the nearest airfield. Under it, pressure for 24 hours back and ahead, or a **tide curve** for a place on the coast.
- **How sure?** 51 runs of the same forecast drawn together, so you can see how many days ahead to trust.
- **Official warnings** for your exact place in the UK, USA and Canada, with the full text.
- **My forecast:** guess tomorrow's weather and be marked the next night against what was measured.
- **Christmas lights:** eight patterns, six kinds of bulb, colours, size and number, and they can keep to the panel's width. **Star size** too.
- **Lighter:** clouds, stars and other slow effects redraw the screen far less often, and you can set how often. On an Orange Pi 5, plasmashell went from about 27% of one processor core to about 6%.

### Highlights
- **Meteogram:** dew-point line, humidity every two hours, shaded "damp air" where mist, dew or condensation is likely; a colourful scheme where colour means something (temperature blue to red with a colour bar, humidity dry to damp, rain by intensity, wind by strength, icons by the weather, night hours tinted) - or your Plasma theme's colours; a colour setting for every part.
- **Hover summary:** dew point, how the air feels (dry to saturated), daylight length, moon phase, and meteor showers or aurora chances when there are any.
- **Weather diary:** notations stamped with the weather, five formats, a daily reminder, automatic rain/snow logging.
- **On your desktop:** rain (or rain on glass that bends your picture), settling snow, fog, drifting clouds and their shadows, frost, icicles, drips and puddles, lightning, hail, sleet and freezing-rain glaze, heat shimmer, dew, steam after rain; the sun and moon where they really are, rainbows, stars, shooting stars and meteor showers, planets, aurora from live NOAA data, eclipses; autumn leaves from your region's trees, blossom, fireflies, birds and murmurations, swifts, bats, butterflies and bees; fireworks and holiday touches on the right dates; real twilight and night dimming.
- **Depth** (optional): near things larger and faster, far things smaller and fainter.
- **Settings** in tabs, with strength, amount and speed settings for the effects, and **Force effect** to try any of 41 effects at once.
- **Atmosphere wallpaper:** the effects under your icons and panels, plus window and cloud shadows in sunshine, and the weather on the lock screen.

### Notes
- Forecasts, maps, tides and the many runs come from Open-Meteo (free for personal use), radar from RainViewer, airfield reports from the US Aviation Weather Center, warnings from MeteoAlarm, the US National Weather Service and Environment Canada. Your place, rounded to about 1 km, is sent to them only while you look at that view - except US and Canadian warnings, checked every four minutes (you can turn them off). For the UK the whole country's list is fetched and searched on your computer. Map outlines: Natural Earth.
- Tides are a rough guide, usually within about half an hour of the published tables on open coasts. Neither they nor the sea maps are for navigation or safety, and please don't rely on this widget alone for warnings.
- Atmosphere Weather has its own id (`org.mooheda.atmosphere`), so it sits alongside a stock Weather Widget Plus.
- Optional extras: `python-dbus` + `python-gobject` (hide effects over fullscreen / excluded apps), `qt6-shadertools` (shaders compiled for your Qt), ImageMagick (dynamic wallpapers).

Based on Weather Widget Plus by Tully Turk, Kate Buckley and Martin Kotelnik. By X-Seti (Mooheda). GPL-2.0-or-later.

Full change log: [Changelog.md](https://github.com/X-Seti/Atmosphere/blob/main/Changelog.md)
