// X-Seti - Dec 2026 - Atmosphere: "My forecast" - turning a day's weather into five answers, and scoring
//#this belongs in contents/code/guess.js - Version: 1
//
// The day is 6 in the morning to 10 at night, local time. Answers are numbers, 0 to 2 (from: 0 to 3):
//   rain   0 dry, 1 a little, 2 wet
//   temp   the highest, against the day before: 0 colder, 1 about the same, 2 warmer (2 degrees C or more)
//   wind   the strongest: 0 light (under 10 knots), 1 breezy (up to 20), 2 strong
//   from   0 north, 1 east, 2 south, 3 west
//   press  from morning to night: 0 falling, 1 steady, 2 rising (3 hPa or more)
.pragma library
//##Methods list -
// dayKey, dayFrom, span, facts, answers, right, score, fromModel, fromReports

var KEYS = ["rain", "temp", "wind", "from", "press"]

function pad(n) { return (n < 10 ? "0" : "") + n }
function dayKey(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }

// a day's key, `add` days on
function dayFrom(key, add) {
    //vers 1
    var p = key.split("-")
    return dayKey(new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]) + add, 12))
}

// when a day starts and ends, in seconds
function span(key) {
    //vers 1
    var p = key.split("-").map(Number)
    return [new Date(p[0], p[1] - 1, p[2], 6) / 1000, new Date(p[0], p[1] - 1, p[2], 22) / 1000]
}

// points: [{ t, temp, kn, dir, hpa, mm, wet }], mm where the amount is known, wet (true/false) where it isn't
function facts(points, key) {
    //vers 1
    var s = span(key)
    var l = points.filter(function(p) { return p.t >= s[0] - 60 && p.t <= s[1] + 60 }).sort(function(a, b) { return a.t - b.t })
    // most of the day is needed for a fair answer
    if (l.length < 8 || l[0].t > s[0] + 3 * 3600 || l[l.length - 1].t < s[1] - 3 * 3600) return null
    var f = { top: -99, kn: 0, east: 0, north: 0, mm: 0, wet: 0, n: l.length, amounts: l[0].mm !== undefined }
    l.forEach(function(p) {
        f.top = Math.max(f.top, p.temp)
        f.kn = Math.max(f.kn, p.kn)
        // stronger winds count for more, or a calm hour could decide it
        if (p.dir !== null && !isNaN(p.dir)) {
            f.east += Math.sin(p.dir * Math.PI / 180) * p.kn
            f.north += Math.cos(p.dir * Math.PI / 180) * p.kn
        }
        if (f.amounts) f.mm += p.mm || 0
        if (p.wet) f.wet++
    })
    f.dir = (Math.atan2(f.east, f.north) * 180 / Math.PI + 360) % 360
    f.press = l[l.length - 1].hpa - l[0].hpa
    return f
}

function answers(f, before) {
    //vers 1
    if (!f || !before) return null
    var share = f.wet / f.n
    return {
        rain: f.amounts ? (f.mm < 0.2 ? 0 : f.mm < 2 ? 1 : 2) : (f.wet === 0 ? 0 : share < 0.15 ? 1 : 2),
        temp: f.top - before.top >= 2 ? 2 : before.top - f.top >= 2 ? 0 : 1,
        wind: f.kn < 10 ? 0 : f.kn <= 20 ? 1 : 2,
        from: Math.round(f.dir / 90) % 4,
        dir: Math.round(f.dir),
        press: f.press >= 3 ? 2 : f.press <= -3 ? 0 : 1
    }
}

// Is this answer right? For the wind's direction, either side of a corner counts: south-west is south or west.
function right(key, said, was) {
    //vers 1
    if (key !== "from") return said[key] === was[key]
    var off = Math.abs((said.from * 90 - was.dir + 540) % 360 - 180)
    return off <= 60
}

function score(said, was) {
    //vers 1
    return KEYS.filter(function(k) { return right(k, said, was) }).length
}

// Open-Meteo's "hourly" -> points
function fromModel(h) {
    //vers 1
    return h.time.map(function(t, i) {
        return { t: t, temp: h.temperature_2m[i], kn: h.wind_speed_10m[i], dir: h.wind_direction_10m[i], hpa: h.pressure_msl[i], mm: h.precipitation[i] }
    }).filter(function(p) { return p.temp !== null && p.hpa !== null && p.kn !== null })
}

// airfield reports -> points. `weather` is metar.js's function
function fromReports(l, weather) {
    //vers 1
    return l.map(function(o) {
        var w = weather(o.wxString), dir = Number(o.wdir)
        return { t: o.obsTime, temp: o.temp, kn: Number(o.wspd) || 0, dir: isNaN(dir) ? null : dir, hpa: o.altim,
                 wet: !!w && ["rain", "drizzle", "snow", "thunder"].indexOf(w.kind) >= 0 }
    })
}
