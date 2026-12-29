Name:           plasma6-applets-atmosphere-weather
Version:        1.3.2
Release:        1%{?dist}
Summary:        Plasma 6 weather widget with the real weather across your desktop

License:        GPL-2.0-or-later
URL:            https://github.com/X-Seti/Atmosphere
Source0:        https://github.com/X-Seti/Atmosphere/archive/refs/tags/v%{version}/Atmosphere-%{version}.tar.gz
BuildArch:      noarch

BuildRequires:  bash
BuildRequires:  python3

Requires:       plasma-workspace >= 6
Requires:       qt6-qtdeclarative
Requires:       qt6-qt5compat
Requires:       qt6-qtmultimedia
Requires:       python3
Recommends:     python3-dbus
Recommends:     python3-gobject
Recommends:     ImageMagick
Suggests:       kate
Suggests:       spectacle

%description
Atmosphere Weather is a forecast widget (met.no, Open-Meteo or OpenWeatherMap)
with a colourful meteogram - dew point, humidity and "damp air" - and a weather
diary. The weather where you live plays out across the screen: rain on glass,
settling snow, fog, clouds, frost, icicles, lightning, the sun and moon at their
real places, rainbows, stars, shooting stars, planets, aurora and eclipses,
seasonal leaves and blossom, birds, bats and fireworks.

The package also installs the "Atmosphere" wallpaper, which draws the effects
under your icons and panels: choose it in Desktop and Wallpaper.

%prep
%autosetup -n Atmosphere-%{version}

%build
# nothing to build

%install
bash weather.widget.addons/packaging/install-system.sh %{buildroot} %{_prefix}

%files
%license LICENSE
%doc README.md Changelog.md
%{_datadir}/plasma/plasmoids/org.mooheda.atmosphere/
%{_datadir}/plasma/wallpapers/org.mooheda.atmosphere.wallpaper/
%{_datadir}/atmosphere-weather/
%{_datadir}/icons/hicolor/scalable/apps/org.mooheda.atmosphere.svg

%changelog
* Tue Dec 29 2026 X-Seti (Mooheda) <keithvc1972.dev@gmail.com> - 1.3.2-1
- Seasonal Holidays: ten to pick from, and your own dates
- Lit-up shapes in 17 styles, a string of lights for each holiday, and your own pictures
- Slower clouds, set by the wind
- Fixed: rain, puddles and snow drawn over the window in use
- No effects drawn behind a full-size window: far less work in rain

* Mon Dec 28 2026 X-Seti (Mooheda) <keithvc1972.dev@gmail.com> - 1.3.0-1
- Weather maps beside the rain radar: pressure, cloud, temperature, snow, storm risk, jet stream, waves, tides and sea temperature
- The radar's forecast plays on for up to 24 hours, and the maps up to 72, from a choice of forecast models
- Now view: a station plot explained part by part, a barograph, a tide curve, and how sure the forecast is
- Official weather warnings for your place: UK, USA and Canada
- My forecast: guess tomorrow's weather and see how you did
- Christmas light patterns, bulbs and colours; star size
- Far fewer screen redraws: slow effects have their own update rates

* Mon Dec 28 2026 X-Seti (Mooheda) <keithvc1972.dev@gmail.com> - 1.2.0-1
- Rain radar, room sensor, colour weather icons; fixes a memory leak and constant CPU use in plasmashell, and a crash at start on Qt 6.10

* Sat Dec 12 2026 X-Seti (Mooheda) <keithvc1972.dev@gmail.com> - 1.1.0-1
- Effects quality and amount settings, Doodle (lite) style, one particle system for rain, snow, hail and wind (much lighter), pooling toggles, no more focus stealing, cloud invert / shadows only

* Fri Dec 04 2026 X-Seti (Mooheda) <keithvc1972.dev@gmail.com> - 1.0.0-1
- First release as Atmosphere Weather (org.mooheda.atmosphere), with the Atmosphere wallpaper
