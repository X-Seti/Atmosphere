# TODO - Atmosphere Weather Widget

Last reviewed: 2 Dec 2026. Paths are relative to `weather.widget.addons/addons/`.

## Broken / not working

- [ ] **Dynamic wallpapers** - `main.qml` and `ui/gui/WeatherEffects.qml` run
  `plasmoid-set-wallpaper "<path>" <shade>`, which isn't a real command and isn't shipped
  here, so wallpaper changes silently do nothing. Plasma 6 has `plasma-apply-wallpaperimage <file>`.
  The brightness/shade step needs ImageMagick (`magick ... -modulate`) to write a shaded copy first.
- [ ] **Ambient sounds** - kept as an option but switched off (greyed out in Desktop Effects)
  until sounds ship. To enable: add CC0 rain/wind/snow sounds (and credits) in
  `contents/sounds/`, set `soundsAvailable: true` in `main.qml` and remove `enabled: false`
  from the checkbox in `ui/config/ConfigEffects.qml`.
- [ ] **"Feels like" hover tooltip** - `feelsLikeTooltipEnabled` is in `main.xml` and the
  Effects settings page, but nothing in the UI reads it.
- [ ] **"Use sunrise/sunset" for wallpapers** (`useSunriseSunset`) - saved but not used; the
  wallpaper times are fixed hours.
- [ ] **Hide effects for excluded apps** only works where `xdotool` (X11 windows) or `kdotool`
  is installed; on Wayland without `kdotool` nothing is hidden. The settings tip only mentions
  `xdotool`.
- [ ] **Hide effects for fullscreen apps** (`hideEffectsOnFullscreen`, default on) has no
  checkbox and no code behind it - only the exclude list is checked.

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
- [ ] `.gitignore` contains only an empty code fence - add `__pycache__/`, `*.bak.*`, etc.
- [ ] `functions_documentation.md` still describes the removed `AtmosphereWidget-v1.0-Sunrise` copy.

## Ideas / later

- [ ] Give the widget its own plugin id and name (e.g. `org.xseti.atmosphere`) so it can sit
  alongside stock Weather Widget Plus and isn't replaced by a KDE Store update of it.
- [ ] Rain/snow transition times are detection times (provider update cadence, checked every 30 s),
  not exact onset - consider noting the provider's last update time in the diary entry.
- [ ] `icons.js` uses fallback icons for several conditions (snow thunderstorm, sleet storm,
  drizzle variants) - upstream TODOs.
- [ ] `tools/daily_logger.py` back-fill is hard-coded to one location; read it from the widget config.

## Done

- [x] Desktop effects start for real rain/snow (stale bindings), Met.no rain/snow detection,
  swapped day/night, diary path `$HOME`/`~`, rain-sound loop - Dec 2026

- [x] Toggle for automatic rain/snow diary entries (right-click menu + Diary settings) - Nov 2026
- [x] Installer copies the full widget instead of patching stock `main.qml`; added `update.sh` - Nov 2026
- [x] Removed duplicate `AtmosphereWidget-v1.0-Sunrise/` copy and `-old` / `-back` files - Nov 2026
