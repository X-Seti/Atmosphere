# TODO - Atmosphere Weather Widget

Last reviewed: 28 Dec 2026. Paths are relative to `weather.widget.addons/addons/`.

## Next

- [ ] Idle wet screen: check on a real desktop that the layer covers panels (KWin keep-above),
  that the mouse removes it within a second, and that Spectacle's background capture doesn't
  copy to the clipboard or make a sound with your Spectacle settings.
- [ ] Check on a real desktop: window shadows line up on multi-monitor setups, the lock screen
  picks up the Atmosphere wallpaper, notifications appear once per event.
- [ ] Settling snow: check on a real desktop that the snow layer stays above windows and lets
  clicks through (KWin keep-above + Qt WindowTransparentForInput on Wayland).

## Weather charts plan (1.3.0 onwards)

Rules: nothing already there is replaced or moved. The meteogram and the rain radar stay the defaults;
everything new is a choice beside them. Nothing is fetched unless it's on show.

**Where things go**
- **Chart** - the meteogram, as it is.
- **Radar** - one map, one timeline and one zoom, shared by every map layer. A Layer menu on the map
  picks Rain (as now), Pressure, Sea, Cloud, Jet stream... one at a time.
- **Now** - a third button, for things about one place instead of a map: station plot, trends, tides.
- **Diary** - "my forecast" and the score.

**In this order**
- [x] 1. Radar and forecast on one timeline, 2 to 24 hours ahead.
- [x] 2. Layer menu on the shared map. The layers and their data are in `ui/gui/MapLayers.qml`; the ones not
  tried yet are listed but greyed out (`ready: false`).
- [x] 3. Pressure layer: isobars, highs and lows, wind arrows; hover to have it explained in plain words.
- [x] 4. Now view: station plot (temperature, dew point, wind, cloud amount, visibility, present and past
  weather, pressure and its 3-hour change), each part explained on hover, and a 48-hour barograph. Forecast for the place, or the nearest airfield's
  real report (METAR, aviationweather.gov: free, worldwide, no key; at most 100 requests a minute).
- [x] 5. My forecast: a line in the diary for tomorrow (wet or dry, warmer or colder, wind), checked against
  what happened, with a score.
- [x] 6. Sea layers: waves (with wind), sea temperature, tidal currents, with the shipping areas and their names
  (`code/sea-areas.js`, `ui/land/`, made by `tools/make_sea_assets.py`).
- [x] 7. Tides, in the Now view: a tide curve for the nearest port or any place on the coast, in the barograph's place
  (`ui/gui/TideCurve.qml`, `code/ports.js`). From Open-Meteo: checked against published tables for Aberystwyth on
  29 Dec 2026, high water 16 minutes out, low water 22. Exact UK times would need the user's own Admiralty key.
- [x] 8. More layers, each explained on hover: cloud cover, temperature, snow, storm risk (from CAPE, the energy
  available for thunderstorms) and jet stream (wind about 10 km up).
- [x] 8b. A wider view for the jet stream, across the whole Atlantic: zoom out once more on that layer.
- [x] 9. Forecast model choice for the map layers: best for the place, Met Office, ECMWF, GFS, ICON or Meteo-France.
- [x] 10. "How sure?" in the Now view: 51 runs of the ECMWF forecast drawn together, ten days, for temperature,
  rain and pressure (`ui/gui/Ensemble.qml`).
- [ ] 11. Shipping forecast text by sea area: not without permission. The Met Office makes it for the Maritime and
  Coastguard Agency and says third-party licence terms apply. The sea layers already give the same facts for each area.

**By region** - the maps work worldwide (Open-Meteo mixes many countries' forecast models). Official warnings are
country by country, matched to the exact place (`code/warnings.js`, `ui/gui/WarningBar.qml`):
- [x] UK: Met Office and flood agencies, through MeteoAlarm. [x] USA: National Weather Service. [x] Canada: Environment Canada.
- [ ] The rest of MeteoAlarm's countries: their warnings name districts without outlines, and MeteoAlarm's own
  outlines may not be passed on. Needs free district outlines for each country.
- [ ] Africa, Asia and elsewhere: maps only until a free official source is found.

**Not planned:** warm, cold and occluded fronts - drawn by hand by forecasters, no free data found.
**Waiting for a source:** live lightning strikes - no free feed found that an app may use.

## Packaging / release

- [ ] **AUR package** - waiting: AUR has new account registration closed (bot abuse). When it
  reopens: register, add `~/.ssh/id_ed25519.pub` under My Account > SSH Public Key, check with
  `ssh aur@aur.archlinux.org help`, then run `weather.widget.addons/packaging/arch/aur-publish.sh`
  (the name `plasma6-applets-atmosphere-weather` was free on 6 Dec 2026). Afterwards change
  "AUR package coming" in the README and release notes to `yay -S plasma6-applets-atmosphere-weather`.
- [ ] **KDE Store account** - X-Seti (old, forgotten account) set for deletion; then ask
  contact@opendesktop.org to rename X-Seti1 to X-Seti.
- [ ] **Screenshots** for the README in `docs/screenshots/`: rain on glass, settling snow, sunset
  with sun rays and rainbow, night with aurora, hover summary, settings window.

## Broken / not working

- [ ] **Ambient sounds** - kept as an option but switched off (greyed out in Desktop Effects)
  until sounds ship. To enable: add CC0 rain/wind/snow sounds (and credits) in
  `contents/sounds/`, set `soundsAvailable: true` in `main.qml` and remove `enabled: false`
  from the checkbox in `ui/config/ConfigEffects.qml`.
## Clean-up

- [ ] Delete files the widget doesn't load (already kept out of installs): `ui/gui/WeatherEffects.qml`,
  `ui/gui/DemoEffects.qml`, `ui/config/ConfigDemoEffects.qml`, `ui/gui/WaterPhysics.qml`
  (wet glass now lives in `DesktopAtmosphere.qml`); `lastLoggedDate` in `main.xml` is unused.
- [ ] Remove dev leftovers from `addons/` (already excluded from installs via
  `install-exclude.txt`): `ui/gui/weather_addon.qml` and `weather_addon.qml_org` (older sound and
  wallpaper experiment, not loaded), `ui/gui/WaterPhysics-test.qml`, empty
  `ui/weather.widget.plus/`, `ui/package-lock.json`, `state.json`, `test_diary_write.sh`
  (hard-coded `/home/x2/...` path).
- [ ] Retire `install-waterphysics.sh` - it patches `main.qml` for the old add-on layout; wet glass
  is now built into `DesktopAtmosphere.qml`.
- [ ] Retire `restore2stock.sh` - points at `~/GitHub/Atmosphere/weather.widget.plus`, which no
  longer exists; `uninstall-addon.sh` restores the pre-install backup instead.
- [ ] `docs/WATERPHYSICS-INSTALLATION.md` describes the old patch-based install.
- [ ] `functions_documentation.md` still describes the removed `AtmosphereWidget-v1.0-Sunrise` copy.

## Ideas / later

- [x] Give the widget its own plugin id and name (`org.mooheda.atmosphere`, "Atmosphere Weather") so
  it sits alongside stock Weather Widget Plus and isn't replaced by a KDE Store update of it.
- [ ] Rain/snow transition times are detection times (provider update cadence, checked every 30 s),
  not exact onset - consider noting the provider's last update time in the diary entry.
- [ ] `icons.js` uses fallback icons for several conditions (snow thunderstorm, sleet storm,
  drizzle variants) - upstream TODOs.
- [ ] `tools/daily_logger.py` back-fill is hard-coded to one location; read it from the widget config.

- [x] More seasonal holidays: Chinese New Year (lanterns, lights, fireworks), then others.
- [x] Separate applet: light switch - now its own project, `plasma-smartlife` (SmartLife Controller).

## Done

- [x] Snow settles on windows, panels and the screen bottom (SnowCaps.qml + window list from the
  KWin helper) - Dec 2026
- [x] Atmosphere wallpaper plugin with rain on glass (lens drops, frost, condensation, wiped
  channels), shared `AtmosphereLayers.qml`, realistic drop images, drop-merge teleport bug,
  `.gitignore` - Dec 2026
- [x] Dynamic wallpapers (plasma-apply-wallpaperimage, ImageMagick shading, sunrise/sunset
  periods), midnight dimming, "Feels like" tooltip, hide effects for excluded / fullscreen apps
  on Wayland (KWin helper `code/window-watch.py`) - Dec 2026
- [x] Desktop effects start for real rain/snow (stale bindings), Met.no rain/snow detection,
  swapped day/night, diary path `$HOME`/`~`, rain-sound loop - Dec 2026

- [x] Toggle for automatic rain/snow diary entries (right-click menu + Diary settings) - Nov 2026
- [x] Installer copies the full widget instead of patching stock `main.qml`; added `update.sh` - Nov 2026
- [x] Removed duplicate `AtmosphereWidget-v1.0-Sunrise/` copy and `-old` / `-back` files - Nov 2026
