# Changelog - Atmosphere Weather, X-Seti (Mooheda)

A summary of each release. The full, detailed log is in
[weather.widget.addons/Changelog.md](weather.widget.addons/Changelog.md); release packages are on
[GitHub Releases](https://github.com/X-Seti/Atmosphere/releases) and in
[weather.widget.addons/dist/](weather.widget.addons/dist/).

## 1.1.0 - 2026-12-12 - Lighter, tunable effects and a Doodle style

### Added
- **Effects quality** setting, Low (for the Orange Pi and older PCs) to Ultra: scales how many drops,
  flakes, leaves, petals, hail and wind-blown bits are on screen at once.
- **Amount** sliders for leaves, petals, hail and wind-blown bits, and a **leaf size** slider.
- **Doodle (lite) style**: little hand-drawn raindrops, snowflakes, hail, leaves, petals, fireflies,
  stars, sun, clouds, lightning and wind, at most 30 of each, instead of the realistic effects - the
  lightest choice for small computers.
- **Pooling** toggles: rain pooling into puddles and snow piling up along the bottom of the screen
  can each be switched off.
- **Clouds:** *Invert* (light clouds drawn dark, for light wallpapers) and *Shadows only*.

### Changed
- Rain, snow, sleet, hail and the wind-blown bits now run as **one GPU particle system**
  (QtQuick.Particles) instead of four layers moved from JavaScript every frame - far lighter on the
  CPU. On Low the snow wobble and wind bob are off too.
- **Test preview** (Force effect): one drop-down with the effects in sections - Rain & glass, Snow &
  ice, Sun & moon, Night sky, Clouds & fog, Storms, Wildlife & seasons, Holidays.

### Fixed
- Weather changes no longer pull keyboard focus away from the window you are working in.
- The wallpaper packages now include every layer the wallpaper uses, and the release build checks it.
- The .deb now depends on the Qt Quick particles, window, layouts, controls and models modules.

### Upgrading
Update **both** the widget and the Atmosphere wallpaper to 1.1.0 - the wallpaper draws the same
effects and needs the new layers for the new settings.

## 1.0.0 - 2026-12-04 - First release as Atmosphere Weather

- Its own name and plugin id, `org.mooheda.atmosphere` (wallpaper: `org.mooheda.atmosphere.wallpaper`),
  so it installs alongside a stock Weather Widget Plus.
- Meteogram with dew point, humidity and shaded "damp air", colours that mean something and a
  temperature colour bar; a fuller hover summary with dew point, daylight and the moon's phase.
- The real weather across the desktop and the Atmosphere wallpaper: rain on glass, settling snow, fog,
  clouds, frost, icicles, lightning, hail, sleet, the sun and moon where they really are, rainbows,
  stars, aurora, eclipses, seasons, wildlife and holidays; optional depth; rain and snow speed.
- Settings in ten tabs; weather diary; fixes from Weather Widget Plus 4.7.
- Packages: KDE Store .plasmoid and wallpaper, .deb, .rpm and an Arch PKGBUILD.
