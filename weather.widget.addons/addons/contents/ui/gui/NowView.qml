/*
 * X-Seti - Dec 2026 - Atmosphere: Now - one place's weather as a station plot, explained
 *
 * The symbol weather maps use for a weather station, drawn for your place: point at any part, or at the
 * list beside it, to see what it means. Below it, pressure as a barograph draws it, 24 hours back and 24
 * ahead: click or drag along it to see the plot for another hour.
 *
 * The numbers are Open-Meteo's (forecast models) for the place itself, or real ones from the nearest
 * airfield that reports (METAR, from the US Aviation Weather Center, worldwide, every half hour or hour).
 * Nothing is fetched unless `active`.
 * Plot layout and codes: World Meteorological Organization, as taught on metlink.org
 */
// Functions - refresh, findStation, readStation, num, plus, words, stateAt, visCode, visText, wind, kindOf, shape, part
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../../code/unit-utils.js" as UnitUtils
import "../../code/metar.js" as Metar
import "../../code/ports.js" as Ports

Item {
    id: nv

    property bool active: false
    property bool located: true
    property real lat: 52
    property real lon: 0
    property int temperatureType: 0
    property int windSpeedType: 0
    property bool clock12: false
    signal myForecast()
    property string stripKind: "pressure"        // at the bottom: pressure or tide; or runs, which fills the view
    readonly property bool runs: stripKind === "runs"
    property string runsOf: "temperature_2m"
    property string tidePlace: ""            // see TideCurve.qml
    signal stripPicked(string key)
    signal tidePlacePicked(string place)

    property var hours: null                 // Open-Meteo's "hourly"
    property int nowAt: 0
    property int at: 0                       // the hour on show
    property bool failed: false
    property string pointed: ""              // the part being pointed at
    readonly property var now: useStation && station ? station.state : hours ? stateAt(at) : null
    readonly property bool north: lat >= 0

    onActiveChanged: if (active) refresh()
    onLatChanged: Qt.callLater(moved)
    onLonChanged: Qt.callLater(moved)
    Component.onCompleted: if (active) refresh()
    function moved() { hours = null; station = null; useStation = false; if (active) refresh() }
    Timer { interval: nv.failed ? 60000 : 900000; running: nv.active; repeat: true; onTriggered: nv.refresh() }

    property int turn: 0
    function refresh() {
        if (!located) return
        findStation()
        var x = new XMLHttpRequest(), mine = ++turn
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || mine !== turn) return
            var d = null
            try { if (x.status === 200) d = JSON.parse(x.responseText).hourly } catch (e) {}
            failed = !d
            if (!d) return
            var sec = Date.now() / 1000, n = 0
            for (var i = 0; i < d.time.length; i++) if (Math.abs(d.time[i] - sec) < Math.abs(d.time[n] - sec)) n = i
            var off = hours ? at - nowAt : 0
            nowAt = n
            at = Math.max(6, Math.min(d.time.length - 1, n + off))
            hours = d
        }
        // six more hours back than shown, for "past weather"
        x.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + lat.toFixed(2) + "&longitude=" + lon.toFixed(2)
               + "&hourly=temperature_2m,dew_point_2m,pressure_msl,cloud_cover,cloud_cover_low,cloud_cover_mid,cloud_cover_high,"
               + "visibility,weather_code,wind_speed_10m,wind_direction_10m,wind_gusts_10m"
               + "&wind_speed_unit=ms&timeformat=unixtime&past_hours=30&forecast_hours=26")
        x.send()
    }

    // ---- the nearest real station ----
    property bool useStation: false
    property var station: null               // { id, name, km, state }
    property int stationTurn: 0
    function findStation() {
        var mine = ++stationTurn
        // seven hours of it, for the pressure change and past weather
        Metar.nearest(lat, lon, 7, function(found, reports) {
            if (mine !== stationTurn) return
            if (!found) { station = null; useStation = false; return }
            found.state = readStation(reports)
            station = found
        })
    }
    function readStation(l) {
        var o = l[0], hpa = function(x) { return x.slp || x.altim }
        // both ends of a change must be the same kind of pressure
        var base = l.every(function(x) { return x.slp }) ? "slp" : "altim"
        function ago(h) {
            var best = null
            for (var i = 0; i < l.length; i++) if (!best || Math.abs(o.obsTime - l[i].obsTime - h * 3600) < Math.abs(o.obsTime - best.obsTime - h * 3600)) best = l[i]
            return best[base]
        }
        var miles = parseFloat(o.visib), over = String(o.visib).indexOf("+") >= 0
        var s = { t: o.obsTime, temp: o.temp, dew: o.dewp, hpa: hpa(o), vis: over ? 10000 : miles * 1609.344, visOver: over,
                  knots: Number(o.wspd) || 0, gustKnots: Number(o.wgst) || 0, dir: Number(o.wdir), varies: isNaN(Number(o.wdir)) }
        if (s.varies) s.dir = 0
        s.ms = s.knots / 1.9438; s.gust = s.gustKnots / 1.9438
        s.spread = s.temp - s.dew
        var cover = { FEW: 2, SCT: 4, BKN: 6, OVC: 8, OVX: 9, VV: 9 }, layers = o.clouds || [], base0 = null
        s.oktas = 0
        for (var i = 0; i < layers.length; i++) {
            s.oktas = Math.max(s.oktas, cover[layers[i].cover] || 0)
            if (cover[layers[i].cover] && base0 === null && layers[i].base !== null && layers[i].base !== undefined) base0 = layers[i].base
        }
        if (!layers.length) s.oktas = cover[o.cover] || 0
        s.base = base0                                       // feet
        s.weather = Metar.weather(o.wxString)
        s.last4 = [ago(3), ago(2), ago(1), ago(0)]
        s.change = Math.round((s.last4[3] - s.last4[0]) * 10)
        s.past = null
        var order = ["mist", "fog", "drizzle", "rain", "snow", "thunder"]
        for (i = 1; i < l.length; i++) {
            var k = o.obsTime - l[i].obsTime <= 21600 ? Metar.weather(l[i].wxString) : null
            if (k && k.kind !== "mist" && (!s.past || order.indexOf(k.kind) > order.indexOf(s.past.kind))) s.past = k
        }
        s.real = true
        return s
    }

    // ---- reading the numbers ----
    function num(name, i) { var v = hours[name] ? hours[name][i] : null; return v === null || v === undefined ? NaN : Number(v) }
    function plus(v) { return (v > 0 ? "+" : "") + v }
    function visCode(m) {
        var km = m / 1000
        if (km <= 5) return Math.round(km * 10)
        if (km < 30.5) return 50 + Math.max(6, Math.round(km))
        return Math.min(89, 80 + Math.floor((km - 30) / 5))
    }
    function visText(m) {
        if (m > 70000) return i18n("over 70 km")
        return m < 1000 ? i18n("%1 m", Math.round(m / 50) * 50) : i18n("%1 km", m < 5000 ? (m / 1000).toFixed(1) : Math.round(m / 1000))
    }
    // WMO weather code -> { kind, much (1-3), shower, freezing }
    function kindOf(code, vis, spread) {
        var c = Number(code)
        if (c === 45 || c === 48) return { kind: "fog", much: 1 }
        if (c >= 51 && c <= 57) return { kind: "drizzle", much: c === 51 || c === 56 ? 1 : c === 53 ? 2 : 3, freezing: c > 55 }
        if (c >= 61 && c <= 67) return { kind: "rain", much: c === 61 || c === 66 ? 1 : c === 63 ? 2 : 3, freezing: c > 65 }
        if (c >= 71 && c <= 77) return { kind: "snow", much: c === 73 ? 2 : c === 75 ? 3 : 1 }
        if (c >= 80 && c <= 82) return { kind: "rain", much: c - 79, shower: true }
        if (c === 85 || c === 86) return { kind: "snow", much: c - 84, shower: true }
        if (c >= 95) return { kind: "thunder", much: c > 95 ? 2 : 1, hail: c > 95 }
        if (vis < 1000 && spread < 1) return { kind: "fog", much: 1 }
        if (vis < 5000 && spread < 2) return { kind: "mist", much: 1 }
        return null
    }
    function weatherText(k) {
        if (!k) return i18n("nothing falling")
        var what = { fog: i18n("fog"), mist: i18n("mist"), drizzle: i18n("drizzle"), rain: i18n("rain"), snow: i18n("snow"), thunder: i18n("thunderstorm") }[k.kind]
        if (k.hail) return i18n("thunderstorm with hail")
        if (k.kind === "fog" || k.kind === "mist" || k.kind === "thunder") return what
        if (k.shower) what = k.kind === "snow" ? i18n("snow showers") : i18n("showers")
        if (k.freezing) what = i18n("freezing %1", what)
        return k.much === 1 ? i18n("light %1", what) : k.much === 3 ? i18n("heavy %1", what) : what
    }
    function stateAt(i) {
        var s = { t: hours.time[i], temp: num("temperature_2m", i), dew: num("dew_point_2m", i), hpa: num("pressure_msl", i),
                  cloud: num("cloud_cover", i), low: num("cloud_cover_low", i), mid: num("cloud_cover_mid", i), high: num("cloud_cover_high", i),
                  vis: num("visibility", i), ms: num("wind_speed_10m", i), dir: num("wind_direction_10m", i), gust: num("wind_gusts_10m", i) }
        s.spread = s.temp - s.dew
        s.weather = kindOf(num("weather_code", i), s.vis, s.spread)
        s.knots = Math.round(s.ms * 1.9438)
        s.gustKnots = Math.round(s.gust * 1.9438)
        // eighths: 0 and 8 only when it's truly clear or covered
        s.oktas = s.cloud < 1 ? 0 : s.cloud > 99 ? 8 : Math.max(1, Math.min(7, Math.round(s.cloud / 12.5)))
        s.last4 = [3, 2, 1, 0].map(function(b) { return num("pressure_msl", Math.max(0, i - b)) })
        s.change = Math.round((s.hpa - s.last4[0]) * 10)
        // the most serious weather of the six hours before
        var order = ["mist", "fog", "drizzle", "rain", "snow", "thunder"], worst = null
        for (var b = Math.max(0, i - 6); b < i; b++) {
            var k = kindOf(num("weather_code", b), num("visibility", b), num("temperature_2m", b) - num("dew_point_2m", b))
            if (k && k.kind !== "mist" && (!worst || order.indexOf(k.kind) > order.indexOf(worst.kind))) worst = k
        }
        s.past = worst
        return s
    }
    function compass(d) {
        return [i18n("north"), i18n("north-east"), i18n("east"), i18n("south-east"), i18n("south"), i18n("south-west"), i18n("west"), i18n("north-west")][Math.round(d / 45) % 8]
    }
    function temperature(c) { return UnitUtils.getTemperatureNumberExt(c, temperatureType) }
    function dayText(sec) {
        var d = new Date(sec * 1000)
        return (d.getDate() !== new Date().getDate() ? Qt.formatDate(d, "ddd") + " " : "") + Qt.formatTime(d, clock12 ? "h:mm AP" : "HH:mm")
    }

    // ---- the parts: [{ key, name, value, says }] ----
    readonly property var parts: {
        var s = now
        if (!s) return []
        var size = Math.abs(s.change) / 10
        var trend = size < 0.1 ? i18n("steady") : s.change > 0
            ? (size < 1.6 ? i18n("rising slowly") : size < 3.6 ? i18n("rising") : size <= 6 ? i18n("rising quickly") : i18n("rising very rapidly"))
            : (size < 1.6 ? i18n("falling slowly") : size < 3.6 ? i18n("falling") : size <= 6 ? i18n("falling quickly") : i18n("falling very rapidly"))
        var three = ("00" + Math.round(s.hpa * 10) % 1000).slice(-3)
        return [
            { key: "wind", name: i18n("Wind"), value: s.knots < 1 ? i18n("calm") : s.varies ? i18n("changing direction, %1 knots", s.knots) : i18n("%1, %2 knots", compass(s.dir), s.knots),
              says: (s.gustKnots > s.knots ? i18n("%1, gusting to %2.", UnitUtils.getWindSpeedText(s.ms, windSpeedType), UnitUtils.getWindSpeedText(s.gust, windSpeedType)) : UnitUtils.getWindSpeedText(s.ms, windSpeedType) + ".") + " "
                    + (s.knots < 3 ? i18n("Hardly any wind, so there's an extra ring round the circle, or a line with no feathers.")
                    : i18n("The line sticks out towards where the wind comes from: the %1. Each long feather is 10 knots, a short one 5 and a triangle 50.", compass(s.dir))) },
            { key: "cloud", name: i18n("Cloud"), value: s.oktas === 9 ? i18n("sky can't be seen") : s.oktas === 0 ? i18n("clear") : i18n("%1 eighths of the sky", s.oktas) + (s.base ? i18n(", lowest at %1 feet", Number(s.base).toLocaleString(Qt.locale(), "f", 0)) : ""),
              says: i18n("The circle fills up as the sky does, counted in eighths, called oktas.") + " "
                    + (s.real ? i18n("Airfields report few (1-2), scattered (3-4), broken (5-7) or overcast (8), so this is a round figure, and only cloud that matters to aircraft counts.") : i18n("Low cloud %1%, middle %2%, high %3%.", Math.round(s.low), Math.round(s.mid), Math.round(s.high))) },
            { key: "temp", name: i18n("Temperature"), value: temperature(s.temp),
              says: i18n("Top left, always in whole degrees Celsius: %1.", Math.round(s.temp)) },
            { key: "dew", name: i18n("Dew point"), value: temperature(s.dew),
              says: i18n("Bottom left. If the air cooled to this, its water would start to come out as dew, mist or cloud.") + " "
                    + (s.spread < 1 ? i18n("It's nearly there: very damp air, so fog or low cloud is likely.") : s.spread < 3 ? i18n("It's only %1° below the temperature: damp air.", (s.spread * (temperatureType === 1 ? 1.8 : 1)).toFixed(1)) : s.spread < 8 ? i18n("It's %1° below the temperature: fairly ordinary air.", (s.spread * (temperatureType === 1 ? 1.8 : 1)).toFixed(0)) : i18n("It's %1° below the temperature: dry air.", (s.spread * (temperatureType === 1 ? 1.8 : 1)).toFixed(0))) },
            { key: "weather", name: i18n("Weather"), value: weatherText(s.weather),
              says: i18n("Left of the circle. Dots are rain, commas drizzle, stars snow, a triangle showers, three lines fog. More of them means heavier.") + (s.weather ? "" : " " + i18n("It's empty now: nothing to report.")) },
            { key: "vis", name: i18n("Visibility"), value: isNaN(s.vis) ? "-" : s.visOver ? i18n("10 km or more") : visText(s.vis),
              says: isNaN(s.vis) ? i18n("Not available here.") : i18n("Far left, as a code: %1.", ("0" + visCode(s.vis)).slice(-2)) + " "
                    + (s.vis <= 5000 ? i18n("Up to 50 it's tenths of a kilometre.") : s.vis < 30500 ? i18n("From 56 to 80, take away 50 to get kilometres.") : i18n("Above 80 it goes up 5 km at a time, from 35.")) },
            { key: "pressure", name: i18n("Pressure"), value: i18n("%1 hPa", s.hpa.toFixed(1)),
              says: i18n("Top right: only the last three figures, so %1 means %2. If it starts with 5 or more put a 9 in front, otherwise a 10.", three, s.hpa.toFixed(1)) },
            { key: "change", name: i18n("Pressure change"), value: trend,
              says: i18n("Right of the circle: the last three hours in tenths, so %1 is %2 hPa. The little line is the shape it made.", plus(s.change), plus((s.change / 10).toFixed(1))) + " "
                    + (s.change <= -36 ? i18n("A fall this fast means wind, and usually rain, soon.") : s.change <= -16 ? i18n("Falling pressure: it's likely to turn unsettled.") : s.change >= 36 ? i18n("A quick rise often follows a cold front: clearer, but can be gusty.") : s.change >= 16 ? i18n("Rising pressure: it should be settling down.") : i18n("Not much change.")) },
            { key: "past", name: i18n("Past weather"), value: s.past ? weatherText({ kind: s.past.kind, shower: s.past.shower, much: 2, hail: s.past.hail }) : i18n("nothing much"),
              says: i18n("Bottom right: the most notable weather of the last six hours, with the same symbols.") }
        ]
    }
    readonly property var explained: parts.find(function(p) { return p.key === pointed }) ?? null

    PlasmaComponents.Label {
        anchors.centerIn: parent
        visible: !nv.hours
        text: !nv.located ? i18n("Waiting for the position of this place...") : nv.failed ? i18n("Couldn't get the weather - trying again shortly") : i18n("Getting the weather...")
        opacity: 0.7
    }

    // ================= the plot =================
    Item {
        id: plot
        visible: nv.now !== null && !nv.runs
        anchors { left: parent.left; top: parent.top; bottom: choice.top; bottomMargin: 2 }
        width: Math.min(height * 1.25, parent.width * 0.42)
        readonly property real u: Math.min(width / 10, height / 8)        // one unit; the circle is 1 across its radius
        readonly property real cx: width / 2
        readonly property real cy: height / 2

        Canvas {
            id: symbols
            anchors.fill: parent
            property var s: nv.now
            property color ink: Kirigami.Theme.textColor
            property color paper: Kirigami.Theme.backgroundColor
            property string lit: nv.pointed
            onSChanged: requestPaint()
            onInkChanged: requestPaint()
            onLitChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            // one weather symbol, r = its size
            function symbol(ctx, k, x, y, r) {
                if (!k) return
                function dot(a, b) { ctx.beginPath(); ctx.arc(a, b, r * 0.22, 0, 2 * Math.PI); ctx.fill() }
                function comma(a, b) { dot(a, b); ctx.beginPath(); ctx.moveTo(a + r * 0.2, b); ctx.quadraticCurveTo(a + r * 0.2, b + r * 0.4, a - r * 0.15, b + r * 0.5); ctx.stroke() }
                function star(a, b) { ctx.beginPath(); for (var i = 0; i < 3; i++) { var t = i * Math.PI / 3; ctx.moveTo(a - Math.cos(t) * r * 0.32, b - Math.sin(t) * r * 0.32); ctx.lineTo(a + Math.cos(t) * r * 0.32, b + Math.sin(t) * r * 0.32) } ctx.stroke() }
                function lines(n) { for (var i = 0; i < n; i++) { var b = y + (i - (n - 1) / 2) * r * 0.45; ctx.beginPath(); ctx.moveTo(x - r * 0.8, b); ctx.lineTo(x + r * 0.8, b); ctx.stroke() } }
                if (k.kind === "fog") return lines(3)
                if (k.kind === "mist") return lines(2)
                if (k.kind === "thunder") {
                    ctx.beginPath()
                    ctx.moveTo(x - r * 0.55, y + r * 0.8); ctx.lineTo(x - r * 0.55, y - r * 0.6); ctx.lineTo(x + r * 0.45, y - r * 0.6)
                    ctx.lineTo(x - r * 0.05, y + r * 0.05); ctx.lineTo(x + r * 0.55, y + r * 0.75)
                    ctx.moveTo(x + r * 0.55, y + r * 0.4); ctx.lineTo(x + r * 0.55, y + r * 0.75); ctx.lineTo(x + r * 0.2, y + r * 0.7)
                    ctx.stroke()
                    if (k.hail) { ctx.beginPath(); ctx.moveTo(x - r * 0.3, y - r * 0.8); ctx.lineTo(x + r * 0.2, y - r * 0.8); ctx.lineTo(x - r * 0.05, y - r * 1.2); ctx.closePath(); ctx.stroke() }
                    else dot(x - r * 0.05, y - r)
                    return
                }
                var one = k.kind === "snow" ? star : k.kind === "drizzle" ? comma : dot
                if (k.shower) {
                    ctx.beginPath(); ctx.moveTo(x - r * 0.6, y - r * 0.1); ctx.lineTo(x + r * 0.6, y - r * 0.1); ctx.lineTo(x, y + r * 0.9); ctx.closePath()
                    if (k.much > 1) { ctx.moveTo(x - r * 0.38, y + r * 0.25); ctx.lineTo(x + r * 0.38, y + r * 0.25) }
                    ctx.stroke()
                    one(x, y - r * 0.55)
                    return
                }
                // steady: two side by side, three in a triangle, four in a diamond
                if (!k.much) return one(x, y)                 // past weather: just one
                var g = r * 0.42
                var where = k.much === 1 ? [[-g, 0], [g, 0]] : k.much === 2 ? [[-g, g * 0.8], [g, g * 0.8], [0, -g * 0.8]] : [[-g, 0], [g, 0], [0, -g * 1.5], [0, g * 1.5]]
                for (var i = 0; i < where.length; i++) one(x + where[i][0], y + where[i][1])
                if (k.freezing) { ctx.beginPath(); ctx.moveTo(x - r, y + r * 0.8); ctx.bezierCurveTo(x - r * 0.4, y + r * 0.3, x + r * 0.4, y + r * 1.3, x + r, y + r * 0.8); ctx.stroke() }
            }

            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (!s || plot.u < 3) return
                var u = plot.u, x = plot.cx, y = plot.cy, hot = Kirigami.Theme.highlightColor, r = u
                function use(key) { ctx.strokeStyle = ctx.fillStyle = lit === key ? hot : ink; ctx.lineWidth = Math.max(1.6, u * 0.09); ctx.lineCap = "round"; ctx.lineJoin = "round" }

                // wind: out from the circle to where it comes from; feathers on the low pressure side
                use("wind")
                var five = Math.round(s.knots / 5) * 5
                if (s.knots < 1) { ctx.beginPath(); ctx.arc(x, y, r * 1.35, 0, 2 * Math.PI); ctx.stroke() }
                else {
                    var a = (s.dir - 90) * Math.PI / 180, ox = Math.cos(a), oy = Math.sin(a), len = u * 3.5
                    var side = nv.north ? 1 : -1, fx = -oy * side, fy = ox * side
                    ctx.beginPath(); ctx.moveTo(x + ox * r, y + oy * r); ctx.lineTo(x + ox * len, y + oy * len); ctx.stroke()
                    var p = len, left = five, gap = u * 0.42
                    function spot(d, out) { return [x + ox * (p + d) + fx * out, y + oy * (p + d) + fy * out] }
                    while (left >= 50) {
                        var q = spot(0, 0), w = spot(-gap * 0.5, u * 1.1), e = spot(-gap, 0)
                        ctx.beginPath(); ctx.moveTo(q[0], q[1]); ctx.lineTo(w[0], w[1]); ctx.lineTo(e[0], e[1]); ctx.closePath(); ctx.fill()
                        p -= gap * 1.4; left -= 50
                    }
                    if (five === 5) p -= gap                      // a lone short one sits in from the end
                    while (left >= 5) {
                        var full = left >= 10, f = spot(0, 0), h = spot(gap * (full ? 0.7 : 0.35), u * (full ? 1.15 : 0.58))
                        ctx.beginPath(); ctx.moveTo(f[0], f[1]); ctx.lineTo(h[0], h[1]); ctx.stroke()
                        p -= gap; left -= full ? 10 : 5
                    }
                }

                // cloud, in eighths
                use("cloud")
                ctx.save()
                ctx.fillStyle = paper
                ctx.beginPath(); ctx.arc(x, y, r, 0, 2 * Math.PI); ctx.fill()
                ctx.fillStyle = lit === "cloud" ? hot : ink
                function slice(from, to) { ctx.beginPath(); ctx.moveTo(x, y); ctx.arc(x, y, r, from * Math.PI / 2, to * Math.PI / 2); ctx.closePath(); ctx.fill() }
                function line(x1, y1, x2, y2) { ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke() }
                var o = s.oktas
                if (o === 1) line(x, y - r, x, y + r)
                if (o === 2 || o === 3) slice(-1, 0)
                if (o === 3) line(x, y - r, x, y + r)
                if (o === 4 || o === 5) slice(-1, 1)
                if (o === 5) line(x - r, y, x, y)
                if (o === 6) slice(-1, 2)
                if (o === 7 || o === 8) slice(0, 4)
                if (o === 9) { line(x - r * 0.7, y - r * 0.7, x + r * 0.7, y + r * 0.7); line(x - r * 0.7, y + r * 0.7, x + r * 0.7, y - r * 0.7) }
                if (o === 7) { ctx.strokeStyle = paper; ctx.lineWidth = r * 0.32; ctx.lineCap = "butt"; line(x, y - r * 0.93, x, y + r * 0.93) }
                ctx.restore()
                use("cloud")
                ctx.beginPath(); ctx.arc(x, y, r, 0, 2 * Math.PI); ctx.stroke()

                use("weather"); symbol(ctx, s.weather, x - u * 2.2, y, u * 0.75)
                use("past"); symbol(ctx, s.past ? { kind: s.past.kind, much: 0, shower: s.past.shower, hail: false } : null, x + u * 2.2, y + u * 1.7, u * 0.7)
                // the shape pressure made over three hours
                use("change")
                var hi = Math.max.apply(null, s.last4), lo = Math.min.apply(null, s.last4), scale = Math.max(hi - lo, 0.5)
                ctx.beginPath()
                for (var n = 0; n < 4; n++) {
                    var px = x + u * (3.3 + n * 0.3), py = y + u * 0.35 - (s.last4[n] - (hi + lo) / 2 + scale / 2) / scale * u * 0.7
                    if (n) ctx.lineTo(px, py); else ctx.moveTo(px, py)
                }
                ctx.stroke()
            }
        }

        component Figure: PlasmaComponents.Label {
            property string key
            property real ux
            property real uy
            x: plot.cx + ux * plot.u - width / 2; y: plot.cy + uy * plot.u - height / 2
            font.pixelSize: Math.max(11, plot.u * 0.95)
            font.bold: true
            style: Text.Outline; styleColor: Kirigami.Theme.backgroundColor        // clear of the wind line
            color: nv.pointed === key ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        }
        Figure { key: "temp"; ux: -2.1; uy: -1.6; text: nv.now ? Math.round(nv.now.temp) : "" }
        Figure { key: "dew"; ux: -2.1; uy: 1.7; text: nv.now ? Math.round(nv.now.dew) : "" }
        Figure { key: "vis"; ux: -3.9; uy: 0; text: nv.now && !isNaN(nv.now.vis) ? ("0" + nv.visCode(nv.now.vis)).slice(-2) : "" }
        Figure { key: "pressure"; ux: 2.3; uy: -1.6; text: nv.now ? ("00" + Math.round(nv.now.hpa * 10) % 1000).slice(-3) : "" }
        Figure { key: "change"; ux: 2.2; uy: 0; text: nv.now ? nv.plus(nv.now.change) : "" }

        // where to point for each part
        Repeater {
            model: [ ["temp", -2.1, -1.6, 1.8, 1.3], ["dew", -2.1, 1.7, 1.8, 1.3], ["vis", -3.9, 0, 1.6, 1.4], ["weather", -2.2, 0, 1.7, 1.7],
                     ["pressure", 2.3, -1.6, 2.4, 1.3], ["change", 2.9, 0, 3, 1.4], ["past", 2.2, 1.7, 1.8, 1.5], ["cloud", 0, 0, 2, 2] ]
            Item {
                required property var modelData
                x: plot.cx + (modelData[1] - modelData[3] / 2) * plot.u; y: plot.cy + (modelData[2] - modelData[4] / 2) * plot.u
                width: modelData[3] * plot.u; height: modelData[4] * plot.u
                HoverHandler { onHoveredChanged: hovered ? nv.pointed = parent.modelData[0] : nv.pointed === parent.modelData[0] ? nv.pointed = "" : 0 }
            }
        }
    }

    // ================= the same, in words =================
    ColumnLayout {
        visible: nv.now !== null && !nv.runs
        anchors { left: plot.right; leftMargin: 12; right: parent.right; rightMargin: 4; top: parent.top; bottom: choice.top; bottomMargin: 2 }
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            PlasmaComponents.Label {
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.bold: true
                text: nv.useStation && nv.station ? i18n("%1, %2 km away - measured at %3", nv.station.name, Math.round(nv.station.km), nv.dayText(nv.station.state.t)) : nv.now ? (nv.at === nv.nowAt ? i18n("Now") : nv.dayText(nv.now.t)) + " - " + (nv.at === nv.nowAt || nv.at > nv.nowAt ? i18n("from the forecast") : i18n("earlier")) : ""
            }
            PlasmaComponents.ToolButton {
                text: i18n("My forecast")
                icon.name: "games-hint"
                onClicked: nv.myForecast()
                PlasmaComponents.ToolTip { text: i18n("Guess tomorrow's weather, and see how you did") }
            }
            PlasmaComponents.ToolButton {
                visible: nv.station !== null
                text: nv.useStation ? i18n("Forecast here") : i18n("Real station")
                icon.name: nv.useStation ? "go-home" : "network-wireless"
                onClicked: nv.useStation = !nv.useStation
                PlasmaComponents.ToolTip { text: nv.station ? i18n("Switch between the forecast for your place and what %1 airfield measured", nv.station.name) : "" }
            }
        }
        Repeater {
            model: nv.parts.length
            Rectangle {
                id: row
                required property int index
                readonly property var part: nv.parts[index]
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.maximumHeight: 21
                radius: 3
                color: part && nv.pointed === part.key ? Qt.alpha(Kirigami.Theme.highlightColor, 0.3) : "transparent"
                PlasmaComponents.Label { x: 6; width: parent.width * 0.36; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; opacity: 0.7; font.pixelSize: 12; text: row.part?.name ?? "" }
                PlasmaComponents.Label { x: 6 + parent.width * 0.36; width: parent.width * 0.62; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.pixelSize: 13; text: row.part?.value ?? "" }
                HoverHandler { onHoveredChanged: hovered ? nv.pointed = row.part.key : nv.pointed === row.part?.key ? nv.pointed = "" : 0 }
            }
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            Layout.minimumHeight: 52
            Layout.topMargin: 2
            leftPadding: 6
            verticalAlignment: Text.AlignTop
            wrapMode: Text.WordWrap
            elide: Text.ElideRight
            maximumLineCount: 3
            font.pixelSize: 12
            opacity: nv.explained || (nv.stripKind === "tide") ? 1 : 0.6
            text: nv.explained ? nv.explained.says : (nv.stripKind === "tide") && tide.levels ? tide.sayAt(tide.at) : i18n("This is the symbol weather maps use for a weather station. Point at any part of it, or at a line here, to see what it means.")
        }
    }

    // ================= which strip =================
    RowLayout {
        id: choice
        visible: nv.now !== null
        // at the bottom, over the strip - or at the top, with the runs filling the space below
        anchors { left: parent.left; right: parent.right }
        y: nv.runs ? 0 : strip.y - height
        height: 22
        spacing: 4
        component Pick: Rectangle {
            property string text
            property bool on: false
            signal clicked()
            Layout.preferredHeight: 20
            Layout.preferredWidth: words.implicitWidth + 14
            radius: 3
            color: on ? Qt.alpha(Kirigami.Theme.highlightColor, 0.35) : over.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.12) : "transparent"
            border.width: 1; border.color: Qt.alpha(Kirigami.Theme.textColor, on ? 0.35 : 0.18)
            PlasmaComponents.Label { id: words; anchors.centerIn: parent; font.pixelSize: 11; text: parent.text }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: parent.clicked() }
        }
        Pick { text: i18n("Pressure"); on: nv.stripKind === "pressure"; onClicked: nv.stripPicked("pressure") }
        Pick { text: i18n("Tide"); on: (nv.stripKind === "tide"); onClicked: nv.stripPicked("tide") }
        Pick { text: i18n("How sure?"); on: nv.runs; onClicked: nv.stripPicked("runs") }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            elide: Text.ElideRight
            font.pixelSize: 12
            text: (nv.stripKind === "tide") && tide.levels ? tide.summary : nv.runs ? ensemble.summary : ""
        }
        Repeater {
            model: nv.runs ? [["temperature_2m", i18n("Temperature")], ["precipitation", i18n("Rain")], ["pressure_msl", i18n("Pressure")]] : []
            Pick { required property var modelData; text: modelData[1]; on: nv.runsOf === modelData[0]; onClicked: nv.runsOf = modelData[0] }
        }
        Pick {
            id: placeButton
            visible: (nv.stripKind === "tide")
            text: tide.place ? i18n("%1...", tide.place.name) : i18n("Pick a place...")
            onClicked: { finder.open(); findBox.forceActiveFocus() }
        }
    }
    PlasmaComponents.Popup {
        id: finder
        x: nv.width - width - 4
        y: Math.max(0, choice.y - height - 2)
        width: 270; height: Math.min(260, nv.height - 40)
        focus: true
        property var found: []
        property int turn: 0
        onOpened: { findBox.text = ""; look() }
        function look() {
            var q = findBox.text.trim().toLowerCase(), mine = ++turn
            var near = Ports.list.map(function(p) { return { name: p[0], more: "", lat: p[1], lon: p[2], km: Ports.km(nv.lat, nv.lon, p[1], p[2]) } })
                                 .filter(function(p) { return p.name.toLowerCase().indexOf(q) >= 0 }).sort(function(a, b) { return a.km - b.km }).slice(0, 12)
            found = near
            if (q.length < 3) return
            var x = new XMLHttpRequest()
            x.onreadystatechange = function() {
                if (x.readyState !== XMLHttpRequest.DONE || mine !== finder.turn) return
                try {
                    var r = JSON.parse(x.responseText).results || []
                    finder.found = near.concat(r.filter(function(p) { return !near.some(function(o) { return Ports.km(o.lat, o.lon, p.latitude, p.longitude) < 6 }) })
                        .map(function(p) { return { name: p.name, more: [p.admin2 || p.admin1, p.country_code].filter(Boolean).join(", "), lat: p.latitude, lon: p.longitude } }))
                } catch (e) {}
            }
            x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=8&name=" + encodeURIComponent(findBox.text.trim()))
            x.send()
        }
        Timer { id: soon; interval: 500; onTriggered: finder.look() }
        contentItem: ColumnLayout {
            spacing: 4
            PlasmaComponents.TextField {
                id: findBox
                Layout.fillWidth: true
                placeholderText: i18n("A town on the coast")
                onTextEdited: soon.restart()
            }
            PlasmaComponents.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ListView {
                    clip: true
                    model: finder.found
                    delegate: PlasmaComponents.ItemDelegate {
                        required property var modelData
                        width: ListView.view.width
                        text: modelData.name + (modelData.more ? "  (" + modelData.more + ")" : "")
                        onClicked: {
                            nv.tidePlacePicked(JSON.stringify({ name: modelData.name, lat: modelData.lat, lon: modelData.lon }))
                            finder.close()
                        }
                    }
                }
            }
        }
    }

    // ================= many runs of the forecast =================
    Ensemble {
        id: ensemble
        visible: nv.now !== null && nv.runs
        active: nv.active && nv.runs
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 28; bottom: runsSay.top; bottomMargin: 4 }
        located: nv.located
        lat: nv.lat; lon: nv.lon
        what: nv.runsOf
        temperatureType: nv.temperatureType
        clock12: nv.clock12
    }
    PlasmaComponents.Label {
        id: runsSay
        visible: ensemble.visible
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 4; rightMargin: 4 }
        height: 34
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        verticalAlignment: Text.AlignTop
        font.pixelSize: 12
        text: ensemble.says
    }

    // ================= barograph, or the tide =================
    Item {
        id: strip
        visible: nv.now !== null && !nv.runs
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 84
        readonly property int first: 6
        readonly property int count: nv.hours ? nv.hours.time.length - first : 1
        function xOf(i) { return (i - first) / Math.max(1, count - 1) * width }

        TideCurve {
            id: tide
            anchors.fill: parent
            visible: (nv.stripKind === "tide")
            active: nv.active && (nv.stripKind === "tide")
            lat: nv.lat; lon: nv.lon
            picked: nv.tidePlace
            clock12: nv.clock12
            // tides are in metres everywhere but America
            imperial: Qt.locale().measurementSystem === Locale.ImperialUSSystem && place !== null && place.lon < -50
            from: nv.hours ? nv.hours.time[strip.first] : 0
            to: nv.hours ? nv.hours.time[nv.hours.time.length - 1] : 1
            at: nv.hours ? nv.hours.time[nv.useStation ? nv.nowAt : nv.at] : 0
        }
        Canvas {
            id: trace
            visible: !(nv.stripKind === "tide")
            anchors { fill: parent; bottomMargin: 15 }
            property var d: nv.hours
            property int at: nv.useStation ? nv.nowAt : nv.at
            property color ink: Kirigami.Theme.textColor
            onDChanged: requestPaint()
            onAtChanged: requestPaint()
            onInkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (!d) return
                var v = d.pressure_msl.slice(strip.first), lo = Math.min.apply(null, v), hi = Math.max.apply(null, v)
                // at least 10 hPa from top to bottom, so a small wobble doesn't look like a storm
                var mid = (lo + hi) / 2, half = Math.max(5, (hi - lo) / 2 + 1)
                function yOf(p) { return height / 2 - (p - mid) / half * height / 2 }
                ctx.strokeStyle = Qt.alpha(ink, 0.15); ctx.lineWidth = 1
                ctx.fillStyle = Qt.alpha(ink, 0.5); ctx.font = "9px sans-serif"
                for (var g = Math.ceil((mid - half) / 5) * 5; g < mid + half; g += 5) {
                    ctx.beginPath(); ctx.moveTo(0, yOf(g)); ctx.lineTo(width, yOf(g)); ctx.stroke()
                    if (yOf(g) > 10) ctx.fillText(g, 2, yOf(g) - 2)
                }
                var n = strip.xOf(nv.nowAt)
                ctx.beginPath(); ctx.moveTo(n, 0); ctx.lineTo(n, height); ctx.strokeStyle = Qt.alpha(ink, 0.4); ctx.stroke()
                function draw(a, b, dash) {
                    ctx.setLineDash(dash)
                    ctx.beginPath()
                    for (var i = a; i <= b; i++) { var x = strip.xOf(i), y = yOf(d.pressure_msl[i]); if (i === a) ctx.moveTo(x, y); else ctx.lineTo(x, y) }
                    ctx.stroke()
                }
                ctx.strokeStyle = "#e8a33d"; ctx.lineWidth = 2
                draw(strip.first, nv.nowAt, [])
                draw(nv.nowAt, d.time.length - 1, [3, 2])
                ctx.setLineDash([])
                ctx.fillStyle = Kirigami.Theme.highlightColor
                ctx.beginPath(); ctx.arc(Math.max(5, Math.min(width - 5, strip.xOf(at))), yOf(d.pressure_msl[at]), 5, 0, 2 * Math.PI); ctx.fill()
            }
        }
        PlasmaComponents.Label { anchors { left: parent.left; bottom: parent.bottom } font.pixelSize: 11; opacity: 0.6; text: i18n("24 hours ago") }
        PlasmaComponents.Label { x: strip.xOf(nv.nowAt) - width / 2; anchors.bottom: parent.bottom; font.pixelSize: 11; font.bold: true; text: i18n("Now") }
        PlasmaComponents.Label { anchors { right: parent.right; bottom: parent.bottom } font.pixelSize: 11; opacity: 0.6; text: (nv.stripKind === "tide") ? i18n("A rough guide: never rely on it for safety. Next 24 hours") : i18n("Pressure, next 24 hours") }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function pick(x) { nv.useStation = false; nv.at = Math.max(strip.first, Math.min(nv.hours.time.length - 1, strip.first + Math.round(x / width * (strip.count - 1)))) }
            onPressed: mouse => pick(mouse.x)
            onPositionChanged: mouse => { if (pressed) pick(mouse.x) }
            onWheel: wheel => { nv.useStation = false; nv.at = Math.max(strip.first, Math.min(nv.hours.time.length - 1, nv.at + (wheel.angleDelta.y > 0 ? 1 : -1))) }
        }
    }
}
