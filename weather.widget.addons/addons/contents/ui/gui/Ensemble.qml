/*
 * X-Seti - Dec 2026 - Atmosphere: how sure is the forecast? Many runs of it, drawn together
 *
 * The European model (ECMWF) is run 51 times with slightly different starting weather. Where the lines stay
 * together the forecast is sure; where they fan out it could go either way. Ten days, every three hours,
 * for temperature, pressure or rain (as the share of runs that are wet each day). Point at it for the numbers.
 * From Open-Meteo's ensemble service, on its own for each quantity and only when `active`; kept for three hours.
 */
// Functions - refresh, moved, take, at, dayText, say, summary
import QtQuick
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../../code/unit-utils.js" as UnitUtils

Item {
    id: en
    property bool active: false
    property bool located: true
    property real lat: 52
    property real lon: 0
    property int temperatureType: 0
    property string what: "temperature_2m"    // temperature_2m, pressure_msl or precipitation
    property bool clock12: false

    property var kept: ({})                   // what -> { at, t: [times], runs: [[values]], low, mid, high, top, bottom, days }
    readonly property var now: kept[what] ?? null
    property bool failed: false
    property int turn: 0
    onActiveChanged: if (active) refresh()
    onWhatChanged: Qt.callLater(refresh)
    onLatChanged: Qt.callLater(moved)
    onLonChanged: Qt.callLater(moved)
    Component.onCompleted: if (active) refresh()
    function moved() { kept = ({}); refresh() }
    Timer { interval: en.failed ? 60000 : 1800000; running: en.active; repeat: true; onTriggered: en.refresh() }

    function refresh() {
        if (!active || !located || (now && Date.now() - now.at < 10800000)) return
        var x = new XMLHttpRequest(), mine = ++turn, w = what
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || mine !== turn) return
            var h = null
            try { if (x.status === 200) h = JSON.parse(x.responseText).hourly } catch (e) {}
            failed = !h
            if (h) take(w, h)
        }
        x.open("GET", "https://ensemble-api.open-meteo.com/v1/ensemble?latitude=" + lat.toFixed(2) + "&longitude=" + lon.toFixed(2)
               + "&hourly=" + w + "&models=ecmwf_ifs025&forecast_days=10&temporal_resolution=hourly_3&timeformat=unixtime")
        x.send()
    }
    function take(w, h) {
        var runs = Object.keys(h).filter(function(k) { return k !== "time" }).map(function(k) { return h[k] })
        var o = { at: Date.now(), t: h.time, runs: runs, low: [], mid: [], high: [], top: -9999, bottom: 9999, days: [] }
        for (var i = 0; i < h.time.length; i++) {
            var v = runs.map(function(r) { return r[i] }).filter(function(q) { return typeof q === "number" }).sort(function(a, b) { return a - b })
            if (!v.length) { o.low.push(null); o.mid.push(null); o.high.push(null); continue }
            o.low.push(v[Math.floor(v.length * 0.1)]); o.mid.push(v[Math.floor(v.length / 2)]); o.high.push(v[Math.min(v.length - 1, Math.floor(v.length * 0.9))])
            o.top = Math.max(o.top, v[v.length - 1]); o.bottom = Math.min(o.bottom, v[0])
        }
        if (w === "precipitation") {
            // each day: how many runs have at least 1 mm, and how much
            var day = null
            for (i = 0; i < h.time.length; i++) {
                var d = new Date(h.time[i] * 1000 - 5400000), key = d.toDateString()      // each value is the three hours before it
                if (!day || day.key !== key) { day = { key: key, from: i, sums: runs.map(function() { return 0 }), n: 0 }; o.days.push(day) }
                for (var r = 0; r < runs.length; r++) day.sums[r] += runs[r][i] || 0
                day.n++; day.to = i
            }
            o.days = o.days.filter(function(q) { return q.n >= 3 })
            o.days.forEach(function(q) {
                q.wet = q.sums.filter(function(s) { return s >= 1 }).length / q.sums.length
                q.sums.sort(function(a, b) { return a - b })
                q.mid = q.sums[Math.floor(q.sums.length / 2)]; q.most = q.sums[Math.floor(q.sums.length * 0.9)]
            })
        }
        var k = Object.assign({}, kept); k[w] = o; kept = k
    }

    // ---- in words ----
    function dayText(sec, time) {
        var d = new Date(sec * 1000)
        return Qt.formatDate(d, "ddd d") + (time ? " " + Qt.formatTime(d, clock12 ? "h AP" : "HH:mm") : "")
    }
    function value(v) { return what === "pressure_msl" ? i18n("%1 hPa", Math.round(v)) : UnitUtils.getTemperatureNumberExt(v, temperatureType) }
    readonly property real wide: what === "pressure_msl" ? 14 : 6         // runs this far apart: no longer sure
    readonly property string summary: {
        if (!now) return ""
        if (what === "precipitation") {
            // today only while there are a few hours of it left
            var left = now.days.filter(function(q) { return now.t[q.to] > Date.now() / 1000 + 10800 })
            var sure = left.filter(function(q) { return q.wet >= 0.8 }).map(function(q) { return dayText(now.t[q.from], false) })
            var dry = left.filter(function(q) { return q.wet <= 0.15 }).map(function(q) { return dayText(now.t[q.from], false) })
            return (sure.length ? i18n("Rain is likely on %1.", sure.join(", ")) + " " : "") + (dry.length ? i18n("Probably dry on %1.", dry.join(", ")) : "") || i18n("Every day could go either way.")
        }
        // the first time the runs are far apart and stay so for a day (not one odd afternoon)
        for (var i = 0, n = 0; i < now.t.length; i++) {
            n = now.high[i] !== null && now.high[i] - now.low[i] > wide ? n + 1 : 0
            if (n === 5) return i - 4 < 8 ? i18n("The runs disagree already: hard to call.") : i18n("The runs agree until about %1. After that, treat it as a hint.", dayText(now.t[i - 4], false))
        }
        return i18n("The runs stay close together all ten days: a sure forecast.")
    }
    property real over: -1                    // pointer, 0-1 across, or -1
    readonly property string says: {
        if (!now) return ""
        if (over < 0) return what === "precipitation" ? i18n("Taller bars: more of the 51 runs have rain that day (1 mm or more). Near the top or the bottom is sure, the middle is a coin toss.")
                                                      : i18n("51 runs of the same forecast, each started from slightly different weather. Close together is sure, spread out isn't. The dark line is the middle one.")
        var i = Math.max(0, Math.min(now.t.length - 1, Math.round(over * (now.t.length - 1))))
        if (what === "precipitation") {
            var d = now.days.find(function(q) { return i >= q.from && i <= q.to })
            return !d ? "" : i18n("%1: %2 of 51 runs have rain.", dayText(now.t[d.from], false), Math.round(d.wet * 51)) + " "
                   + (d.most < 1 ? i18n("Hardly any even in the wetter ones.") : i18n("The middle one has %1 mm, a wet one %2 mm.", d.mid.toFixed(1), d.most.toFixed(0)))
        }
        if (now.mid[i] === null) return ""
        var gap = now.high[i] - now.low[i]
        return i18n("%1: most runs are between %2 and %3, the middle one is %4.", dayText(now.t[i], true), value(now.low[i]), value(now.high[i]), value(now.mid[i])) + " "
             + (gap < wide / 2 ? i18n("That's sure.") : gap < wide ? i18n("Fairly sure.") : i18n("It could go either way."))
    }

    Canvas {
        id: lines
        anchors { fill: parent; bottomMargin: 16 }
        readonly property string key: [en.what, en.now ? en.now.at : 0, en.temperatureType, width, height].join()
        property color ink: Kirigami.Theme.textColor
        onKeyChanged: requestPaint()
        onInkChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var o = en.now
            if (!o || width < 50) return
            var w = width, h = height, n = o.t.length
            function xOf(i) { return i / (n - 1) * w }
            ctx.font = "10px sans-serif"
            // a line at each midnight
            ctx.strokeStyle = Qt.alpha(ink, 0.13); ctx.lineWidth = 1
            for (var i = 0; i < n; i++) if (new Date(o.t[i] * 1000).getHours() < 3 && i > 0) { ctx.beginPath(); ctx.moveTo(xOf(i), 0); ctx.lineTo(xOf(i), h); ctx.stroke() }
            if (en.what === "precipitation") {
                for (var g = 0; g <= 100; g += 50) {
                    var gy = h - 4 - g / 100 * (h - 22)
                    ctx.strokeStyle = Qt.alpha(ink, 0.15); ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(w, gy); ctx.stroke()
                }
                for (i = 0; i < o.days.length; i++) {
                    var d = o.days[i], a = Math.max(0, xOf(d.from - 0.5)), b = Math.min(w, xOf(d.to + 0.5)), bar = Math.max(2, d.wet * (h - 22))
                    ctx.fillStyle = d.wet >= 0.8 ? "#2f7bff" : d.wet >= 0.4 ? "rgba(61,139,255,0.7)" : "rgba(110,175,255,0.5)"
                    ctx.fillRect(a + 4, h - 4 - bar, b - a - 8, bar)
                    var s = Math.round(d.wet * 100) + "%", m = d.mid >= 0.5 ? d.mid.toFixed(0) + " mm" : ""
                    ctx.fillStyle = ink
                    ctx.fillText(s, (a + b) / 2 - ctx.measureText(s).width / 2, h - 8 - bar)
                    if (m && bar > 20) { ctx.fillStyle = d.wet >= 0.4 ? "#ffffff" : "#17406e"; ctx.fillText(m, (a + b) / 2 - ctx.measureText(m).width / 2, h - 9) }
                }
                return
            }
            var pad = (o.top - o.bottom) * 0.04 + 0.3, hi = o.top + pad, lo = o.bottom - pad
            function yOf(v) { return (hi - v) / (hi - lo) * h }
            var gap = en.what === "pressure_msl" ? (hi - lo > 45 ? 20 : 10) : 5
            for (var l = Math.ceil(lo / gap) * gap; l < hi; l += gap) {
                ctx.strokeStyle = Qt.alpha(ink, l === 0 && en.what !== "pressure_msl" ? 0.45 : 0.15); ctx.beginPath(); ctx.moveTo(0, yOf(l)); ctx.lineTo(w, yOf(l)); ctx.stroke()
            }
            function path(v) {
                var on = false
                for (var i = 0; i < n; i++) { if (typeof v[i] !== "number") continue; if (on) ctx.lineTo(xOf(i), yOf(v[i])); else ctx.moveTo(xOf(i), yOf(v[i])); on = true }
            }
            var col = en.what === "pressure_msl" ? "232,163,61" : "226,88,62"
            // where eight runs in ten are
            ctx.beginPath(); path(o.high)
            for (i = n - 1; i >= 0; i--) if (o.low[i] !== null) ctx.lineTo(xOf(i), yOf(o.low[i]))
            ctx.closePath(); ctx.fillStyle = "rgba(" + col + ",0.16)"; ctx.fill()
            ctx.strokeStyle = "rgba(" + col + ",0.4)"; ctx.lineWidth = 0.8
            ctx.beginPath()
            for (var r = 0; r < o.runs.length; r++) path(o.runs[r])
            ctx.stroke()
            ctx.strokeStyle = ink; ctx.lineWidth = 2
            ctx.beginPath(); path(o.mid); ctx.stroke()
            for (l = Math.ceil(lo / gap) * gap; l < hi; l += gap) {
                if (yOf(l) < 11) continue
                ctx.fillStyle = Qt.alpha(ink, 0.7); ctx.fillText(en.what === "pressure_msl" ? l : UnitUtils.getTemperatureNumberExt(l, en.temperatureType), 2, yOf(l) - 2)
            }
        }
    }
    // the days
    Repeater {
        model: en.now ? 10 : 0
        PlasmaComponents.Label {
            required property int index
            readonly property int noon: index * 8 + 4
            visible: en.now !== null && noon < en.now.t.length
            anchors.bottom: parent.bottom
            x: en.now ? noon / (en.now.t.length - 1) * en.width - width / 2 : 0
            font.pixelSize: 11
            opacity: 0.7
            text: en.now && noon < en.now.t.length ? en.dayText(en.now.t[noon], false) : ""
        }
    }
    Rectangle { visible: en.over >= 0 && en.now !== null; x: en.over * parent.width; width: 1; height: lines.height; color: Kirigami.Theme.highlightColor }
    HoverHandler { onPointChanged: en.over = hovered ? Math.max(0, Math.min(1, point.position.x / en.width)) : -1; onHoveredChanged: if (!hovered) en.over = -1 }
    PlasmaComponents.Label {
        anchors.centerIn: lines
        visible: !en.now
        opacity: 0.7
        text: en.failed ? i18n("Couldn't get the runs - trying again shortly") : i18n("Getting 51 forecasts...")
    }
}
