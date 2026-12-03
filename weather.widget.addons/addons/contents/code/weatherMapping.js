// Belongs in ...contents/code/weatherMapping.js - Icon to weather description mapping
/*
 * X-Seti - Jan 29 2026 - Weather Icon Mapping
 *
 * Maps weather icon codes to human-readable descriptions
 * Supports multiple weather providers: OpenWeatherMap, Met.no, etc.
 */
.pragma library

// OpenWeatherMap FULL API code mappings
// Based on: https://openweathermap.org/weather-conditions
function getWeatherDescriptionOWM(iconCode) {
    var mappings = {
        // Group 2xx: Thunderstorm
        200: "Thunderstorm with light rain",
        201: "Thunderstorm with rain",
        202: "Thunderstorm with heavy rain",
        210: "Light thunderstorm",
        211: "Thunderstorm",
        212: "Heavy thunderstorm",
        221: "Ragged thunderstorm",
        230: "Thunderstorm with light drizzle",
        231: "Thunderstorm with drizzle",
        232: "Thunderstorm with heavy drizzle",
        
        // Group 3xx: Drizzle
        300: "Light drizzle",
        301: "Drizzle",
        302: "Heavy drizzle",
        310: "Light drizzle rain",
        311: "Drizzle rain",
        312: "Heavy drizzle rain",
        313: "Shower rain and drizzle",
        314: "Heavy shower rain and drizzle",
        321: "Shower drizzle",
        
        // Group 5xx: Rain
        500: "Light rain",
        501: "Moderate rain",
        502: "Heavy rain",
        503: "Very heavy rain",
        504: "Extreme rain",
        511: "Freezing rain",
        520: "Light shower rain",
        521: "Shower rain",
        522: "Heavy shower rain",
        531: "Ragged shower rain",
        
        // Group 6xx: Snow
        600: "Light snow",
        601: "Snow",
        602: "Heavy snow",
        611: "Sleet",
        612: "Light shower sleet",
        613: "Shower sleet",
        615: "Light rain and snow",
        616: "Rain and snow",
        620: "Light shower snow",
        621: "Shower snow",
        622: "Heavy shower snow",
        
        // Group 7xx: Atmosphere
        701: "Mist",
        711: "Smoke",
        721: "Haze",
        731: "Sand/dust whirls",
        741: "Fog",
        751: "Sand",
        761: "Dust",
        762: "Volcanic ash",
        771: "Squalls",
        781: "Tornado",
        
        // Group 800: Clear
        800: "Clear sky",
        
        // Group 80x: Clouds
        801: "Few clouds",
        802: "Scattered clouds",
        803: "Broken clouds",
        804: "Overcast clouds",
        
        // Legacy simple codes (for backwards compatibility)
        1: "Clear sky",
        2: "Few clouds",
        3: "Scattered clouds",
        4: "Broken clouds",
        5: "Overcast",
        9: "Shower rain",
        10: "Rain",
        11: "Thunderstorm",
        12: "Thunderstorm with rain",
        13: "Snow",
        14: "Light snow",
        15: "Heavy snow",
        16: "Sleet",
        50: "Mist",
        51: "Fog",
        52: "Haze",
        53: "Smoke",
        54: "Dust",
        55: "Sand",
        56: "Volcanic ash",
        57: "Squalls",
        58: "Tornado"
    }
    
    return mappings[iconCode] || "Unknown (" + iconCode + ")"
}

// Met.no icon code mappings
// Based on: https://api.met.no/weatherapi/weathericon/2.0/documentation
function getWeatherDescriptionMetNo(iconCode) {
    var mappings = {
        1: "Clear sky",
        2: "Fair",
        3: "Partly cloudy",
        4: "Cloudy",
        5: "Rain showers",
        6: "Rain showers and thunder",
        7: "Sleet showers",
        8: "Snow showers",
        9: "Rain",
        10: "Heavy rain",
        11: "Heavy rain and thunder",
        12: "Sleet",
        13: "Snow",
        14: "Snow and thunder",
        15: "Fog",
        20: "Sleet showers and thunder",
        21: "Snow showers and thunder",
        22: "Rain and thunder",
        23: "Sleet and thunder",
        24: "Light rain showers and thunder",
        25: "Heavy rain showers and thunder",
        26: "Light sleet showers and thunder",
        27: "Heavy sleet showers and thunder",
        28: "Light snow showers and thunder",
        29: "Heavy snow showers and thunder",
        30: "Light rain and thunder",
        31: "Light sleet and thunder",
        32: "Heavy sleet and thunder",
        33: "Light snow and thunder",
        34: "Heavy snow and thunder",
        40: "Light rain showers",
        41: "Heavy rain showers",
        42: "Light sleet showers",
        43: "Heavy sleet showers",
        44: "Light snow showers",
        45: "Heavy snow showers",
        46: "Light rain",
        47: "Light sleet",
        48: "Heavy sleet",
        49: "Light snow",
        50: "Heavy snow"
    }
    
    return mappings[iconCode] || "Unknown (" + iconCode + ")"
}

// Generic fallback based on icon number ranges
function getWeatherDescriptionGeneric(iconCode) {
    // Handle 800-series cloud codes
    if (iconCode >= 800 && iconCode <= 804) {
        if (iconCode === 800) return "Clear sky"
        if (iconCode === 801) return "Few clouds"
        if (iconCode === 802) return "Scattered clouds"
        if (iconCode === 803) return "Broken clouds"
        if (iconCode === 804) return "Overcast clouds"
    }
    
    // Handle other ranges
    if (iconCode === 1) return "Clear sky"
    if (iconCode >= 2 && iconCode <= 5) return "Cloudy"
    if (iconCode >= 200 && iconCode <= 299) return "Thunderstorm"
    if (iconCode >= 300 && iconCode <= 399) return "Drizzle"
    if (iconCode >= 500 && iconCode <= 599) return "Rain"
    if (iconCode >= 600 && iconCode <= 699) return "Snow"
    if (iconCode >= 700 && iconCode <= 799) return "Atmosphere"
    
    return "Unknown (" + iconCode + ")"
}


// Open-Meteo uses WMO weather codes. The widget stores code + 1 in iconName,
// so subtract one before mapping. See https://open-meteo.com/en/docs.
function getWeatherDescriptionOpenMeteo(iconCode) {
    var code = Number(iconCode) - 1
    var mappings = {
        0: "Clear sky",
        1: "Mainly clear",
        2: "Partly cloudy",
        3: "Cloudy",
        45: "Fog",
        48: "Depositing rime fog",
        51: "Light drizzle",
        53: "Moderate drizzle",
        55: "Dense drizzle",
        56: "Light freezing drizzle",
        57: "Dense freezing drizzle",
        61: "Slight rain",
        63: "Moderate rain",
        65: "Heavy rain",
        66: "Light freezing rain",
        67: "Heavy freezing rain",
        71: "Slight snow",
        73: "Moderate snow",
        75: "Heavy snow",
        77: "Snow grains",
        80: "Slight rain showers",
        81: "Moderate rain showers",
        82: "Violent rain showers",
        85: "Slight snow showers",
        86: "Heavy snow showers",
        95: "Thunderstorm",
        96: "Thunderstorm with slight hail",
        99: "Thunderstorm with heavy hail"
    }
    return mappings[code] || "Unknown weather code (" + code + ")"
}

// Main function - auto-detects provider or uses generic mapping
function getWeatherDescription(iconCode, providerId) {
    if (!iconCode || iconCode === 0) {
        return ""
    }
    
    // Convert to number if string
    var code = parseInt(iconCode)
    
    // Provider-specific mappings
    if (providerId === "owm") {
        return getWeatherDescriptionOWM(code)
    } else if (providerId === "metno") {
        return getWeatherDescriptionMetNo(code)
    } else if (providerId === "om") {
        return getWeatherDescriptionOpenMeteo(code)
    }
    
    // Generic fallback
    return getWeatherDescriptionGeneric(code)
}

// ---------------------------------------------------------------------------
// X-Seti - Dec 2026 - What the sky is doing, for desktop effects and the diary
//
// effectInfo(code, providerId) -> { kind: "rain" | "snow" | "none", intensity: 0..1, clear: bool }
//   code       - provider code as stored in currentWeatherModel.iconName
//                (Open-Meteo: WMO code + 1, as the provider stores it)
//   providerId - "owm" | "metno" | "om"
// Sleet and rain-and-snow count as rain (wet), like freezing rain and drizzle.
// Each provider has its own numbering - never mix the tables.
// ---------------------------------------------------------------------------

// Met.no legacy symbol numbers, as made by MetNo.qml geticonNumber()
var METNO_EFFECT = {
    1: "clear", 2: "clear",
    // rain
    46: ["rain", 0.35], 40: ["rain", 0.35], 30: ["rain", 0.4], 24: ["rain", 0.4],
    9: ["rain", 0.65], 5: ["rain", 0.65], 22: ["rain", 0.65], 6: ["rain", 0.65],
    10: ["rain", 1.0], 41: ["rain", 1.0], 11: ["rain", 1.0], 25: ["rain", 1.0],
    // sleet - wet, shown as rain
    47: ["rain", 0.35], 42: ["rain", 0.35], 31: ["rain", 0.35], 26: ["rain", 0.35],
    12: ["rain", 0.5], 7: ["rain", 0.5], 23: ["rain", 0.5], 20: ["rain", 0.5],
    48: ["rain", 0.8], 43: ["rain", 0.8], 32: ["rain", 0.8], 27: ["rain", 0.8],
    // snow
    49: ["snow", 0.35], 44: ["snow", 0.35], 33: ["snow", 0.35], 28: ["snow", 0.35],
    13: ["snow", 0.65], 8: ["snow", 0.65], 14: ["snow", 0.65], 21: ["snow", 0.65],
    50: ["snow", 1.0], 45: ["snow", 1.0], 34: ["snow", 1.0], 29: ["snow", 1.0]
}

// WMO weather codes (Open-Meteo)
var WMO_EFFECT = {
    0: "clear", 1: "clear",
    51: ["rain", 0.3], 53: ["rain", 0.35], 55: ["rain", 0.45], 56: ["rain", 0.35], 57: ["rain", 0.5],
    61: ["rain", 0.35], 63: ["rain", 0.65], 65: ["rain", 1.0], 66: ["rain", 0.4], 67: ["rain", 0.8],
    80: ["rain", 0.35], 81: ["rain", 0.65], 82: ["rain", 1.0],
    95: ["rain", 0.65], 96: ["rain", 0.8], 99: ["rain", 1.0],
    71: ["snow", 0.35], 73: ["snow", 0.65], 75: ["snow", 1.0], 77: ["snow", 0.3],
    85: ["snow", 0.45], 86: ["snow", 0.9]
}

// OpenWeatherMap condition ids
function owmEffect(code) {
    if (code === 800) return "clear"
    if (code >= 200 && code <= 232) {        // thunderstorm
        if (code === 202 || code === 212 || code === 221 || code === 232) return ["rain", 1.0]
        if (code === 201 || code === 211 || code === 231) return ["rain", 0.65]
        return ["rain", 0.4]
    }
    if (code >= 300 && code <= 321) {        // drizzle
        return ["rain", (code === 302 || code === 312 || code === 314) ? 0.5 : 0.3]
    }
    if (code >= 500 && code <= 531) {        // rain
        if (code === 500 || code === 520) return ["rain", 0.35]
        if (code >= 502 && code <= 504 || code === 522) return ["rain", 1.0]
        if (code === 511) return ["rain", 0.5]
        return ["rain", 0.65]
    }
    if (code >= 611 && code <= 616) {        // sleet, rain and snow
        return ["rain", (code === 613 || code === 616) ? 0.65 : 0.4]
    }
    if (code >= 600 && code <= 622) {        // snow
        if (code === 600 || code === 620) return ["snow", 0.35]
        if (code === 602 || code === 622) return ["snow", 1.0]
        return ["snow", 0.65]
    }
    return null
}

// Fog, thunder and "severe" per provider (on top of rain / snow / clear above)
var METNO_FOG = { 15: true }
var METNO_THUNDER = { 6: 1, 11: 1, 14: 1, 20: 1, 21: 1, 22: 1, 23: 1, 24: 1, 25: 1, 26: 1, 27: 1,
                      28: 1, 29: 1, 30: 1, 31: 1, 32: 1, 33: 1, 34: 1 }
var METNO_SEVERE = { 10: 1, 11: 1, 25: 1, 29: 1, 32: 1, 34: 1, 41: 1, 45: 1, 50: 1 }   // heavy + thunder
var METNO_SLEET = { 47: 1, 42: 1, 31: 1, 26: 1, 12: 1, 7: 1, 23: 1, 20: 1, 48: 1, 43: 1, 32: 1, 27: 1 }
function extras(n, providerId) {
    // hail: only Open-Meteo (WMO 96 / 99) and OpenWeatherMap (906) say so; sleet: rain and snow
    // mixed; freezing: rain or drizzle that freezes on contact (also any rain below 0 C, in main.qml)
    var x = { fog: false, thunder: false, severe: false, hail: false, sleet: false, freezing: false }
    if (providerId === "metno") {
        x.fog = METNO_FOG[n] === true
        x.thunder = METNO_THUNDER[n] === 1
        x.severe = METNO_SEVERE[n] === 1
        x.sleet = METNO_SLEET[n] === 1
    } else if (providerId === "om") {
        var w = n - 1                                          // stored as WMO + 1
        x.fog = w === 45 || w === 48
        x.thunder = w >= 95 && w <= 99
        x.severe = w === 65 || w === 67 || w === 75 || w === 82 || w === 86 || w === 96 || w === 99
        x.hail = w === 96 || w === 99
        x.freezing = w === 56 || w === 57 || w === 66 || w === 67
    } else if (providerId === "owm") {
        x.fog = n === 701 || n === 741 || n === 721
        x.thunder = n >= 200 && n <= 232
        x.severe = n === 202 || n === 212 || n === 221 || n === 232 || n === 503 || n === 504
                 || n === 522 || n === 602 || n === 622 || n === 771 || n === 781
        x.hail = n === 906
        x.sleet = n >= 611 && n <= 616
        x.freezing = n === 511
    }
    return x
}

function effectInfo(code, providerId) {
    var none = { kind: "none", intensity: 0, clear: false, fog: false, thunder: false, severe: false, hail: false, sleet: false, freezing: false }
    if (code === undefined || code === null || code === "") return none
    var n = Number(code)
    if (!isFinite(n)) return none
    var x = extras(n, providerId)
    var e = null
    if (providerId === "metno") e = METNO_EFFECT[n]
    else if (providerId === "om") e = WMO_EFFECT[n - 1]     // stored as WMO + 1
    else if (providerId === "owm") e = owmEffect(n)
    if (!e) return { kind: "none", intensity: 0, clear: false, fog: x.fog, thunder: x.thunder, severe: x.severe, hail: false, sleet: false, freezing: false }
    if (e === "clear") return { kind: "none", intensity: 0, clear: true, fog: false, thunder: false, severe: false, hail: false, sleet: false, freezing: false }
    return { kind: e[0], intensity: e[1], clear: false, fog: x.fog, thunder: x.thunder, severe: x.severe,
             hail: x.hail, sleet: x.sleet, freezing: x.freezing }
}

// ---------------------------------------------------------------------------
// Sky helpers (no network): moon phase and season
// ---------------------------------------------------------------------------

// 0 new moon, 0.25 first quarter, 0.5 full, 0.75 last quarter
function moonPhase(date) {
    var synodic = 29.530588853
    var ref = Date.UTC(2000, 0, 6, 18, 14)                      // a known new moon
    var days = (date.getTime() - ref) / 86400000
    var p = (days / synodic) % 1
    return p < 0 ? p + 1 : p
}

// ---- where the moon (and sun) are in the sky, for the place ----
// Low-precision positions (good to a degree or so - plenty for a desktop): the standard
// formulas from Meeus' "Astronomical Algorithms", as used by many sky apps.
var SKY_RAD = Math.PI / 180
var SKY_OBLIQ = SKY_RAD * 23.4397

function skyDays(date) { return date.getTime() / 86400000 - 0.5 + 2440588 - 2451545 }
function skyRA(l, b) { return Math.atan2(Math.sin(l) * Math.cos(SKY_OBLIQ) - Math.tan(b) * Math.sin(SKY_OBLIQ), Math.cos(l)) }
function skyDec(l, b) { return Math.asin(Math.sin(b) * Math.cos(SKY_OBLIQ) + Math.cos(b) * Math.sin(SKY_OBLIQ) * Math.sin(l)) }

// { alt, az } in degrees; az from north, clockwise (90 east, 180 south, 270 west)
function skyHorizontal(ra, dec, d, lat, lon) {
    var phi = SKY_RAD * lat
    var H = SKY_RAD * (280.46061837 + 360.98564736629 * d) + SKY_RAD * lon - ra      // Greenwich sidereal time
    var alt = Math.asin(Math.sin(phi) * Math.sin(dec) + Math.cos(phi) * Math.cos(dec) * Math.cos(H))
    var az = Math.atan2(Math.sin(H), Math.cos(H) * Math.sin(phi) - Math.tan(dec) * Math.cos(phi))   // from south, west +
    return { alt: alt / SKY_RAD, az: (az / SKY_RAD + 180 + 360) % 360 }
}

// the sun, apparent longitude of date (Meeus ch. 25, low precision: ~0.01 degrees)
function sunSky(date, lat, lon) {
    var d = skyDays(date), T = d / 36525
    var L0 = 280.46646 + 36000.76983 * T, M = SKY_RAD * (357.52911 + 35999.05029 * T)
    var C = (1.914602 - 0.004817 * T) * Math.sin(M) + (0.019993 - 0.000101 * T) * Math.sin(2 * M) + 0.000289 * Math.sin(3 * M)
    var L = SKY_RAD * (L0 + C - 0.00569 - 0.00478 * Math.sin(SKY_RAD * (125.04 - 1934.136 * T)))
    return skyHorizontal(skyRA(L, 0), skyDec(L, 0), d, lat, lon)
}

function moonHorizontal(date, lat, lon) {
    var d = skyDays(date)
    var m = moonPrecise(d)
    var p = skyHorizontal(m.ra, m.dec, d, lat, lon)
    p.alt -= Math.asin(6378.14 / m.dist) / SKY_RAD * Math.cos(p.alt * SKY_RAD)   // parallax: the moon is close
    return p
}

// The moon on the desktop: the screen is the half of the sky you face - south in the northern
// hemisphere (east on the left, west on the right), north in the southern (east on the right).
//   x      0..1 across the screen (east horizon .. west horizon, the 180 degrees in between)
//   alt    degrees above the horizon (below 0: not up)
//   tilt   degrees clockwise from "up" that its lit side faces (towards the sun)
function moonSky(date, lat, lon) {
    var m = moonHorizontal(date, lat, lon), s = sunSky(date, lat, lon)
    var d = lat >= 0 ? m.az - 90 : (90 - m.az + 360) % 360       // 0 east .. 180 west (via the sky you face)
    if (d > 270) d -= 360                                        // just round the east horizon
    var x = lat >= 0 ? d / 180 : 1 - d / 180
    // which way the sun is from the moon, across the sky (bearing from the moon's "up"; azimuth
    // grows to the right on screen in both hemispheres, so clockwise on screen)
    var h1 = m.alt * SKY_RAD, h2 = s.alt * SKY_RAD, dA = (s.az - m.az) * SKY_RAD
    var pa = Math.atan2(Math.cos(h2) * Math.sin(dA), Math.cos(h1) * Math.sin(h2) - Math.sin(h1) * Math.cos(h2) * Math.cos(dA))
    return { x: Math.round(Math.min(1, Math.max(0, x)) * 1000) / 1000,
             alt: Math.round(m.alt * 10) / 10,
             az: Math.round(m.az * 10) / 10,
             tilt: Math.round(pa / SKY_RAD),
             sunAlt: Math.round(s.alt * 10) / 10 }
}

// ---- more sky: a better moon, the planets, meteor showers, eclipses, aurora ----

// The moon with its main perturbations (Meeus, ch. 47, largest terms): good to ~0.05 degrees,
// enough to see how much of the sun it covers in an eclipse. { ra, dec (radians), dist (km) }
function moonPrecise(d) {
    var r = SKY_RAD
    var Lp = r * (218.316 + 13.176396 * d), M = r * (134.963 + 13.064993 * d)
    var Ms = r * (357.529 + 0.98560028 * d), D = r * (297.850 + 12.190749 * d), F = r * (93.272 + 13.229350 * d)
    var lon = Lp + r * (6.289 * Math.sin(M) + 1.274 * Math.sin(2 * D - M) + 0.658 * Math.sin(2 * D)
        + 0.214 * Math.sin(2 * M) - 0.186 * Math.sin(Ms) - 0.114 * Math.sin(2 * F) + 0.059 * Math.sin(2 * D - 2 * M)
        + 0.057 * Math.sin(2 * D - Ms - M) + 0.053 * Math.sin(2 * D + M) + 0.046 * Math.sin(2 * D - Ms)
        - 0.041 * Math.sin(Ms - M) - 0.035 * Math.sin(D) - 0.030 * Math.sin(M + Ms))
    var lat = r * (5.128 * Math.sin(F) + 0.281 * Math.sin(M + F) + 0.278 * Math.sin(M - F) + 0.173 * Math.sin(2 * D - F)
        + 0.055 * Math.sin(2 * D - M + F) + 0.046 * Math.sin(2 * D - M - F) + 0.033 * Math.sin(2 * D + F)
        + 0.017 * Math.sin(2 * M + F))
    var dist = 385001 - 20905 * Math.cos(M) - 3699 * Math.cos(2 * D - M) - 2956 * Math.cos(2 * D) - 570 * Math.cos(2 * M)
    return { ra: skyRA(lon, lat), dec: skyDec(lon, lat), dist: dist }
}

// where you face: south in the northern hemisphere, north in the southern - 0 east .. 1 west
function skyScreenX(az, lat) {
    var d = lat >= 0 ? az - 90 : (90 - az + 360) % 360
    if (d > 270) d -= 360
    var x = lat >= 0 ? d / 180 : 1 - d / 180
    return Math.round(Math.min(1.25, Math.max(-0.25, x)) * 1000) / 1000
}

// angular distance between two alt/az points (degrees)
function skySeparation(a1, z1, a2, z2) {
    var r = SKY_RAD
    var c = Math.sin(a1 * r) * Math.sin(a2 * r) + Math.cos(a1 * r) * Math.cos(a2 * r) * Math.cos((z1 - z2) * r)
    return Math.acos(Math.max(-1, Math.min(1, c))) / r
}

// ---- planets: Paul Schlyter's "How to compute planetary positions" (good to ~1-2 arcmin) ----
var PLANETS = {   // N, i, w, a, e, M  (each [value, change per day])
    venus:   { N: [76.6799, 2.46590e-5], i: [3.3946, 2.75e-8], w: [54.8910, 1.38374e-5], a: 0.723330, e: [0.006773, -1.302e-9], M: [48.0052, 1.6021302244], mag: -4.34 },
    mars:    { N: [49.5574, 2.11081e-5], i: [1.8497, -1.78e-8], w: [286.5016, 2.92961e-5], a: 1.523688, e: [0.093405, 2.516e-9], M: [18.6021, 0.5240207766], mag: -1.51 },
    jupiter: { N: [100.4542, 2.76854e-5], i: [1.3030, -1.557e-7], w: [273.8777, 1.64505e-5], a: 5.20256, e: [0.048498, 4.469e-9], M: [19.8950, 0.0830853001], mag: -9.25 },
    saturn:  { N: [113.6634, 2.38980e-5], i: [2.4886, -1.081e-7], w: [339.3939, 2.97661e-5], a: 9.55475, e: [0.055546, -9.499e-9], M: [316.9670, 0.0334442282], mag: -9.0 }
}
function kepler(M, e) {
    var E = M + e * Math.sin(M) * (1 + e * Math.cos(M))
    for (var k = 0; k < 6; k++) E = E - (E - e * Math.sin(E) - M) / (1 - e * Math.cos(E))
    return E
}
function planetSky(name, date, lat, lon) {
    var r = SKY_RAD, d0 = skyDays(date), d = d0 + 1.5               // Schlyter's day 0 is 1999 Dec 31.0
    var p = PLANETS[name]
    // the sun (gives the earth's place)
    var ws = r * (282.9404 + 4.70935e-5 * d), es = 0.016709 - 1.151e-9 * d, Ms = r * (356.0470 + 0.9856002585 * d)
    var Es = kepler(Ms, es)
    var xv = Math.cos(Es) - es, yv = Math.sqrt(1 - es * es) * Math.sin(Es)
    var vs = Math.atan2(yv, xv), rs = Math.sqrt(xv * xv + yv * yv)
    var xs = rs * Math.cos(vs + ws), ys = rs * Math.sin(vs + ws)
    // the planet, round the sun
    var N = r * (p.N[0] + p.N[1] * d), i = r * (p.i[0] + p.i[1] * d), w = r * (p.w[0] + p.w[1] * d)
    var e = p.e[0] + p.e[1] * d, M = r * (((p.M[0] + p.M[1] * d) % 360 + 360) % 360), a = p.a
    var E = kepler(M, e)
    xv = a * (Math.cos(E) - e); yv = a * Math.sqrt(1 - e * e) * Math.sin(E)
    var v = Math.atan2(yv, xv), rr = Math.sqrt(xv * xv + yv * yv)
    var xh = rr * (Math.cos(N) * Math.cos(v + w) - Math.sin(N) * Math.sin(v + w) * Math.cos(i))
    var yh = rr * (Math.sin(N) * Math.cos(v + w) + Math.cos(N) * Math.sin(v + w) * Math.cos(i))
    var zh = rr * Math.sin(v + w) * Math.sin(i)
    var xg = xh + xs, yg = yh + ys, zg = zh
    var ecl = r * (23.4393 - 3.563e-7 * d)
    var xe = xg, ye = yg * Math.cos(ecl) - zg * Math.sin(ecl), ze = yg * Math.sin(ecl) + zg * Math.cos(ecl)
    var R = Math.sqrt(xe * xe + ye * ye + ze * ze)
    var hz = skyHorizontal(Math.atan2(ye, xe), Math.atan2(ze, Math.sqrt(xe * xe + ye * ye)), d0, lat, lon)
    var mag = p.mag + 5 * Math.log(rr * R) / Math.LN10
    var FV = Math.acos(Math.max(-1, Math.min(1, (rr * rr + R * R - rs * rs) / (2 * rr * R)))) / r   // phase angle
    if (name === "venus") mag += 0.013 * FV + 4.2e-7 * Math.pow(FV, 3)
    else if (name === "mars") mag += 0.016 * FV
    else if (name === "jupiter") mag += 0.005 * FV
    return { name: name, x: skyScreenX(hz.az, lat), alt: Math.round(hz.alt * 10) / 10, az: Math.round(hz.az * 10) / 10,
             mag: Math.round(mag * 10) / 10 }
}

// ---- meteor showers: peak (month, day), ZHR, days either side ----
var METEOR_SHOWERS = [
    ["Quadrantids", 1, 3, 110, 1.0], ["Lyrids", 4, 22, 18, 1.5], ["Eta Aquariids", 5, 6, 50, 3.0],
    ["Perseids", 8, 12, 100, 3.0], ["Draconids", 10, 8, 10, 0.8], ["Orionids", 10, 21, 20, 3.0],
    ["Leonids", 11, 17, 15, 1.5], ["Geminids", 12, 14, 150, 2.0], ["Ursids", 12, 22, 10, 1.0]
]
// meteors an hour you might see under a dark sky now, and the shower (or "")
function meteorRate(date) {
    var best = "", rate = 6                                     // sporadic meteors, any night
    for (var i = 0; i < METEOR_SHOWERS.length; i++) {
        var s = METEOR_SHOWERS[i]
        var peak = new Date(date.getFullYear(), s[1] - 1, s[2], 4)
        var days = (date - peak) / 86400000
        if (days > 180) days -= 365.25
        if (days < -180) days += 365.25
        var r = s[3] * Math.exp(-Math.pow(days / s[4], 2))
        if (r > 3 && r + 6 > rate) { rate = r + 6; best = s[0] }
    }
    return { rate: Math.round(rate), shower: best }
}

// ---- eclipses 2026-2030 (NASA eclipse catalogue; greatest eclipse in TD, ~70 s after UT) ----
var SOLAR_ECLIPSES = ["2026-02-17T12:13", "2026-08-12T17:46", "2027-02-06T16:00", "2027-08-02T10:07",
                      "2028-01-26T15:08", "2028-07-22T02:55", "2029-01-14T17:12", "2029-06-12T04:05",
                      "2029-07-11T15:36", "2029-12-05T15:03", "2030-06-01T06:28", "2030-11-25T06:50"]
// [greatest (UT), type, partial phase length (min), total phase length (min)]
var LUNAR_ECLIPSES = [["2026-03-03T11:33", "total", 207, 58], ["2026-08-28T04:13", "partial", 198, 0],
                      ["2027-02-20T23:13", "penumbral", 0, 0], ["2027-07-18T16:03", "penumbral", 0, 0],
                      ["2027-08-17T07:13", "penumbral", 0, 0], ["2028-01-12T04:13", "partial", 56, 0],
                      ["2028-07-06T18:19", "partial", 141, 0], ["2028-12-31T16:52", "total", 209, 71],
                      ["2029-06-26T03:22", "total", 220, 102], ["2029-12-20T22:42", "total", 213, 54],
                      ["2030-06-15T18:33", "partial", 144, 0], ["2030-12-09T22:27", "penumbral", 0, 0]]

// how much of the sun the moon covers for you now (0..1 of its disc; on eclipse days only),
// and the sun/moon positions for drawing it
function solarEclipse(date, lat, lon) {
    var near = false
    for (var i = 0; i < SOLAR_ECLIPSES.length; i++)
        if (Math.abs(date - new Date(SOLAR_ECLIPSES[i] + ":00Z")) < 4 * 3600000) near = true
    if (!near) return null
    var d = skyDays(date)
    var s = sunSky(date, lat, lon)
    var m = moonPrecise(d)
    var mh = skyHorizontal(m.ra, m.dec, d, lat, lon)
    mh.alt -= Math.asin(6378.14 / m.dist) / SKY_RAD * Math.cos(mh.alt * SKY_RAD)   // seen from where you are
    var sep = skySeparation(s.alt, s.az, mh.alt, mh.az)
    var rs = 0.2666, rm = Math.asin(1737.4 / m.dist) / SKY_RAD
    if (sep >= rs + rm || s.alt < -1) return { cover: 0, sep: sep }
    // overlapping area of two discs, as a fraction of the sun's
    var cover
    if (sep <= Math.abs(rm - rs)) cover = rm >= rs ? 1 : (rm * rm) / (rs * rs)
    else {
        var a1 = Math.acos((sep * sep + rs * rs - rm * rm) / (2 * sep * rs))
        var a2 = Math.acos((sep * sep + rm * rm - rs * rs) / (2 * sep * rm))
        cover = (rs * rs * (a1 - Math.sin(2 * a1) / 2) + rm * rm * (a2 - Math.sin(2 * a2) / 2)) / (Math.PI * rs * rs)
    }
    // which way the moon sits from the sun's centre, on screen (degrees clockwise from up)
    var dA = (mh.az - s.az) * SKY_RAD, h1 = s.alt * SKY_RAD, h2 = mh.alt * SKY_RAD
    var pa = Math.atan2(Math.cos(h2) * Math.sin(dA), Math.cos(h1) * Math.sin(h2) - Math.sin(h1) * Math.cos(h2) * Math.cos(dA)) / SKY_RAD
    return { cover: Math.round(cover * 1000) / 1000, sep: Math.round(sep * 1000) / 1000, ratio: Math.round(rm / rs * 1000) / 1000,
             angle: Math.round(pa) }
}

// the moon in the earth's shadow: 0 none .. 1 fully in the umbra (red); "penumbral" dims a little
function lunarEclipse(date) {
    for (var i = 0; i < LUNAR_ECLIPSES.length; i++) {
        var e = LUNAR_ECLIPSES[i], t = (date - new Date(e[0] + ":00Z")) / 60000      // minutes from greatest
        if (e[1] === "penumbral") {
            if (Math.abs(t) < 120) return { type: "penumbral", umbra: 0, dim: 0.25 * (1 - Math.abs(t) / 120) }
            continue
        }
        var half = e[2] / 2, tot = e[3] / 2
        if (Math.abs(t) > half + 60) continue
        var umbra = Math.abs(t) <= tot ? 1 : Math.abs(t) >= half ? 0 : 1 - (Math.abs(t) - tot) / (half - tot)
        return { type: e[1], umbra: Math.round(umbra * 100) / 100, dim: Math.abs(t) < half + 60 ? 0.2 : 0,
                 side: t < 0 ? 1 : -1 }                                                   // the shadow comes in from the east
    }
    return null
}

// ---- aurora: geomagnetic latitude (dipole, pole near 80.7 N 72.7 W) ----
function geomagLatitude(lat, lon) {
    var r = SKY_RAD, pl = 80.7 * r, pn = -72.7 * r
    var s = Math.sin(lat * r) * Math.sin(pl) + Math.cos(lat * r) * Math.cos(pl) * Math.cos(lon * r - pn)
    return Math.asin(s) / r
}
// how strong an aurora looks for this Kp at this place (0 none .. 1 overhead and bright)
function auroraStrength(kp, lat, lon) {
    var g = Math.abs(geomagLatitude(lat, lon))
    var edge = 66.5 - 2.4 * kp                                  // the aurora's equatorward edge (roughly)
    return Math.max(0, Math.min(1, (g - edge + 4) / 8))         // seen low on the horizon a few degrees beyond it
}

// everything in the sky that the desktop draws, for the place and time
function skyNow(date, lat, lon) {
    var s = sunSky(date, lat, lon)
    var planets = []
    var names = ["venus", "mars", "jupiter", "saturn"]
    for (var i = 0; i < names.length; i++) planets.push(planetSky(names[i], date, lat, lon))
    return { sun: { x: skyScreenX(s.az, lat), alt: Math.round(s.alt * 10) / 10, az: Math.round(s.az * 10) / 10 },
             planets: planets, meteors: meteorRate(date),
             solarEclipse: solarEclipse(date, lat, lon), lunarEclipse: lunarEclipse(date) }
}

// ---- dates: fireworks and holiday touches, for the region (uk | us | ca), local time ----
// fireworks 0..1 (how busy the sky is), halloween / christmas (touches), santa (the sleigh)
function calendarEvents(date, region) {
    var m = date.getMonth() + 1, d = date.getDate(), h = date.getHours() + date.getMinutes() / 60
    var ev = { fireworks: 0, occasion: "", halloween: false, christmas: false, santa: false }
    function evening(from, to, peak) { return h >= from && h < to ? peak : 0 }
    if (m === 12 && d === 31 && h >= 23) { ev.fireworks = h >= 23.95 ? 1 : 0.35; ev.occasion = "New Year" }
    else if (m === 1 && d === 1 && h < 1) { ev.fireworks = h < 0.33 ? 1 : 0.4; ev.occasion = "New Year" }
    else if (region === "uk" && m === 11 && d >= 4 && d <= 6) {
        ev.fireworks = evening(17.5, 23, d === 5 ? 0.7 : 0.25); ev.occasion = "Bonfire Night" }
    else if (region === "us" && m === 7 && d === 4) { ev.fireworks = evening(21, 23.5, 0.8); ev.occasion = "Independence Day" }
    else if (region === "ca" && m === 7 && d === 1) { ev.fireworks = evening(21.5, 23.5, 0.8); ev.occasion = "Canada Day" }
    if (!ev.fireworks) ev.occasion = ""
    ev.halloween = m === 10 && d === 31 && h >= 16
    ev.christmas = (m === 12 && d >= 18) || (m === 1 && d === 1)
    ev.santa = m === 12 && d === 24 && h >= 18
    return ev
}

// "spring" | "summer" | "autumn" | "winter" for the place (southern hemisphere flipped)
function season(date, latitude) {
    var m = date.getMonth()                                     // 0 = January
    if (latitude < 0) m = (m + 6) % 12
    if (m >= 2 && m <= 4) return "spring"
    if (m >= 5 && m <= 7) return "summer"
    if (m >= 8 && m <= 10) return "autumn"
    return "winter"
}
