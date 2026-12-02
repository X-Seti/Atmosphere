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
function extras(n, providerId) {
    var x = { fog: false, thunder: false, severe: false }
    if (providerId === "metno") {
        x.fog = METNO_FOG[n] === true
        x.thunder = METNO_THUNDER[n] === 1
        x.severe = METNO_SEVERE[n] === 1
    } else if (providerId === "om") {
        var w = n - 1                                          // stored as WMO + 1
        x.fog = w === 45 || w === 48
        x.thunder = w >= 95 && w <= 99
        x.severe = w === 65 || w === 67 || w === 75 || w === 82 || w === 86 || w === 96 || w === 99
    } else if (providerId === "owm") {
        x.fog = n === 701 || n === 741 || n === 721
        x.thunder = n >= 200 && n <= 232
        x.severe = n === 202 || n === 212 || n === 221 || n === 232 || n === 503 || n === 504
                 || n === 522 || n === 602 || n === 622 || n === 771 || n === 781
    }
    return x
}

function effectInfo(code, providerId) {
    var none = { kind: "none", intensity: 0, clear: false, fog: false, thunder: false, severe: false }
    if (code === undefined || code === null || code === "") return none
    var n = Number(code)
    if (!isFinite(n)) return none
    var x = extras(n, providerId)
    var e = null
    if (providerId === "metno") e = METNO_EFFECT[n]
    else if (providerId === "om") e = WMO_EFFECT[n - 1]     // stored as WMO + 1
    else if (providerId === "owm") e = owmEffect(n)
    if (!e) return { kind: "none", intensity: 0, clear: false, fog: x.fog, thunder: x.thunder, severe: x.severe }
    if (e === "clear") return { kind: "none", intensity: 0, clear: true, fog: false, thunder: false, severe: false }
    return { kind: e[0], intensity: e[1], clear: false, fog: x.fog, thunder: x.thunder, severe: x.severe }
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

// "spring" | "summer" | "autumn" | "winter" for the place (southern hemisphere flipped)
function season(date, latitude) {
    var m = date.getMonth()                                     // 0 = January
    if (latitude < 0) m = (m + 6) % 12
    if (m >= 2 && m <= 4) return "spring"
    if (m >= 5 && m <= 7) return "summer"
    if (m >= 8 && m <= 10) return "autumn"
    return "winter"
}
