/*
 * X-Seti - Dec 2026 - Atmosphere: the tide at one place on the coast, as a curve
 *
 * Takes the barograph's place in the Now view, on the same 48 hours, so the hour picked there stays picked.
 * Heights every 15 minutes from Open-Meteo's sea model (cells of about 8 km), above and below the average sea
 * level. Times are within about half an hour of the published tables on open coasts, worse up estuaries:
 * for interest only, and it says so. Nothing is fetched unless `active`.
 */
// Functions - refresh, moved, levelAt, dayText, metres, nextTurn, sayAt
import QtQuick
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../../code/ports.js" as Ports

Item {
    id: tc
    property bool active: false
    property real lat: 52                     // the weather's place
    property real lon: 0
    property string picked: ""                // {"name","lat","lon"}, or "" for the nearest port
    property real from: 0                     // the hours on show, epoch seconds
    property real to: 1
    property real at: 0                       // the hour picked
    property bool clock12: false
    property bool imperial: false

    readonly property var place: {
        try { var p = JSON.parse(picked); if (p && p.name) return p } catch (e) {}
        return Ports.nearest(lat, lon)
    }
    readonly property string placeKey: place ? place.lat + "," + place.lon : ""
    property var levels: null                 // { t0, v: [metres, every 15 minutes], turns }
    property bool failed: false
    property bool dry: false                  // no tide there
    property int turn: 0

    onActiveChanged: if (active && !levels) refresh()
    onPlaceKeyChanged: Qt.callLater(moved)
    Component.onCompleted: if (active) refresh()
    function moved() { levels = null; dry = false; if (active) refresh() }
    Timer { interval: tc.failed ? 60000 : 3600000; running: tc.active; repeat: true; onTriggered: tc.refresh() }

    function refresh() {
        if (!place) return
        var x = new XMLHttpRequest(), mine = ++turn
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || mine !== turn) return
            var d = null
            try { if (x.status === 200) d = JSON.parse(x.responseText).minutely_15 } catch (e) {}
            failed = !d
            if (!d) return
            var v = d.sea_level_height_msl
            dry = !v || !v.some(function(m) { return m !== null })
            levels = dry ? null : { t0: d.time[0], v: v, turns: Ports.turns(v) }
        }
        x.open("GET", "https://marine-api.open-meteo.com/v1/marine?latitude=" + Number(place.lat).toFixed(2) + "&longitude=" + Number(place.lon).toFixed(2)
               + "&minutely_15=sea_level_height_msl&timeformat=unixtime&past_days=2&forecast_days=4")
        x.send()
    }

    // ---- in words ----
    function levelAt(sec) {
        var i = (sec - levels.t0) / 900, a = Math.floor(i), v = levels.v
        if (a < 0 || a + 1 >= v.length || v[a] === null || v[a + 1] === null) return null
        return v[a] + (v[a + 1] - v[a]) * (i - a)
    }
    function dayText(sec) {
        var d = new Date(sec * 1000)
        return (d.getDate() !== new Date().getDate() ? Qt.formatDate(d, "ddd") + " " : "") + Qt.formatTime(d, clock12 ? "h:mm AP" : "HH:mm")
    }
    function metres(m) { return imperial ? i18n("%1 ft", Math.abs(m * 3.2808).toFixed(1)) : i18n("%1 m", Math.abs(m).toFixed(1)) }
    function nextTurn(sec) { return levels.turns.find(function(q) { return levels.t0 + q.i * 900 > sec }) ?? null }
    readonly property string summary: {
        if (!place) return i18n("Pick a place on the coast")
        if (dry) return i18n("No tide known there: pick a place right on the coast")
        if (!levels) return failed ? i18n("Couldn't get the tide - trying again shortly") : i18n("Getting the tide...")
        var now = Date.now() / 1000 + 0 * at, a = nextTurn(now), b = a ? nextTurn(levels.t0 + a.i * 900) : null
        if (!a) return ""
        function say(q) { return q.high ? i18n("high water about %1", dayText(levels.t0 + q.i * 900)) : i18n("low water about %1", dayText(levels.t0 + q.i * 900)) }
        return (a.high ? i18n("Coming in: %1", say(a)) : i18n("Going out: %1", say(a))) + (b ? i18n(", %1", say(b)) : "")
    }
    // the height at a time, and why tides differ
    function sayAt(sec) {
        if (!levels) return ""
        var m = levelAt(sec), q = nextTurn(sec)
        if (m === null || !q) return ""
        var before = null
        for (var i = 0; i < levels.turns.length; i++) if (levels.t0 + levels.turns[i].i * 900 <= sec) before = levels.turns[i]
        var d = Ports.sinceSyzygy(sec)
        return i18n("%1: %2 %3 average sea level, %4.", dayText(sec), metres(m), m >= 0 ? i18n("above") : i18n("below"), q.high ? i18n("coming in") : i18n("going out"))
             + (before ? " " + i18n("It moves %1 between low and high.", metres(q.m - before.m)) : "") + " "
             + (d < 4 ? i18n("Spring tides: the moon was new or full a few days ago, so sun and moon pull together and the range is big.")
              : d > 6.5 && d < 11 ? i18n("Neap tides: half moon, so the sun and moon pull at right angles and the range is small.")
              : d <= 6.5 ? i18n("The range is shrinking, from spring tides towards neaps.") : i18n("The range is growing, from neap tides towards springs."))
    }

    Canvas {
        id: curve
        anchors { fill: parent; bottomMargin: 15 }
        readonly property string what: [tc.from, tc.to, tc.at, tc.levels ? tc.placeKey + tc.levels.t0 : "", width, height].join()
        property color ink: Kirigami.Theme.textColor
        onWhatChanged: requestPaint()
        onInkChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var l = tc.levels
            if (!l || tc.to <= tc.from) return
            var top = 0.5
            for (var i = 0; i < l.v.length; i++) if (l.v[i] !== null) top = Math.max(top, Math.abs(l.v[i]))
            var h = height, w = width, half = h / 2 - 13                       // room for the labels
            function xOf(sec) { return (sec - tc.from) / (tc.to - tc.from) * w }
            function yOf(m) { return h / 2 - m / top * half }
            // the water
            ctx.beginPath()
            var started = false, lastX = 0
            for (i = 0; i < l.v.length; i++) {
                var t = l.t0 + i * 900
                if (l.v[i] === null || t < tc.from - 900 || t > tc.to + 900) continue
                lastX = xOf(t)
                if (!started) { ctx.moveTo(lastX, h); started = true }
                ctx.lineTo(lastX, yOf(l.v[i]))
            }
            ctx.lineTo(lastX, h); ctx.closePath()
            ctx.fillStyle = "rgba(61,139,255,0.35)"; ctx.fill()
            ctx.beginPath(); started = false
            for (i = 0; i < l.v.length; i++) {
                t = l.t0 + i * 900
                if (l.v[i] === null || t < tc.from - 900 || t > tc.to + 900) continue
                if (started) ctx.lineTo(xOf(t), yOf(l.v[i])); else ctx.moveTo(xOf(t), yOf(l.v[i]))
                started = true
            }
            ctx.strokeStyle = "#3d8bff"; ctx.lineWidth = 2; ctx.stroke()
            // average sea level, and now
            ctx.lineWidth = 1; ctx.strokeStyle = Qt.alpha(ink, 0.2)
            ctx.beginPath(); ctx.moveTo(0, yOf(0)); ctx.lineTo(w, yOf(0)); ctx.stroke()
            var n = xOf(Date.now() / 1000)
            ctx.strokeStyle = Qt.alpha(ink, 0.4); ctx.beginPath(); ctx.moveTo(n, 0); ctx.lineTo(n, h); ctx.stroke()
            // high and low water
            ctx.font = "10px sans-serif"; ctx.fillStyle = ink
            for (i = 0; i < l.turns.length; i++) {
                var q = l.turns[i], x = xOf(l.t0 + q.i * 900)
                if (x < 0 || x > w) continue
                var d = new Date((l.t0 + q.i * 900) * 1000), s = Qt.formatTime(d, tc.clock12 ? "h:mm AP" : "HH:mm") + "  " + (q.m < 0 ? "−" : "+") + tc.metres(q.m), tw = ctx.measureText(s).width
                ctx.fillText(s, Math.max(1, Math.min(w - tw - 1, x - tw / 2)), q.high ? yOf(q.m) - 4 : yOf(q.m) + 12)
            }
            var m = tc.levelAt(tc.at)
            if (m !== null) {
                ctx.fillStyle = Kirigami.Theme.highlightColor
                ctx.beginPath(); ctx.arc(Math.max(5, Math.min(w - 5, xOf(tc.at))), yOf(m), 5, 0, 2 * Math.PI); ctx.fill()
            }
        }
    }
    PlasmaComponents.Label {
        anchors.centerIn: curve
        visible: !tc.levels
        text: tc.summary
        opacity: 0.7
    }
}
