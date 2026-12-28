/*
 * X-Seti - Dec 2026 - Atmosphere: rain radar
 *
 * One timeline: the last two hours of radar, then the rain forecast for the next 2, 6, 12 or 24, both
 * as a map you can play. Shown in place of the meteogram (the Chart / Radar switch above it).
 *
 *   radar      RainViewer (api.rainviewer.com): free for personal use, no key; past frames every 10
 *              minutes, tiles up to zoom 7, at most 100 requests a minute (kept under 90 here)
 *   forecast   Open-Meteo, whatever provider the weather itself comes from. The map is made from a grid
 *              of points about 40 pixels apart, so it's smoother than radar. Each point counts as a
 *              request (10,000 a day are free): it's only fetched when you play or drag past "now",
 *              kept for half an hour, and at most twice a minute
 *   map        Natural Earth outlines (public domain), bundled in ui/map - no map server
 *
 * Other layers (the Layer menu, MapLayers.qml) use the same map, zoom and timeline, from now onwards.
 *
 * Nothing is fetched and no timer runs unless `active` (the popup is open on the radar).
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../map/index.js" as MapIndex
import "../land/index.js" as LandIndex
import "../../code/sea-areas.js" as SeaAreas
import "../../code/unit-utils.js" as UnitUtils

Item {
    id: rv

    // ---- in ----
    property bool active: false
    property bool located: true              // false: the place's position isn't known (yet)
    property real lat: 52
    property real lon: 0
    property string placeName: ""
    property int zoom: 8                     // 6..9
    property bool clock12: false
    property int temperatureType: 0
    property int hoursAhead: 6               // 2, 6, 12 or 24
    property int mapHours: 24                // the same for the other layers: 24, 48 or 72
    property string mapLayer: "rain"           // which layer: see MapLayers.qml
    signal zoomPicked(int z)
    signal layerPicked(string key)
    property string model: ""                // forecast model, "" for Open-Meteo's own choice for the place
    signal modelPicked(string key)
    readonly property var models: [
        { key: "", name: i18n("Best for each place (a mix)"), brief: i18n("Best") },
        { key: "ukmo_seamless", name: i18n("Met Office, UK"), brief: i18n("Met Office") },
        { key: "ecmwf_ifs025", name: i18n("ECMWF, Europe"), brief: "ECMWF" },
        { key: "gfs_seamless", name: i18n("GFS, USA"), brief: "GFS" },
        { key: "icon_seamless", name: i18n("ICON, Germany"), brief: "ICON" },
        { key: "meteofrance_seamless", name: i18n("Météo-France"), brief: i18n("France") }
    ]
    readonly property var chosen: models.find(m => m.key === model) ?? models[0]
    // for the ordinary forecast's address; the sea has models of its own
    readonly property string modelPart: chosen.key ? "&models=" + chosen.key : ""
    signal hoursPicked(int h)

    // ---- layers ----
    MapLayers { id: layers }
    readonly property var kind: layers.get(mapLayer)
    readonly property bool rain: kind.key === "rain"
    readonly property bool marine: kind.marine === true
    readonly property bool ready: grid !== null && grid.key === gridKey && (rain ? grid.rain !== undefined : grid.data !== undefined)
    readonly property int span: rain ? hoursAhead : mapHours
    readonly property int minZoom: rain ? 6 : kind.key === "jet" ? 3 : 4              // weather systems need a wider view
    onKindChanged: Qt.callLater(changeLayer)               // once everything that depends on it has settled
    function changeLayer() {
        playing = false
        wantOlder = false
        loadFrom = Math.max(0, frames.length - 1)
        current = rain ? frames.length - 1 : 0
        grid = null
        gridFailed = false
        if (active) refresh()
    }

    // ---- state ----
    property string host: ""
    property var frames: []                  // [{ time, path }], oldest first
    property int current: -1
    property int loadFrom: 0                 // frames from here to the newest have been asked for
    property bool playing: false
    property bool failed: false
    property var quarters: []                // the hours ahead here, each 15 minutes: [{ t, mm, snow }]
    readonly property int stepMinutes: !rain ? span * 60 / 24 : span <= 6 ? 15 : span <= 12 ? 30 : 60
    readonly property var steps: {           // the same in timeline steps: [{ t, mm, top }]
        var n = stepMinutes / 15, out = []
        if (!rain) {
            var from = grid && grid.t0 ? grid.t0 : Math.floor(Date.now() / 3600000) * 3600
            for (var h = 0; h < 24; h++) out.push({ t: from + h * stepMinutes * 60, mm: 0, top: 0 })
            return out
        }
        if (quarters.length < span * 4) return out          // still being fetched
        for (var i = 0; i + n <= quarters.length && out.length < span * 60 / stepMinutes; i += n) {
            var sum = 0, top = 0
            for (var k = i; k < i + n; k++) { sum += quarters[k].mm; top = Math.max(top, quarters[k].mm) }
            out.push({ t: quarters[i].t, mm: sum, top: top })
        }
        return out
    }
    // the timeline: radar frames first, then forecast steps; `current` counts along both
    readonly property int nowAt: rain ? frames.length - 1 : 0
    readonly property int firstAt: rain ? loadFrom : 0
    readonly property int last: nowAt + steps.length
    readonly property bool ahead: (!rain || frames.length > 0) && current > nowAt
    property var grid: null                  // forecast map: { key, made, t0, cols, rows, rain: [[mm each 15 min] per point] }
    property bool gridBusy: false
    property bool gridFailed: false
    property int gridTurn: 0
    property string gridFor: ""              // the key being fetched
    property var gridAsked: []
    property bool gridWaits: false           // asked for too many: a short wait
    property var kept: []
    property string outlook: ""
    property var asked: []                   // times of recent tile requests (rate limit)

    readonly property bool imperial: Qt.locale().measurementSystem !== Locale.MetricSystem
    clip: true

    onActiveChanged: active ? refresh() : (playing = false)
    onLatChanged: Qt.callLater(moved)
    onLonChanged: Qt.callLater(moved)
    onModelPartChanged: if (active && rain) Qt.callLater(refresh)       // the rain bars; the map follows gridKey
    Component.onCompleted: if (active) refresh()
    function moved() { outlook = ""; quarters = []; grid = null; if (ahead) current = nowAt; if (active) refresh() }

    // ---- fetching ----
    onAheadChanged: Qt.callLater(needGrid)
    onSpanChanged: {
        if (ahead) current = nowAt
        playing = false
        if (active) refresh()
    }
    Timer { interval: 300000; running: rv.active; repeat: true; onTriggered: rv.refresh() }

    function getJson(url, done) {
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

    function refresh() {
        if (!located) return
        if (!rain) { needGrid(); return }
        getJson("https://api.rainviewer.com/public/weather-maps.json", function(d) {
            var past = d && d.radar && d.radar.past ? d.radar.past : []
            if (!rain) return                                   // another layer was picked meanwhile
            failed = past.length === 0
            if (failed) return
            var newest = frames.length ? frames[frames.length - 1].path : ""
            if (past[past.length - 1].path === newest) return
            var atEnd = current < 0 || current === frames.length - 1
            var on = current - (frames.length - 1)              // steps into the forecast
            var had = frames.length && loadFrom === 0
            host = d.host
            frames = past
            loadFrom = had ? 0 : past.length - 1
            current = atEnd ? past.length - 1 : on > 0 ? past.length - 1 + on : Math.min(current, past.length - 1)
            if (current < loadFrom) loadFrom = current
        })
        // two decimals (about 1 km) is plenty, and no more than that is sent
        getJson("https://api.open-meteo.com/v1/forecast?latitude=" + lat.toFixed(2) + "&longitude=" + lon.toFixed(2)
                + "&minutely_15=precipitation,snowfall&forecast_minutely_15=" + Math.max(28, hoursAhead * 4 + 4) + "&timeformat=unixtime" + modelPart, function(d) {
            if (rain && d && d.minutely_15) readForecast(d.minutely_15)
        })
    }

    function clockText(sec) {
        return Qt.formatTime(new Date(sec * 1000), clock12 ? "h:mm AP" : "HH:mm")
    }

    function dayText(sec) {
        var d = new Date(sec * 1000)
        return (d.getDate() !== new Date().getDate() ? Qt.formatDate(d, "ddd") + " " : "") + clockText(sec)
    }

    // Open-Meteo gives the rain of the 15 minutes before each time
    function readForecast(m) {
        var now = Date.now() / 1000, list = []
        for (var i = 0; i < m.time.length; i++)
            if (m.time[i] > now)
                list.push({ t: m.time[i] - 900, mm: Number(m.precipitation[i]) || 0, snow: Number(m.snowfall[i]) > 0 })
        quarters = list
        if (current > last) current = last
        list = list.slice(0, Math.max(27, hoursAhead * 4))
        if (ahead) needGrid()
        function wet(s) { return s.mm >= 0.1 }
        function kind(from, to) {
            var top = 0, snow = false
            for (var k = from; k < to; k++) { top = Math.max(top, list[k].mm); snow = snow || list[k].snow }
            var what = snow ? i18n("snow") : i18n("rain")
            return top < 0.6 ? i18n("light %1", what) : top < 2 ? what : i18n("heavy %1", what)
        }
        function cap(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
        var a = 0
        while (a < list.length && !wet(list[a])) a++
        if (a === list.length) { outlook = i18n("No rain expected in the next %1 hours", Math.floor(list.length / 4 + 0.3)); return }
        var b = a
        while (b < list.length && wet(list[b])) b++
        var k = kind(a, b)
        var mins = (b - a) * 15
        var dur = mins < 60 ? i18n("%1 minutes", mins) : mins % 60 === 0 && mins === 60 ? i18n("an hour")
                : i18n("%1 hours", Math.round(mins / 30) / 2)
        if (a === 0)
            outlook = b === list.length ? cap(i18n("%1 for the next few hours", k)) : cap(i18n("%1 until around %2", k, clockText(list[b].t)))
        else
            outlook = b === list.length ? cap(i18n("%1 starting around %2", k, clockText(list[a].t)))
                                        : cap(i18n("%1 starting around %2, for about %3", k, clockText(list[a].t), dur))
    }

    // ---- the forecast as a map ----
    readonly property string gridKey: [lat.toFixed(2), lon.toFixed(2), zoom, kind.key, marine ? "" : chosen.key, span, Math.round(map.width), Math.round(map.height)].join()
    onGridKeyChanged: if (ahead || playing || !rain) gridLater.restart()
    Timer { id: gridLater; interval: 600; onTriggered: rv.needGrid() }
    function needGrid() {
        if (!active || !located || !(ahead || playing || !rain) || (gridBusy && gridFor === gridKey) || map.width < 50 || map.height < 50) return
        var now = Date.now()
        if (grid && grid.key === gridKey && now - grid.made < 1800000) return
        // looked at a moment ago? (kept: the last six)
        kept = kept.filter(function(g) { return now - g.made < 1800000 })
        var same = kept.find(function(g) { return g.key === gridKey })
        if (same) { grid = same; return }
        // 600 points a minute are free from each service (the sea has its own): stay well under that
        gridAsked = gridAsked.filter(function(a) { return now - a.at < 60000 })
        gridWaits = gridAsked.reduce(function(n, a) { return n + (marine ? a.sea : a.land) }, 0) > 400
        if (gridWaits) { gridLater.interval = 5000; gridLater.restart(); return }
        gridLater.interval = 600
        gridBusy = true
        gridFor = gridKey
        gridFailed = false
        var key = gridKey, turn = ++gridTurn, gap = Math.max(40, Math.sqrt(map.width * map.height / (rain ? 180 : kind.also ? 90 : 120)))
        var cols = Math.max(3, Math.round(map.width / gap) + 1), rows = Math.max(3, Math.round(map.height / gap) + 1)
        var la = [], lo = []
        for (var j = 0; j < rows; j++)
            for (var i = 0; i < cols; i++) {
                var x = map.x0 + map.width * i / (cols - 1), y = map.y0 + map.height * j / (rows - 1)
                var l = x / map.world * 360 - 180
                lo.push((l > 180 ? l - 360 : l < -180 ? l + 360 : l).toFixed(2))
                la.push((Math.atan(Math.sinh(Math.PI * (1 - 2 * y / map.world))) * 180 / Math.PI).toFixed(2))
            }
        gridAsked = gridAsked.concat({ at: now, land: !kind.marine || kind.also ? cols * rows : 0, sea: kind.marine ? cols * rows : 0 })
        var k = kind, where = "latitude=" + la.join() + "&longitude=" + lo.join() + "&timeformat=unixtime"
        getJson(rain ? "https://api.open-meteo.com/v1/forecast?" + where + "&minutely_15=precipitation&forecast_minutely_15=" + (span * 4 + 6) + modelPart
                : (k.marine ? "https://marine-api.open-meteo.com/v1/marine?wind_speed_unit=kn&" : "https://api.open-meteo.com/v1/forecast?wind_speed_unit=ms&")
                  + where + "&hourly=" + k.vars.join() + "&forecast_hours=" + (span + 1) + (k.marine ? "" : modelPart), function(d) {
            if (turn !== gridTurn) return                        // a later one has been asked for
            var part = k.key === "rain" ? "minutely_15" : "hourly"
            if (!d || d.length !== cols * rows || !d[0][part]) { gridBusy = false; gridFailed = true; gridLater.interval = 15000; gridLater.restart(); return }
            var g = { key: key, made: Date.now(), cols: cols, rows: rows, pictures: {} }
            if (k.key === "rain") {
                g.t0 = d[0].minutely_15.time[0] - 900
                g.rain = d.map(function(p) { return p.minutely_15.precipitation })
            } else {
                g.t0 = d[0].hourly.time[0]
                g.data = k.vars.map(function(v) { return d.map(function(p) { return p.hourly[v] }) })
            }
            function finish() {
                gridBusy = false
                kept = kept.concat(g).slice(-6)
                if (key === gridKey) grid = g
                else gridLater.restart()                         // moved, zoomed or changed layer meanwhile
            }
            if (!k.also) { finish(); return }
            getJson("https://api.open-meteo.com/v1/forecast?wind_speed_unit=kn&" + where + "&hourly=" + k.also.join() + "&forecast_hours=" + (span + 1), function(e) {
                if (turn !== gridTurn) return
                // without it the map still works, only the wind is missing
                if (e && e.length === cols * rows) g.data = g.data.concat(k.also.map(function(v) { return e.map(function(p) { return p.hourly[v] }) }))
                finish()
            })
        })
    }
    // a value -> [r, g, b, a]. For rain, in mm an hour, close to the radar's own colours
    readonly property var scaleStops: [[0.08, 136, 221, 238, 0], [0.3, 136, 221, 238, 150], [1, 0, 163, 224, 200], [2.5, 0, 119, 170, 215],
        [5, 0, 85, 136, 225], [10, 255, 238, 0, 230], [20, 255, 119, 0, 235], [40, 230, 40, 0, 240]]
    function colourOf(v) {
        var s = rain ? scaleStops : kind.stops
        if (v <= s[0][0]) return s[0][4] ? s[0].slice(1) : null
        for (var i = 1; i < s.length; i++)
            if (v < s[i][0]) {
                var a = s[i - 1], b = s[i], f = (v - a[0]) / (b[0] - a[0])
                return [a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f, a[4] + (b[4] - a[4]) * f]
            }
        return s[s.length - 1].slice(1)
    }

    // One step of the forecast as a picture, 3 dots to each grid gap. Made once and kept with the grid.
    // (Not a Canvas: writing its pixels one by one made Qt build a string for each, and play froze.)
    // the grid's values at a place on the timeline
    function valuesAt(at, which) {
        var g = grid
        if (rain ? !g.rain : !g.data) return []
        if (!rain) return g.data[which || 0].map(function(p) { return p[Math.min(p.length - 1, at * stepMinutes / 60)] })
        var step = steps[at - nowAt - 1]
        var many = stepMinutes / 15, first = Math.round((step.t - g.t0) / 900)
        return g.rain.map(function(p) {
            var sum = 0
            for (var k = first; k < first + many; k++) sum += p[k] || 0
            return sum * 4 / many
        })
    }
    // On land there's no sea to measure: carry the nearest sea on, or colours would fade out at the coast
    // (the land is drawn over it).
    function filled(v) {
        var g = grid, out = v.slice(), empty = out.filter(function(x) { return x === null || x === undefined }).length
        while (empty > 0 && empty < out.length) {
            var next = out.slice(), n = 0
            for (var j = 0; j < g.rows; j++) for (var i = 0; i < g.cols; i++) {
                var at = j * g.cols + i
                if (typeof out[at] === "number") continue
                var sum = 0, c = 0
                for (var b = Math.max(0, j - 1); b <= Math.min(g.rows - 1, j + 1); b++)
                    for (var a = Math.max(0, i - 1); a <= Math.min(g.cols - 1, i + 1); a++)
                        if (typeof out[b * g.cols + a] === "number") { sum += out[b * g.cols + a]; c++ }
                if (c) next[at] = sum / c; else n++
            }
            out = next; empty = n
        }
        return out
    }
    // the same, with 3 dots to each grid gap: { w, h, f }
    function finer(v) {
        var g = grid
        // smooth curve through the four nearest points (cubic B-spline)
        function weights(f) {
            var e = 1 - f
            return [e * e * e / 6, (3 * f * f * f - 6 * f * f + 4) / 6, (3 * e * e * e - 6 * e * e + 4) / 6, f * f * f / 6]
        }
        // past the edge, carry on the slope (or isobars would bend there)
        function node(i, j) {
            function at(a, b) { return v[b * g.cols + a] || 0 }
            var ci = Math.max(0, Math.min(g.cols - 1, i)), cj = Math.max(0, Math.min(g.rows - 1, j)), x = at(ci, cj)
            if (rain) return x
            if (i !== ci) x += x - at(i < 0 ? 1 : g.cols - 2, cj)
            if (j !== cj) x += at(ci, cj) - at(ci, j < 0 ? 1 : g.rows - 2)
            return x
        }
        var w = (g.cols - 1) * 3 + 1, h = (g.rows - 1) * 3 + 1, f = []
        for (var y = 0; y < h; y++) {
            var j = Math.floor(y / 3), wy = weights((y % 3) / 3)
            for (var x = 0; x < w; x++) {
                var i = Math.floor(x / 3), wx = weights((x % 3) / 3), sum = 0
                for (var b = 0; b < 4; b++) for (var a = 0; a < 4; a++) sum += wy[b] * wx[a] * node(i + a - 1, j + b - 1)
                f.push(sum)
            }
        }
        return { w: w, h: h, f: f }
    }
    function picture(at) {
        var g = grid
        if (!g || (rain ? !g.rain : !g.data) || at < 0 || at > last || (rain && !steps[at - nowAt - 1])) return ""
        var id = rain ? steps[at - nowAt - 1].t + "/" + stepMinutes : at
        if (g.pictures[id]) return g.pictures[id]
        var fine = finer(marine ? filled(valuesAt(at)) : valuesAt(at)), w = fine.w, h = fine.h, bytes = []
        function num(x) { bytes.push(x & 255, (x >> 8) & 255, (x >> 16) & 255, (x >>> 24) & 255) }
        // a BMP with transparency: 14 bytes, a 108-byte V4 header, then b g r a from the bottom row up
        bytes.push(66, 77); num(122 + w * h * 4); num(0); num(122)
        num(108); num(w); num(h); bytes.push(1, 0, 32, 0); num(3); num(w * h * 4); num(2835); num(2835); num(0); num(0)
        num(0xff0000); num(0xff00); num(0xff); bytes.push(0, 0, 0, 255)
        num(0x73524742)
        for (var z = 0; z < 48; z++) bytes.push(0)
        for (var y = h - 1; y >= 0; y--)
            for (var x = 0; x < w; x++) {
                var c = colourOf(fine.f[y * w + x])
                if (c) bytes.push(c[2] & 255, c[1] & 255, c[0] & 255, c[3] & 255); else bytes.push(238, 221, 136, 0)
            }
        var abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", out = []
        while (bytes.length % 3) bytes.push(0)
        for (var q = 0; q < bytes.length; q += 3) {
            var t = bytes[q] * 65536 + bytes[q + 1] * 256 + bytes[q + 2]
            out.push(abc[t >> 18] + abc[(t >> 12) & 63] + abc[(t >> 6) & 63] + abc[t & 63])
        }
        g.pictures[id] = "data:image/bmp;base64," + out.join("")
        return g.pictures[id]
    }

    // ---- pressure, in words ----
    property var centres: []                 // highs and lows on show: [{ x, y (0-1), hpa, high }]
    function findCentres(v, fine) {
        var out = [], w = fine.w, h = fine.h, f = fine.f, reach = 8
        for (var y = 3; y < h - 3; y++)
            for (var x = 3; x < w - 3; x++) {
                var p = f[y * w + x], high = true, low = true, sum = 0, n = 0
                for (var j = Math.max(0, y - reach); j <= Math.min(h - 1, y + reach) && (high || low); j++)
                    for (var i = Math.max(0, x - reach); i <= Math.min(w - 1, x + reach); i++) {
                        if (i === x && j === y) continue
                        var o = f[j * w + i]
                        if (o >= p) high = false
                        if (o <= p) low = false
                        if (!high && !low) break
                        sum += o; n++
                    }
                if ((high || low) && Math.abs(sum / n - p) > 0.7) out.push({ x: x / (w - 1), y: y / (h - 1), hpa: p, high: high })
            }
        centres = out
    }
    function between(v, x, y) {
        var g = grid, gx = x * (g.cols - 1), gy = y * (g.rows - 1), i = Math.min(g.cols - 2, Math.floor(gx)), j = Math.min(g.rows - 2, Math.floor(gy))
        var fx = gx - i, fy = gy - j, a = j * g.cols + i, b = a + g.cols
        return (v[a] * (1 - fx) + v[a + 1] * fx) * (1 - fy) + (v[b] * (1 - fx) + v[b + 1] * fx) * fy
    }
    // the place's pressure, and how it's changing (the shipping forecast's words, over 3 hours)
    readonly property string summary: marine ? seaSummary() : kind.key === "pressure" ? pressureSummary() : skySummary()
    function pressureSummary() {
        if (kind.key !== "pressure" || !grid || !grid.data || grid.key !== gridKey) return ""
        function at(h) {
            var hour = Math.max(0, Math.min(span, h))
            return between(grid.data[0].map(function(p) { return p[hour] }), 0.5, 0.5)
        }
        var h = Math.min(current * stepMinutes / 60, span - 3), d = at(h + 3) - at(h), size = Math.abs(d)
        var how = size < 0.1 ? i18n("steady") : d > 0
            ? (size < 1.6 ? i18n("rising slowly") : size < 3.6 ? i18n("rising") : size <= 6 ? i18n("rising quickly") : i18n("rising very rapidly"))
            : (size < 1.6 ? i18n("falling slowly") : size < 3.6 ? i18n("falling") : size <= 6 ? i18n("falling quickly") : i18n("falling very rapidly"))
        return i18n("%1 hPa, %2", at(current * stepMinutes / 60).toFixed(0), how)
    }
    function explain(x, y) { return !ready || x < 0 || x > 1 || y < 0 || y > 1 ? "" : marine ? explainSea(x, y) : kind.key === "pressure" ? explainPressure(x, y) : explainSky(x, y) }

    // ---- the sea, in words ----
    // the shipping forecast's words for the height of the waves, in metres
    function seaState(m) {
        return m < 0.5 ? i18n("smooth") : m < 1.25 ? i18n("slight") : m < 2.5 ? i18n("moderate") : m < 4 ? i18n("rough") : m < 6 ? i18n("very rough")
             : m < 9 ? i18n("high") : m < 14 ? i18n("very high") : i18n("phenomenal")
    }
    // the Beaufort scale, from knots
    function beaufort(kn) {
        var top = [1, 4, 7, 11, 17, 22, 28, 34, 41, 48, 56, 64], f = 0
        while (f < 12 && Math.round(kn) >= top[f]) f++
        return f
    }
    function windName(f) {
        return f < 1 ? i18n("calm") : f < 4 ? i18n("force %1", f) : f < 8 ? i18n("force %1", f) : f === 8 ? i18n("gale force 8") : f === 9 ? i18n("severe gale force 9")
             : f === 10 ? i18n("storm force 10") : f === 11 ? i18n("violent storm force 11") : i18n("hurricane force 12")
    }
    function compass(d) {
        return [i18n("north"), i18n("north-east"), i18n("east"), i18n("south-east"), i18n("south"), i18n("south-west"), i18n("west"), i18n("north-west")][Math.round(d / 45) % 8]
    }
    function placeAt(x, y) {                                   // 0-1 across the map -> [latitude, longitude]
        var l = (map.x0 + x * map.width) / map.world * 360 - 180
        return [Math.atan(Math.sinh(Math.PI * (1 - 2 * (map.y0 + y * map.height) / map.world))) * 180 / Math.PI, l > 180 ? l - 360 : l < -180 ? l + 360 : l]
    }
    function areaAt(la, lo) {                                  // which shipping area, or ""
        for (var i = 0; i < SeaAreas.list.length; i++) {
            var c = SeaAreas.list[i][3], inside = false
            for (var a = 0, b = c.length - 1; a < c.length; b = a++)
                if (c[a][0] > la !== c[b][0] > la && lo < (c[b][1] - c[a][1]) * (la - c[a][0]) / (c[b][0] - c[a][0]) + c[a][1]) inside = !inside
            if (inside) return SeaAreas.list[i][0]
        }
        for (i = 0; i < SeaAreas.bays.length; i++) {
            var y = SeaAreas.bays[i]
            if (la > y[1] && la < y[2] && lo > y[3] && lo < y[4]) return y[0]
        }
        // a bay: the coast is drawn straight in the areas' corners, so take the nearest coast side
        var best = "", near = 1.4, k = Math.cos(la * Math.PI / 180)
        for (i = 0; i < SeaAreas.list.length; i++) {
            c = SeaAreas.list[i][3]
            for (a = 0; a < c.length; a++) {
                if (!c[a][2]) continue
                var e = c[(a + 1) % c.length], ux = (e[1] - c[a][1]) * k, uy = e[0] - c[a][0], px = (lo - c[a][1]) * k, py = la - c[a][0]
                var t = Math.max(0, Math.min(1, (px * ux + py * uy) / (ux * ux + uy * uy))), d = Math.sqrt(Math.pow(px - t * ux, 2) + Math.pow(py - t * uy, 2))
                if (d < near) { near = d; best = SeaAreas.list[i][0] }
            }
        }
        return best
    }
    // a number on the colour key
    function keyText(v) {
        var k = kind.key
        return k === "temperature" || k === "seatemp" ? degrees(v) : k === "cloud" ? v + "%" : k === "snow" ? (v < 0.5 ? i18n("light") : v < 2 ? i18n("steady") : i18n("heavy")) : k === "storm" ? stormWord(v + 1)
             : k === "jet" ? Math.round(imperial ? v * 2.237 : v * 3.6) : k === "waves" ? v + " m" : v + " kn"
    }
    function degrees(c) { return UnitUtils.getTemperatureNumberExt(c, temperatureType) }
    function seaSummary() {
        if (!ready) return ""
        var v = valuesAt(current), top = -1, low = -1
        for (var i = 0; i < v.length; i++) {
            if (typeof v[i] !== "number") continue
            if (top < 0 || v[i] > v[top]) top = i
            if (low < 0 || v[i] < v[low]) low = i
        }
        if (top < 0) return i18n("There's no sea on this map: zoom out")
        var at = placeAt((top % grid.cols) / (grid.cols - 1), Math.floor(top / grid.cols) / (grid.rows - 1)), where = areaAt(at[0], at[1])
        if (kind.key === "seatemp") return i18n("The sea is between %1 and %2", degrees(v[low]), degrees(v[top]))
        if (kind.key === "tides") return where ? i18n("Strongest: %1 knots, in %2", v[top].toFixed(1), where) : i18n("Strongest: %1 knots", v[top].toFixed(1))
        return where ? i18n("Biggest waves: %1 m, %2, in %3", v[top].toFixed(1), seaState(v[top]), where) : i18n("Biggest waves: %1 m, %2", v[top].toFixed(1), seaState(v[top]))
    }
    function explainSea(x, y) {
        // the nearest point with sea in it, if it's close
        var gx = x * (grid.cols - 1), gy = y * (grid.rows - 1), v = valuesAt(current), n = -1, near = 0.9
        for (var i = 0; i < v.length; i++) {
            if (typeof v[i] !== "number") continue
            var d = Math.sqrt(Math.pow(i % grid.cols - gx, 2) + Math.pow(Math.floor(i / grid.cols) - gy, 2))
            if (d < near) { near = d; n = i }
        }
        if (n < 0) return ""
        var p = placeAt(x, y), area = areaAt(p[0], p[1]), lead = area ? area + ": " : ""
        function other(w) { return grid.data[w] ? valuesAt(current, w)[n] : null }
        if (kind.key === "seatemp")
            return lead + i18n("the sea is %1.", degrees(v[n])) + " " + (v[n] < 10 ? i18n("Cold enough to be dangerous to fall into, even for a strong swimmer.") : v[n] < 15 ? i18n("Still cold: a swimmer without a wetsuit would tire quickly.") : i18n("Mild enough for a swim, if the waves allow."))
        if (kind.key === "tides") {
            // rising or falling, from the hour before or after
            var h = Math.round(current * stepMinutes / 60), l = grid.data[2][n]
            var a = l[Math.max(0, h - 1)], b = l[Math.min(l.length - 1, h + 1)], change = b - a
            var next = h, up = change > 0
            while (next < l.length - 1 && (up ? l[next + 1] >= l[next] : l[next + 1] <= l[next])) next++
            return lead + (v[n] < 0.1 ? i18n("hardly any current.") : i18n("current of %1 knots, flowing to the %2.", v[n].toFixed(1), compass(other(1)))) + " "
                 + (Math.abs(change) < 0.04 ? i18n("The tide is about to turn.") : up ? i18n("The tide is coming in.") : i18n("The tide is going out."))
                 + (next < l.length - 1 && next > h ? " " + (up ? i18n("High water around %1.", clockText(grid.t0 + next * 3600)) : i18n("Low water around %1.", clockText(grid.t0 + next * 3600))) : "")
        }
        var wind = other(3), from = other(4), every = other(2)
        return lead + (typeof wind === "number" ? i18n("wind %1 %2. ", compass(from), windName(beaufort(wind))) : "")
             + i18n("%1 sea: waves of %2 m from the %3", seaState(v[n]).charAt(0).toUpperCase() + seaState(v[n]).slice(1), v[n].toFixed(1), compass(other(1)))
             + (every ? i18n(", %1 seconds apart.", Math.round(every)) + " " + (every >= 10 ? i18n("That's a long swell, from a storm far away or one that's been blowing for days.") : every < 6 ? i18n("Short and choppy: made by the wind blowing here.") : "") : ".")
    }

    // ---- cloud, temperature, snow, storms and the jet stream, in words ----
    function speedText(ms) { return imperial ? i18n("%1 mph", Math.round(ms * 2.237)) : i18n("%1 km/h", Math.round(ms * 3.6)) }
    function snowText(cm) { return imperial ? i18n("%1 in", (cm / 2.54).toFixed(1)) : i18n("%1 cm", cm.toFixed(1)) }
    function stormWord(cape) {
        return cape < 100 ? i18n("none") : cape < 400 ? i18n("low") : cape < 1200 ? i18n("some") : cape < 2500 ? i18n("high") : i18n("very high")
    }
    // snow falling at a place from now until an hour from now, in cm
    function snowSum(x, y, hours) {
        var sum = 0
        for (var h = 1; h <= Math.min(hours, span); h++) sum += Math.max(0, between(grid.data[0].map(function(p) { return p[h] }), x, y))
        return sum
    }
    // the jet stream straight above and below a point on the map: { y: where it's strongest, ms }
    function jetNear(x) {
        var v = valuesAt(current), best = { y: 0, ms: -1 }
        for (var i = 0; i <= 40; i++) {
            var s = between(v, x, i / 40)
            if (s > best.ms) best = { y: i / 40, ms: s }
        }
        return best
    }
    function skySummary() {
        if (!ready || rain) return ""
        var v = valuesAt(current), here = between(v, 0.5, 0.5), top = Math.max.apply(null, v), low = Math.min.apply(null, v)
        if (kind.key === "cloud")
            return here < 15 ? i18n("Clear sky here") : here < 45 ? i18n("Mostly clear here, %1% cloud", Math.round(here)) : here < 85 ? i18n("Broken cloud here, %1% covered", Math.round(here)) : i18n("Overcast here, %1% covered", Math.round(here))
        if (kind.key === "temperature") return i18n("%1 here, %2 to %3 across the map", degrees(here), degrees(low), degrees(top))
        if (kind.key === "snow") {
            var any = grid.data[0].some(function(p) { return p.some(function(s) { return s >= 0.05 }) })
            if (!any) return i18n("No snow on this map in the next %1 hours", span)
            var sum = snowSum(0.5, 0.5, span)
            return sum < 0.1 ? i18n("No snow here in the next %1 hours, but some on the map", span) : i18n("Snow here: about %1 in the next %2 hours", snowText(sum), span)
        }
        if (kind.key === "storm") return top < 100 ? i18n("No storm risk on this map") : i18n("Storm risk here: %1. Highest on the map: %2", stormWord(here), stormWord(top))
        var jet = jetNear(0.5)
        if (jet.ms < 30) return i18n("No jet stream near here. Strongest on the map: %1", speedText(top))
        return Math.abs(jet.y - 0.5) < 0.08 ? i18n("The jet stream is overhead: %1", speedText(jet.ms))
             : jet.y < 0.5 ? i18n("The jet stream is to the north: %1", speedText(jet.ms)) : i18n("The jet stream is to the south: %1", speedText(jet.ms))
    }
    function explainSky(x, y) {
        var v = Math.max(kind.key === "temperature" ? -999 : 0, between(valuesAt(current), x, y))
        function other(w) { return grid.data[w] ? between(valuesAt(current, w), x, y) : 0 }
        if (kind.key === "cloud") {
            if (v < 10) return i18n("Clear sky. On a winter night that lets the warmth out: expect frost or fog.")
            var l = other(1), m = other(2), h = other(3), lead = i18n("%1% of the sky covered. ", Math.round(Math.min(100, v)))
            if (l >= m && l >= h) return lead + i18n("Mostly low cloud, under 2 km: the grey, flat or puffy kind that brings drizzle and showers.")
            if (m >= h) return lead + i18n("Mostly middle cloud, 2 to 6 km up. When it thickens and lowers, rain is often a few hours away.")
            return lead + i18n("Mostly high cloud, above 6 km: thin and icy, and the sun still shines through. Often the first sign of a front coming.")
        }
        if (kind.key === "temperature") {
            var f = other(1)
            return i18n("%1.", degrees(v)) + " " + (f < v - 2 ? i18n("The wind makes it feel like %1.", degrees(f)) : f > v + 2 ? i18n("The damp air makes it feel like %1.", degrees(f)) : i18n("It feels about the same as it is."))
                 + (v < 0.5 ? " " + i18n("Freezing: ice wherever it's wet.") : v < 3 ? " " + i18n("Close to freezing: ice is possible, as the ground gets colder than the air.") : "")
        }
        if (kind.key === "snow") {
            var hour = Math.round(current * stepMinutes / 60), all = snowSum(x, y, span), lying = Math.max(0, other(1) * 100)
            return (v < 0.05 ? i18n("No snow falling.") : v < 0.5 ? i18n("Light snow.") : v < 2 ? i18n("Steady snow, %1 an hour.", snowText(v)) : i18n("Heavy snow, %1 an hour.", snowText(v))) + " "
                 + (all < 0.1 ? i18n("None is expected here in the next %1 hours.", span) : i18n("About %1 falls here in the next %2 hours.", snowText(all), span))
                 + (lying >= 1 ? " " + i18n("%1 is lying on the ground.", snowText(lying)) : "")
        }
        if (kind.key === "storm") {
            var wet = other(1) >= 0.2, n = Math.round(v)
            return v < 100 ? i18n("The air is stable here (%1 J/kg): no thunderstorms.", n)
                 : i18n("Storm risk: %1 (%2 J/kg, the energy rising air would have).", stormWord(v), n) + " "
                   + (wet ? i18n("Rain is falling too, so some of it may be thundery.") : i18n("Nothing is setting it off at this time: storms also need something to lift the air."))
        }
        var jet = jetNear(x), ms = v
        var north = placeAt(x, y)[0] > 0, colder = north ? y < jet.y : y > jet.y
        return i18n("Wind 10 km up: %1.", speedText(ms)) + " "
             + (jet.ms < 30 ? i18n("There's no jet stream near here, so weather systems move slowly.")
                : Math.abs(jet.y - y) < 0.06 ? i18n("This is the jet stream. Lows form along it and are carried with it, so it's where the wind and rain go.")
                : colder ? i18n("This is the cold side of the jet stream: cooler, showery air.") : i18n("This is the warm side of the jet stream: milder, and often more settled."))
    }

    function explainPressure(x, y) {
        var north = Math.atan(Math.sinh(Math.PI * (1 - 2 * (map.y0 + y * map.height) / map.world))) > 0
        for (var i = 0; i < centres.length; i++) {
            var c = centres[i]
            if (Math.abs(c.x - x) * map.width > 28 || Math.abs(c.y - y) * map.height > 28) continue
            return c.high ? i18n("High pressure, %1 hPa. The air is sinking here, so it's usually dry and settled. The wind goes %2 round it.", Math.round(c.hpa), north ? i18n("clockwise") : i18n("anticlockwise"))
                          : i18n("Low pressure, %1 hPa. The air is rising here, which makes cloud, rain and wind. The wind goes %2 round it.", Math.round(c.hpa), north ? i18n("anticlockwise") : i18n("clockwise"))
        }
        // the nearest point for the wind: directions can't be averaged
        var n = Math.round(y * (grid.rows - 1)) * grid.cols + Math.round(x * (grid.cols - 1))
        var ms = valuesAt(current, 1)[n], dir = valuesAt(current, 2)[n]
        var from = [i18n("north"), i18n("north-east"), i18n("east"), i18n("south-east"), i18n("south"), i18n("south-west"), i18n("west"), i18n("north-west")][Math.round(dir / 45) % 8]
        var speed = imperial ? i18n("%1 mph", Math.round(ms * 2.237)) : i18n("%1 km/h", Math.round(ms * 3.6))
        // how fast the pressure changes across 100 km
        var v = valuesAt(current), e = 0.02, km = 40075 * Math.cos(lat * Math.PI / 180) / map.world
        var px = (between(v, Math.min(1, x + e), y) - between(v, Math.max(0, x - e), y)) / (2 * e * map.width * km) * 100
        var py = (between(v, x, Math.min(1, y + e)) - between(v, x, Math.max(0, y - e))) / (2 * e * map.height * km) * 100
        var steep = Math.sqrt(px * px + py * py)
        return i18n("%1 hPa, wind from the %2 at %3.", Math.round(between(v, x, y)), from, speed) + " "
             + (steep > 2.2 ? i18n("The lines are close together here: strong winds.") : steep > 1 ? i18n("The lines are fairly close: a breeze or more.") : i18n("The lines are far apart here: light winds."))
    }

    // ---- playing ----
    // older frames are only fetched once someone plays or drags, a frame at a time
    function mayLoad() {
        var now = Date.now()
        asked = asked.filter(function(t) { return now - t < 60000 })
        return asked.length + map.tiles.length <= 90
    }
    function loadOlder() {
        if (loadFrom <= 0 || !mayLoad()) return false
        var now = Date.now(), a = asked.slice()
        for (var i = 0; i < map.tiles.length; i++) a.push(now)
        asked = a
        loadFrom = loadFrom - 1
        return true
    }
    property bool wantOlder: false
    Timer {
        interval: 350
        running: rv.active && rv.wantOlder && rv.loadFrom > 0
        repeat: true
        onTriggered: rv.loadOlder()
    }
    Timer {
        id: playTimer
        interval: rv.current === rv.nowAt || rv.current === rv.last ? 1200 : 420      // rest a moment on "now" and the end
        running: rv.active && rv.playing
        repeat: true
        onTriggered: {
            if (rv.current >= rv.nowAt && rv.gridBusy) return                // wait for the forecast map
            var n = rv.current + 1
            rv.current = n > (rv.gridFailed || rv.gridWaits ? rv.nowAt : rv.last) ? rv.firstAt : n
        }
    }

    // ================= heading =================
    RowLayout {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: 6
        PlasmaComponents.ToolButton {
            id: layerButton
            text: rv.kind.name
            icon.name: rv.kind.icon
            icon.source: rv.kind.picture ? Qt.resolvedUrl(rv.kind.picture) : ""
            onClicked: layerMenu.open()
            PlasmaComponents.ToolTip { text: i18n("What the map shows") }
            PlasmaComponents.Menu {
                id: layerMenu
                y: layerButton.height
                Repeater {
                    model: layers.list
                    PlasmaComponents.MenuItem {
                        required property var modelData
                        text: modelData.ready ? modelData.name : i18n("%1 (coming later)", modelData.name)
                        icon.name: modelData.icon
                        icon.source: modelData.picture ? Qt.resolvedUrl(modelData.picture) : ""
                        enabled: modelData.ready
                        onTriggered: rv.layerPicked(modelData.key)
                    }
                }
            }
        }
        PlasmaComponents.Label {
            text: rv.ahead ? (rv.steps[rv.current - rv.nowAt - 1] ? rv.dayText(rv.steps[rv.current - rv.nowAt - 1].t + rv.stepMinutes * 60) + " · " + i18n("forecast") : "")
                  : !rv.rain ? i18n("Now")
                  : rv.frames[rv.current]
                  ? rv.clockText(rv.frames[rv.current].time) + (rv.current === rv.frames.length - 1 ? " · " + i18n("now") : "")
                  : ""
            opacity: 0.75
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            text: !rv.located ? i18n("Waiting for the position of this place...")
                  : (rv.ahead || !rv.rain) && (rv.gridBusy || rv.gridWaits) ? (rv.gridWaits && !rv.gridBusy ? i18n("A lot asked for at once: the map will be here within a minute") : i18n("Getting the forecast map..."))
                  : (rv.ahead || !rv.rain) && rv.gridFailed ? i18n("Couldn't get the forecast map - trying again shortly")
                  : !rv.rain ? rv.summary
                  : rv.failed && !rv.frames.length ? i18n("Couldn't reach the radar service - trying again shortly") : rv.outlook
            font.bold: true
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }
        PlasmaComponents.ToolButton {
            icon.name: rv.playing ? "media-playback-pause" : "media-playback-start"
            enabled: rv.last > 0
            onClicked: { rv.wantOlder = true; rv.playing = !rv.playing; rv.needGrid() }
            PlasmaComponents.ToolTip { text: rv.playing ? i18n("Pause") : i18n("Play the radar, then the forecast") }
        }
        PlasmaComponents.ToolButton {
            id: modelButton
            visible: !rv.marine
            text: rv.chosen.brief
            icon.name: "view-statistics"
            onClicked: modelMenu.open()
            PlasmaComponents.ToolTip { text: i18n("Which weather centre's forecast to show. Switch between them: where they agree, it's more likely right") }
            PlasmaComponents.Menu {
                id: modelMenu
                y: modelButton.height
                Repeater {
                    model: rv.models
                    PlasmaComponents.MenuItem {
                        required property var modelData
                        text: modelData.name
                        checkable: true
                        checked: rv.chosen.key === modelData.key
                        onTriggered: rv.modelPicked(modelData.key)
                    }
                }
            }
        }
        PlasmaComponents.ToolButton {
            id: hoursButton
            text: i18n("+%1 hr", rv.span)
            icon.name: "chronometer"
            onClicked: hoursMenu.open()
            PlasmaComponents.ToolTip { text: i18n("How far ahead the forecast goes") }
            PlasmaComponents.Menu {
                id: hoursMenu
                y: hoursButton.height
                Repeater {
                    model: rv.rain ? [2, 6, 12, 24] : [24, 48, 72]
                    PlasmaComponents.MenuItem {
                        required property int modelData
                        text: i18n("Next %1 hours", modelData)
                        checkable: true
                        checked: rv.span === modelData
                        onTriggered: rv.hoursPicked(modelData)
                    }
                }
            }
        }
        PlasmaComponents.ToolButton {
            icon.name: "zoom-out"
            enabled: rv.zoom > rv.minZoom
            onClicked: rv.setZoom(rv.zoom - 1)
            PlasmaComponents.ToolTip { text: i18n("Zoom out") }
        }
        PlasmaComponents.ToolButton {
            icon.name: "zoom-in"
            enabled: rv.zoom < 9
            onClicked: rv.setZoom(rv.zoom + 1)
            PlasmaComponents.ToolTip { text: i18n("Zoom in") }
        }
    }
    function setZoom(z) {
        z = Math.max(minZoom, Math.min(9, z))
        if (z === zoom) return
        // other tiles are needed: start again from the frame on show
        playing = false
        wantOlder = false
        loadFrom = Math.max(0, frames.length - 1)
        current = rain ? loadFrom : Math.min(current, last)
        zoomPicked(z)
    }

    // ================= map =================
    Rectangle {
        id: map
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 4; bottom: timeline.top; bottomMargin: 6 }
        color: "#14181d"
        radius: 4
        clip: true

        // Web Mercator, in pixels at this zoom
        readonly property real world: 256 * Math.pow(2, rv.zoom)
        readonly property real px: (rv.lon + 180) / 360 * world
        readonly property real py: (1 - Math.asinh(Math.tan(rv.lat * Math.PI / 180)) / Math.PI) / 2 * world
        readonly property real x0: px - width / 2
        readonly property real y0: py - height / 2

        function pixel(la, lo) {
            return [(lo + 180) / 360 * world - x0, (1 - Math.asinh(Math.tan(la * Math.PI / 180)) / Math.PI) / 2 * world - y0]
        }

        // radar tiles: 512 px pictures, one zoom level out
        readonly property int tz: Math.min(7, rv.zoom - 1)
        readonly property real ts: 256 * Math.pow(2, rv.zoom - tz)
        readonly property var tiles: {
            var out = [], n = Math.pow(2, tz)
            if (width < 10 || height < 10) return out
            for (var x = Math.floor(x0 / ts); x * ts < x0 + width; x++)
                for (var y = Math.floor(y0 / ts); y * ts < y0 + height; y++)
                    if (y >= 0 && y < n) out.push({ x: x, y: y, k: tz + "/" + ((x % n) + n) % n + "/" + y })
            return out
        }

        Repeater {
            model: rv.located && rv.rain ? rv.frames : []
            Item {
                id: frameItem
                required property int index
                required property var modelData
                anchors.fill: parent
                visible: index === rv.current
                opacity: 0.8
                Repeater {
                    model: frameItem.index >= rv.loadFrom ? map.tiles : []
                    Image {
                        required property var modelData
                        x: Math.round(modelData.x * map.ts - map.x0)
                        y: Math.round(modelData.y * map.ts - map.y0)
                        width: map.ts; height: map.ts
                        asynchronous: true
                        smooth: rv.zoom > 8
                        // colour scheme 2 (the only free one), smoothed, snow shown
                        source: rv.host + frameItem.modelData.path + "/512/" + modelData.k + "/2/1_1.png"
                    }
                }
            }
        }

        // the forecast: a very small picture for each step, stretched smoothly over the map
        Image {
            readonly property bool ready: (rv.ahead || !rv.rain) && rv.grid !== null && rv.grid.key === rv.gridKey
            anchors.fill: parent
            visible: ready
            opacity: 0.8
            smooth: true
            cache: false
            source: ready ? rv.picture(rv.current) : ""
        }

        // the land, over the sea's colours
        Canvas {
            id: landShapes
            anchors.fill: parent
            visible: rv.marine
            readonly property string key: [visible, map.x0, map.y0, width, height, rv.zoom].join()
            onKeyChanged: requestPaint()
            property var cache: ({})
            function tile(k) {
                if (cache[k] === undefined) {
                    cache[k] = null
                    if (LandIndex.have[k]) {
                        try {
                            cache[k] = Qt.createQmlObject('import QtQml\nimport "land/' + k + '.js" as M\nQtObject { property var d: M.land }',
                                                          landShapes, Qt.resolvedUrl("../radarmap.qml")).d
                        } catch (e) { console.log("Atmosphere sea map: land tile", k, e) }
                    }
                }
                return cache[k]
            }
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (!visible) return
                // the shipping areas first: the land hides the part of them that's ashore
                ctx.strokeStyle = "rgba(255,255,255,0.55)"
                ctx.lineWidth = 1
                ctx.beginPath()
                for (var i = 0; i < SeaAreas.list.length; i++) {
                    var c = SeaAreas.list[i][3]
                    for (var j = 0; j < c.length; j++) {
                        if (c[j][2]) continue                          // that side is the coast
                        var p = map.pixel(c[j][0], c[j][1]), q = map.pixel(c[(j + 1) % c.length][0], c[(j + 1) % c.length][1])
                        ctx.moveTo(p[0], p[1]); ctx.lineTo(q[0], q[1])
                    }
                }
                ctx.stroke()
                var m = 256 * Math.pow(2, rv.zoom - 6), u = m / 4096
                ctx.fillStyle = ctx.strokeStyle = "#1b2027"
                ctx.fillRule = Qt.OddEvenFill
                for (var x = Math.floor(map.x0 / m); x * m < map.x0 + width; x++)
                    for (var y = Math.floor(map.y0 / m); y * m < map.y0 + height; y++) {
                        var k = ((x % 64) + 64) % 64 + "_" + y, ox = x * m - map.x0, oy = y * m - map.y0
                        // half a pixel more, or the joins between tiles would show
                        if (LandIndex.full[k]) { ctx.fillRect(ox - 0.5, oy - 0.5, m + 1, m + 1); continue }
                        var t = tile(k)
                        if (!t) continue
                        ctx.beginPath()
                        for (i = 0; i < t.length; i++) {
                            var l = t[i], a = l[0], b = l[1]
                            ctx.moveTo(ox + a * u, oy + b * u)
                            for (j = 2; j < l.length; j += 2) { a += l[j]; b += l[j + 1]; ctx.lineTo(ox + a * u, oy + b * u) }
                            ctx.closePath()
                        }
                        ctx.fill()
                        ctx.stroke()                                   // or the joins between tiles would show
                    }
            }
        }

        // coastlines, borders, counties and towns, over the radar
        Canvas {
            id: outlines
            anchors.fill: parent
            readonly property string key: [map.x0, map.y0, width, height, rv.zoom, rv.located, rv.active, rv.kind.key].join()
            onKeyChanged: requestPaint()
            property var cache: ({})
            function tile(x, y) {
                var k = x + "_" + y
                if (cache[k] === undefined) {
                    cache[k] = null
                    if (MapIndex.have[k]) {
                        try {
                            var o = Qt.createQmlObject('import QtQml\nimport "map/' + k + '.js" as M\n'
                                + 'QtObject { property var d: ({ coast: M.coast, border: M.border, county: M.county, town: M.town }) }',
                                outlines, Qt.resolvedUrl("../radarmap.qml"))
                            cache[k] = o.d
                        } catch (e) { console.log("Atmosphere radar: map tile", k, e) }
                    }
                }
                return cache[k]
            }
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (!rv.located || !rv.active) return
                var m = 256 * Math.pow(2, rv.zoom - 6), u = m / 4096, seen = []
                for (var x = Math.floor(map.x0 / m); x * m < map.x0 + width; x++)
                    for (var y = Math.floor(map.y0 / m); y * m < map.y0 + height; y++) {
                        var t = tile(((x % 64) + 64) % 64, y)
                        if (t) seen.push([t, x * m - map.x0, y * m - map.y0])
                    }
                function draw(which, colour, w) {
                    ctx.strokeStyle = colour
                    ctx.lineWidth = w
                    ctx.beginPath()
                    for (var i = 0; i < seen.length; i++) {
                        var ls = seen[i][0][which], ox = seen[i][1], oy = seen[i][2]
                        for (var j = 0; j < ls.length; j++) {
                            var l = ls[j], a = l[0], b = l[1]
                            ctx.moveTo(ox + a * u, oy + b * u)
                            for (var k = 2; k < l.length; k += 2) {
                                a += l[k]; b += l[k + 1]
                                ctx.lineTo(ox + a * u, oy + b * u)
                            }
                        }
                    }
                    ctx.stroke()
                }
                if (rv.zoom > 5) draw("county", "rgba(150,165,180,0.35)", 1)
                draw("border", "rgba(200,210,220,0.75)", 1.4)
                draw("coast", "rgba(225,232,240,0.85)", 1.4)
                // towns: bigger ones first; none on top of another or of the place itself
                ctx.lineJoin = "round"
                ctx.font = "11px sans-serif"
                var most = (rv.marine || rv.kind.key === "temperature") && rv.zoom < 6 ? -1 : rv.zoom < 4 ? 0 : rv.zoom < 6 ? 2 : rv.zoom < 7 ? 5 : rv.zoom < 8 ? 7 : 12
                var boxes = [[width / 2 - 60, height / 2 - 14, width / 2 + 60, height / 2 + 28]]
                for (var i = 0; i < seen.length; i++) {
                    var ts = seen[i][0].town
                    for (var j = 0; j < ts.length; j++) {
                        if (ts[j][3] > most) continue
                        var tx = seen[i][1] + ts[j][1] * u, ty = seen[i][2] + ts[j][2] * u
                        var tw = ctx.measureText(ts[j][0]).width
                        var bx = [tx - 4, ty - 9, tx + tw + 9, ty + 7]
                        if (bx[0] < 2 || bx[2] > width - 2 || bx[1] < 2 || bx[3] > height - 20) continue
                        if (boxes.some(function(o) { return bx[0] < o[2] && bx[2] > o[0] && bx[1] < o[3] && bx[3] > o[1] })) continue
                        boxes.push(bx)
                        ctx.fillStyle = "rgba(235,240,245,0.9)"
                        ctx.beginPath(); ctx.arc(tx, ty, 1.8, 0, 2 * Math.PI); ctx.fill()
                        ctx.lineWidth = 3
                        ctx.strokeStyle = "rgba(10,13,17,0.75)"
                        ctx.strokeText(ts[j][0], tx + 5, ty + 4)
                        ctx.fillText(ts[j][0], tx + 5, ty + 4)
                    }
                }
            }
        }

        // arrows for the sea and the jet stream, the temperatures, and the shipping forecast areas
        Canvas {
            id: seaMarks
            anchors.fill: parent
            visible: rv.marine || rv.kind.key === "jet" || rv.kind.key === "temperature"
            readonly property string what: [visible, rv.temperatureType, rv.current, rv.ready, rv.grid ? rv.grid.key + rv.grid.made : "", map.x0, map.y0].join()
            onWhatChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (!visible) return
                var px = map.pixel
                if (rv.ready && rv.kind.dir !== undefined) {
                    var g = rv.grid, v = rv.valuesAt(rv.current), dir = rv.valuesAt(rv.current, rv.kind.dir)
                    ctx.strokeStyle = "rgba(10,20,30,0.75)"
                    ctx.lineWidth = 1.5
                    ctx.beginPath()
                    for (var y = 0; y < g.rows; y++)
                        for (var x = 0; x < g.cols; x++) {
                            var n = y * g.cols + x
                            if (typeof v[n] !== "number" || typeof dir[n] !== "number" || (!rv.marine && v[n] < 28)) continue
                            var len = 7 + Math.min(17, v[n] * (rv.kind.key === "tides" ? 6 : rv.marine ? 2.2 : 0.2)), t = (dir[n] + (rv.kind.towards ? -90 : 90)) * Math.PI / 180
                            var cx = x / (g.cols - 1) * width, cy = y / (g.rows - 1) * height, ux = Math.cos(t), uy = Math.sin(t)
                            var ex = cx + ux * len / 2, ey = cy + uy * len / 2
                            ctx.moveTo(cx - ux * len / 2, cy - uy * len / 2); ctx.lineTo(ex, ey)
                            ctx.moveTo(ex - ux * 5 - uy * 3, ey - uy * 5 + ux * 3); ctx.lineTo(ex, ey); ctx.lineTo(ex - ux * 5 + uy * 3, ey - uy * 5 - ux * 3)
                        }
                    ctx.stroke()
                }
                ctx.lineJoin = "round"
                if (rv.ready && rv.kind.key === "temperature") {
                    var tg = rv.grid, tv = rv.valuesAt(rv.current)
                    ctx.font = "bold 12px sans-serif"
                    ctx.lineWidth = 3
                    ctx.strokeStyle = "rgba(10,13,17,0.8)"
                    ctx.fillStyle = "#ffffff"
                    for (var r = 1; r < tg.rows - 1; r += 2)
                        for (var c = 1 + (r - 1) / 2 % 2; c < tg.cols - 1; c += 2) {
                            var label = rv.degrees(tv[r * tg.cols + c]), lx = c / (tg.cols - 1) * width, ly = r / (tg.rows - 1) * height
                            if (Math.abs(lx - width / 2) < 45 && Math.abs(ly - height / 2) < 30) continue      // the place is there
                            ctx.strokeText(label, lx - ctx.measureText(label).width / 2, ly + 4)
                            ctx.fillText(label, lx - ctx.measureText(label).width / 2, ly + 4)
                        }
                }
                if (!rv.marine) return
                // names, where there's room for them
                ctx.font = "bold " + (rv.zoom < 5 ? 9 : 11) + "px sans-serif"
                for (var i = 0; i < SeaAreas.list.length; i++) {
                    var s = SeaAreas.list[i], w = ctx.measureText(s[0]).width, at = px(s[1], s[2]), xs = s[3].map(function(q) { return px(q[0], q[1])[0] })
                    if (w > (Math.max.apply(null, xs) - Math.min.apply(null, xs)) * 1.25) continue
                    if (at[0] - w / 2 < 2 || at[0] + w / 2 > width - 2 || at[1] < 10 || at[1] > height - 18) continue
                    ctx.lineWidth = 3
                    ctx.strokeStyle = "rgba(10,13,17,0.8)"
                    ctx.strokeText(s[0], at[0] - w / 2, at[1] + 4)
                    ctx.fillStyle = "#ffffff"
                    ctx.fillText(s[0], at[0] - w / 2, at[1] + 4)
                }
            }
        }

        // isobars, wind arrows, highs and lows
        Canvas {
            id: isobars
            anchors.fill: parent
            visible: rv.kind.key === "pressure" && rv.grid !== null && rv.grid.data !== undefined && rv.grid.key === rv.gridKey
            readonly property string what: visible + "/" + rv.current + "/" + (rv.grid ? rv.grid.key + rv.grid.made : "")
            onWhatChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (!visible || !rv.grid) return
                var g = rv.grid, v = rv.valuesAt(rv.current), fine = rv.finer(v), w = fine.w, h = fine.h, f = fine.f
                var sx = width / (w - 1), sy = height / (h - 1)
                var lo = Math.min.apply(null, f), hi = Math.max.apply(null, f), gap = rv.zoom > 6 ? 2 : 4
                var labels = []
                ctx.font = "10px sans-serif"
                for (var level = Math.ceil(lo / gap) * gap; level <= hi; level += gap) {
                    var mids = []
                    ctx.beginPath()
                    for (var y = 0; y < h - 1; y++)
                        for (var x = 0; x < w - 1; x++) {
                            // where the line crosses the sides of this square
                            var a = f[y * w + x] - level, b = f[y * w + x + 1] - level
                            var c = f[(y + 1) * w + x + 1] - level, d = f[(y + 1) * w + x] - level, p = []
                            if (a < 0 !== b < 0) p.push((x + a / (a - b)) * sx, y * sy)
                            if (b < 0 !== c < 0) p.push((x + 1) * sx, (y + b / (b - c)) * sy)
                            if (d < 0 !== c < 0) p.push((x + d / (d - c)) * sx, (y + 1) * sy)
                            if (a < 0 !== d < 0) p.push(x * sx, (y + a / (a - d)) * sy)
                            for (var i = 0; i + 3 < p.length; i += 4) {
                                ctx.moveTo(p[i], p[i + 1]); ctx.lineTo(p[i + 2], p[i + 3])
                                mids.push([(p[i] + p[i + 2]) / 2, (p[i + 1] + p[i + 3]) / 2])
                            }
                        }
                    ctx.lineWidth = level % 20 === 0 ? 2 : 1.2
                    ctx.strokeStyle = "rgba(255,255,255,0.75)"
                    ctx.stroke()
                    // its number, once, away from the others and the edges
                    var best = null, far = 45
                    for (var m = 0; m < mids.length; m += 3) {
                        var q = mids[m]
                        if (q[0] < 25 || q[0] > width - 25 || q[1] < 14 || q[1] > height - 26) continue
                        var near = Math.min(Math.abs(q[0] - width / 2) + Math.abs(q[1] - height / 2), 200)
                        for (var l = 0; l < labels.length; l++)
                            near = Math.min(near, Math.abs(q[0] - labels[l][0]) + Math.abs(q[1] - labels[l][1]))
                        if (near > far) { far = near; best = q }
                    }
                    if (best) labels.push([best[0], best[1], level])
                }
                for (l = 0; l < labels.length; l++) {
                    var tw = ctx.measureText(labels[l][2]).width
                    ctx.fillStyle = "rgba(20,24,29,0.85)"
                    ctx.fillRect(labels[l][0] - tw / 2 - 2, labels[l][1] - 7, tw + 4, 13)
                    ctx.fillStyle = "#ffffff"
                    ctx.fillText(labels[l][2], labels[l][0] - tw / 2, labels[l][1] + 4)
                }
                // wind: arrows point the way it blows, longer is stronger
                var speed = rv.valuesAt(rv.current, 1), dir = rv.valuesAt(rv.current, 2)
                ctx.strokeStyle = "rgba(150,225,255,0.85)"
                ctx.lineWidth = 1.4
                ctx.beginPath()
                for (var j = 1; j < g.rows - 1; j += 2)
                    for (i = 1; i < g.cols - 1; i += 2) {
                        var n = j * g.cols + i, len = 6 + Math.min(26, speed[n] * 1.5), t = (dir[n] + 90) * Math.PI / 180
                        var cx = i / (g.cols - 1) * width, cy = j / (g.rows - 1) * height, ux = Math.cos(t), uy = Math.sin(t)
                        var ex = cx + ux * len / 2, ey = cy + uy * len / 2
                        ctx.moveTo(cx - ux * len / 2, cy - uy * len / 2); ctx.lineTo(ex, ey)
                        ctx.moveTo(ex - ux * 5 - uy * 3, ey - uy * 5 + ux * 3); ctx.lineTo(ex, ey); ctx.lineTo(ex - ux * 5 + uy * 3, ey - uy * 5 - ux * 3)
                    }
                ctx.stroke()
                rv.findCentres(v, fine)
            }
        }
        Repeater {
            model: isobars.visible ? rv.centres : []
            Column {
                required property var modelData
                x: modelData.x * map.width - width / 2; y: modelData.y * map.height - height / 2
                spacing: -4
                PlasmaComponents.Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: parent.modelData.high ? i18nc("high pressure on a weather map", "H") : i18nc("low pressure on a weather map", "L")
                    color: parent.modelData.high ? "#ffb35c" : "#7cc4ff"
                    font.pixelSize: 24; font.bold: true
                    style: Text.Outline; styleColor: "#101418"
                }
                PlasmaComponents.Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Math.round(parent.modelData.hpa)
                    color: "#ffffff"; font.pixelSize: 11
                    style: Text.Outline; styleColor: "#101418"
                }
            }
        }

        // the place
        Rectangle {
            visible: rv.located
            anchors.centerIn: parent
            width: 14; height: 14; radius: 7
            color: "#ffffff"
            Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: "#2f7bff" }
        }
        PlasmaComponents.Label {
            visible: rv.located && rv.placeName !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 + 8
            text: rv.placeName
            color: "#ffffff"
            font.pixelSize: 12
            font.bold: true
            style: Text.Outline
            styleColor: "#101418"
        }

        // scale
        Column {
            anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
            readonly property real mpp: 156543.03 * Math.cos(rv.lat * Math.PI / 180) / Math.pow(2, rv.zoom)
            readonly property real unit: rv.imperial ? 1609.344 : 1000
            readonly property int size: {
                var most = 110 * mpp / unit, s = [1, 2, 5, 10, 20, 50, 100, 200, 500], r = 1
                for (var i = 0; i < s.length; i++) if (s[i] <= most) r = s[i]
                return r
            }
            spacing: 1
            PlasmaComponents.Label {
                text: parent.size + (rv.imperial ? " mi" : " km")
                color: "#ffffff"; font.pixelSize: 11
                style: Text.Outline; styleColor: "#101418"
            }
            Rectangle { width: parent.size * parent.unit / parent.mpp; height: 2; color: "#ffffff" }
        }
        // what the colours mean
        Row {
            visible: rv.ready && !rv.rain && ["pressure", "cloud"].indexOf(rv.kind.key) < 0 && map.width > 560
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
            spacing: 1
            Repeater {
                model: parent.visible ? rv.kind.stops.filter(function(s) { return s[4] > 0 }) : []
                Rectangle {
                    required property var modelData
                    width: Math.max(38, keyLabel.implicitWidth + 10); height: 15
                    color: Qt.rgba(modelData[1] / 255, modelData[2] / 255, modelData[3] / 255, 0.9)
                    PlasmaComponents.Label {
                        id: keyLabel
                        anchors.centerIn: parent
                        text: rv.keyText(parent.modelData[0])
                        color: "#ffffff"; font.pixelSize: 10; font.bold: true
                        style: Text.Outline; styleColor: "#101418"
                    }
                }
            }
        }
        // credits
        PlasmaComponents.Label {
            id: credit
            anchors { right: parent.right; bottom: parent.bottom; margins: 5 }
            text: rv.rain ? i18n("Radar: RainViewer · Forecast: Open-Meteo · Map: Natural Earth") : i18n("Forecast: Open-Meteo · Map: Natural Earth")
            color: "#ffffff"
            opacity: 0.6
            font.pixelSize: 9
            font.underline: creditArea.containsMouse
            MouseArea {
                id: creditArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally(rv.rain ? "https://www.rainviewer.com/" : "https://open-meteo.com/")
            }
        }

        // point at the map to have it explained
        HoverHandler { id: pointer; enabled: rv.ready && !rv.rain }
        Rectangle {
            readonly property string says: pointer.hovered && pointer.enabled ? rv.explain(pointer.point.position.x / map.width, pointer.point.position.y / map.height) : ""
            visible: says !== ""
            // out of the way of the pointer
            anchors { horizontalCenter: parent.horizontalCenter; margins: 6
                      top: pointer.point.position.y > map.height / 2 ? parent.top : undefined
                      bottom: pointer.point.position.y > map.height / 2 ? undefined : parent.bottom }
            width: Math.min(map.width - 12, explained.implicitWidth + 16); height: explained.implicitHeight + 8
            radius: 4
            color: "#e6101418"
            PlasmaComponents.Label {
                id: explained
                anchors.centerIn: parent
                width: Math.min(map.width - 28, implicitWidth)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "#ffffff"; font.pixelSize: 12
                text: parent.says
            }
        }

        WheelHandler {
            property real turned: 0
            onWheel: function(ev) {
                turned += ev.angleDelta.y
                if (Math.abs(turned) >= 120) { rv.setZoom(rv.zoom + (turned > 0 ? 1 : -1)); turned = 0 }
            }
        }
    }

    // ================= timeline: radar behind us, forecast ahead =================
    Item {
        id: timeline
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 24 + slider.height + 14
        readonly property real edge: slider.handle ? slider.handle.width / 2 : 8
        readonly property real gap: rv.last > 0 ? (width - 2 * edge) / rv.last : 0
        function at(i) { return edge + i * gap }

        // rain here at each step, standing on the time it belongs to
        Repeater {
            model: rv.rain ? rv.steps : []
            Item {
                id: bar
                required property int index
                required property var modelData
                x: timeline.at(rv.nowAt + 1 + index) - width / 2
                width: timeline.gap; height: 24
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 1; rightMargin: 1 }
                    height: bar.modelData.top >= 0.1 ? Math.min(22, 5 + bar.modelData.top * 8) : 0
                    radius: 2
                    color: bar.modelData.top < 0.6 ? "#7cc4ff" : bar.modelData.top < 2 ? "#3d8bff" : "#9a4dff"
                }
                HoverHandler { id: over }
                PlasmaComponents.ToolTip {
                    visible: over.hovered
                    text: rv.dayText(bar.modelData.t) + " - " + rv.clockText(bar.modelData.t + rv.stepMinutes * 60) + "  " + bar.modelData.mm.toFixed(1) + " mm"
                }
            }
        }
        PlasmaComponents.Slider {
            id: slider
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 24 }
            from: 0
            to: Math.max(1, rv.last)
            stepSize: 1
            enabled: rv.last > 0
            value: rv.current
            onMoved: {
                var v = Math.round(value)
                rv.playing = false
                if (v < rv.nowAt) rv.wantOlder = true
                rv.current = Math.max(rv.firstAt, v)
            }
        }
        // where the radar ends and the forecast starts
        Rectangle {
            visible: rv.rain && rv.frames.length > 0
            x: timeline.at(rv.nowAt); y: 12
            width: 1; height: slider.height + 12
            color: Kirigami.Theme.textColor
            opacity: 0.5
        }
        component Mark: PlasmaComponents.Label {
            property int step
            x: Math.max(0, Math.min(timeline.width - width, timeline.at(step) - width / 2))
            anchors.bottom: parent.bottom
            font.pixelSize: 11
            opacity: 0.6
        }
        Mark { visible: rv.rain && rv.frames.length > 1; step: 0; text: i18n("2 hr ago") }
        Mark { visible: !rv.rain || rv.frames.length > 0; step: rv.nowAt; text: i18n("Now"); opacity: 0.9; font.bold: true }
        Repeater {
            // four times along the forecast
            model: rv.steps.length ? 4 : 0
            Mark {
                required property int index
                readonly property int n: Math.round((index + 1) * rv.steps.length / 4)
                step: rv.nowAt + n
                text: rv.steps[n - 1] ? rv.dayText(rv.steps[n - 1].t + rv.stepMinutes * 60) : ""
            }
        }
    }
}
