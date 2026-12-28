# KDE Store text - Atmosphere Weather 1.2.0

## Widget - category: Plasma 6 Widgets

**Name:** Atmosphere Weather

**Source (git repo):** https://github.com/X-Seti/Atmosphere

**Description:**

The weather where you live, on your desktop.

Atmosphere Weather is a forecast widget (met.no, Open-Meteo or OpenWeatherMap) with a colourful meteogram and a weather diary - and the real weather plays out across your screen: rain on the glass, settling snow, fog, drifting clouds, frost and icicles, lightning, hail and sleet, heat shimmer, dew, steam after rain. The sun and moon sit where they really are in your sky, with real moon phases, rainbows, stars, shooting stars, planets, aurora (live NOAA data) and eclipses. Autumn leaves come from your region's trees; there's blossom in spring, fireflies on summer nights, birds and murmurations, bats, butterflies and bees, and fireworks on the right nights.

Meteogram: dew point, humidity, shaded "damp air" where mist or condensation is likely, and colours that mean something - temperature from blue to red with a colour bar, humidity from dry to damp, rain by intensity, wind by strength. Or use your theme's colours, and set a colour for any part.

Hover for a summary: dew point, how the air feels, daylight, the moon's phase, meteor showers and aurora chances.

Every effect can be switched off or tuned (quality, strength, amount, speed, size), with a light Doodle style for small computers and optional depth (near things larger, far things smaller), and you can try any of 41 effects at once from the settings.

For the effects *under* your icons and panels, install the companion wallpaper "Atmosphere" (Plasma 6 Wallpaper Plugins) and choose it in Desktop and Wallpaper.

Optional: python-dbus and python-gobject (hide effects over fullscreen or excluded apps), qt6-shadertools, ImageMagick.

Based on Weather Widget Plus by Tully Turk, Kate Buckley and Martin Kotelnik (https://github.com/tully-t/weather-widget-plus). By X-Seti (Mooheda). GPL-2.0-or-later. It has its own id, so it installs alongside Weather Widget Plus.

**Changelog (1.2.0):**

Rain radar at the press of a button, with the last two hours to play back and the next two hours of rain; indoor temperature and humidity from a Tuya / Smart Life WiFi sensor; icon styles (Colorful, Cartoon, Realistic or Basic). Important fixes: plasmashell's memory no longer grows without end, no more constant CPU use with the effects off, no more crash at start on Qt 6.10. OpenWeatherMap places now get the sun and moon right.

**File:** org.mooheda.atmosphere-1.2.0.plasmoid

**Images:** atmosphere-logo-512.png (logo), atmosphere-icon-256.png, plus screenshots (tools/samples.webp, a meteogram capture)

## Wallpaper - category: Plasma 6 Wallpaper Plugins

**Name:** Atmosphere

**Description:**

Your picture as the desktop background, with the live weather from the Atmosphere Weather widget drawn on it - under your icons, desktop widgets and panels, so they stay sharp. Rain on glass bends and frosts your picture; windows and clouds cast shadows in sunshine; the night darkens, softens and loses colour; and it can show the weather on your lock screen too.

Needs the Atmosphere Weather widget (Plasma 6 Widgets) - add it to a panel or the desktop, then choose Wallpaper type "Atmosphere" in Desktop and Wallpaper and pick your picture.

By X-Seti (Mooheda). GPL-2.0-or-later.

**File:** org.mooheda.atmosphere.wallpaper-1.2.0.zip
