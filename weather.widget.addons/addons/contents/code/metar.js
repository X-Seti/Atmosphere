// X-Seti - Dec 2026 - Atmosphere: real weather reports from airfields (METAR)
//#this belongs in contents/code/metar.js - Version: 1
//
// From the US Aviation Weather Center (aviationweather.gov): worldwide, free, no key, at most 100 requests
// a minute. Most airfields report every half hour or hour.
.pragma library
//##Methods list -
// getJson, whole, weather, nearest

function getJson(url, done) {
    //vers 1
    var x = new XMLHttpRequest()
    x.onreadystatechange = function() {
        if (x.readyState !== XMLHttpRequest.DONE) return
        var d = null
        try { if (x.status === 200) d = JSON.parse(x.responseText) } catch (e) {}
        done(d)
    }
    x.open("GET", url)
    x.send()
}

// some reports leave things out
function whole(o) {
    //vers 1
    return typeof o.temp === "number" && typeof o.dewp === "number" && typeof o.altim === "number"
}

// "-SHRA" and the like -> { kind, much (1-3), shower, freezing, hail }, or null
function weather(text) {
    //vers 1
    var w = " " + (text || "") + " "
    var much = w.indexOf(" +") >= 0 ? 3 : w.indexOf(" -") >= 0 ? 1 : 2, shower = /SH/.test(w), freezing = /FZ(RA|DZ)/.test(w)
    if (/TS/.test(w)) return { kind: "thunder", much: 1, hail: /GR|GS/.test(w) }
    if (/SN|SG|PL|GS|GR/.test(w)) return { kind: "snow", much: much, shower: shower }
    if (/RA/.test(w)) return { kind: "rain", much: much, shower: shower, freezing: freezing }
    if (/DZ/.test(w)) return { kind: "drizzle", much: much, freezing: freezing }
    if (/FG/.test(w)) return { kind: "fog", much: 1 }
    if (/BR|HZ/.test(w)) return { kind: "mist", much: 1 }
    return null
}

// The nearest airfield with a full report in the last two hours, and its last `hours` hours of them, newest
// first: done({ id, name, km }, reports), or done(null)
function nearest(lat, lon, hours, done) {
    //vers 1
    var api = "https://aviationweather.gov/api/data/metar?format=json", squeeze = Math.max(0.2, Math.cos(lat * Math.PI / 180))
    var box = [lat - 1, lon - 1 / squeeze, lat + 1, lon + 1 / squeeze].map(function(v) { return v.toFixed(1) })
    getJson(api + "&hours=2&bbox=" + box.join(), function(d) {
        var best = null
        for (var i = 0; d && i < d.length; i++) {
            var o = d[i]
            if (!whole(o)) continue
            var km = 111.2 * Math.sqrt(Math.pow(o.lat - lat, 2) + Math.pow((o.lon - lon) * squeeze, 2))
            if (!best || km < best.km)
                best = { id: o.icaoId, name: String(o.name || o.icaoId).split(",")[0].replace(/ (Arpt|Airport|Intl|AB|RAF)$/i, ""), km: km }
        }
        if (!best) { done(null); return }
        getJson(api + "&hours=" + Math.ceil(hours) + "&ids=" + best.id, function(l) {
            l = (l || []).filter(whole).sort(function(a, b) { return b.obsTime - a.obsTime })
            if (l.length) done(best, l)
            else done(null)
        })
    })
}
