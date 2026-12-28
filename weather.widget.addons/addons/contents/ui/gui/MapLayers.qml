/*
 * X-Seti - Dec 2026 - Atmosphere: what the map can show
 *
 * One entry for each layer in the map's Layer menu. All data is from Open-Meteo, on a grid of points.
 * `ready: false` layers are connected to their data and listed, but greyed out until they've been tried
 * and explained properly: set it to true to switch one on.
 *
 *   vars    hourly values to get; the first is the one coloured in
 *   dir     which of them is a direction, for arrows: where it comes from, or `towards` where it goes
 *   stops   [value, red, green, blue, opacity 0-255], colours in between are blended
 */
import QtQuick

QtObject {
    readonly property var list: [
        { key: "rain", name: i18n("Rain"), icon: "weather-showers", ready: true },
        { key: "pressure", name: i18n("Pressure"), icon: "speedometer", ready: true,
          vars: ["pressure_msl", "wind_speed_10m", "wind_direction_10m"],
          stops: [[960, 70, 60, 190, 150], [985, 50, 110, 200, 120], [1005, 60, 150, 190, 70], [1013, 90, 110, 120, 30], [1022, 200, 160, 70, 70], [1040, 225, 110, 40, 130]] },
        { key: "cloud", name: i18n("Cloud"), icon: "weather-many-clouds", ready: true,
          vars: ["cloud_cover", "cloud_cover_low", "cloud_cover_mid", "cloud_cover_high"], stops: [[10, 255, 255, 255, 0], [100, 235, 240, 245, 210]] },
        { key: "temperature", name: i18n("Temperature"), icon: "temperature-normal", ready: true,
          vars: ["temperature_2m", "apparent_temperature"],
          stops: [[-15, 120, 60, 200, 170], [-5, 60, 90, 230, 170], [0, 70, 170, 255, 160], [8, 60, 200, 160, 150], [16, 240, 220, 70, 160], [24, 250, 140, 40, 170], [34, 220, 40, 30, 190]] },
        { key: "snow", name: i18n("Snow"), icon: "weather-snow", ready: true,
          vars: ["snowfall", "snow_depth"], stops: [[0.02, 200, 220, 255, 0], [0.1, 200, 220, 255, 150], [1, 150, 130, 255, 210], [4, 230, 60, 220, 235]] },
        { key: "storm", name: i18n("Storm risk"), icon: "weather-storm", ready: true,
          vars: ["cape", "precipitation"], stops: [[100, 255, 240, 120, 0], [400, 255, 230, 80, 130], [1200, 255, 130, 30, 190], [2500, 220, 20, 60, 220]] },
        { key: "jet", name: i18n("Jet stream"), icon: "", picture: "icons/jet.svg", ready: true,
          vars: ["wind_speed_250hPa", "wind_direction_250hPa"], dir: 1,
          stops: [[25, 60, 160, 220, 0], [40, 60, 160, 220, 150], [60, 90, 220, 120, 190], [80, 250, 210, 50, 210], [100, 230, 60, 40, 230]] },
        // the sea: `also` is fetched from the ordinary forecast and added on the end of vars
        { key: "waves", name: i18n("Sea: waves"), icon: "", picture: "icons/waves.svg", ready: true, marine: true,
          vars: ["wave_height", "wave_direction", "wave_period"], also: ["wind_speed_10m", "wind_direction_10m"], dir: 1,
          stops: [[0, 40, 90, 150, 200], [0.5, 40, 120, 185, 205], [1.25, 40, 165, 195, 210], [2.5, 80, 200, 120, 215], [4, 245, 205, 60, 220], [6, 240, 120, 40, 225], [9, 205, 40, 70, 230], [14, 150, 30, 150, 235]] },
        { key: "tides", name: i18n("Sea: tides and currents"), icon: "", picture: "icons/waves.svg", ready: true, marine: true,
          vars: ["ocean_current_velocity", "ocean_current_direction", "sea_level_height_msl"], dir: 1, towards: true,
          // knots
          stops: [[0, 30, 70, 120, 200], [0.5, 40, 110, 170, 205], [1, 50, 165, 185, 210], [2, 110, 205, 110, 215], [3, 245, 205, 60, 225], [5, 235, 90, 50, 230]] },
        { key: "seatemp", name: i18n("Sea: temperature"), icon: "temperature-normal", ready: true, marine: true,
          vars: ["sea_surface_temperature"],
          stops: [[-1, 120, 90, 220, 215], [4, 60, 100, 225, 215], [8, 40, 150, 215, 215], [11, 60, 190, 165, 215], [14, 170, 205, 90, 215], [18, 240, 195, 60, 220], [23, 240, 120, 45, 225], [29, 210, 45, 45, 230]] }
    ]
    function get(key) { return list.find(l => l.key === key && l.ready) ?? list[0] }
}
