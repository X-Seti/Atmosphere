/*
 * X-Seti - Dec 2026 - Atmosphere: rain radar
 *
 * The last two hours of radar as a map you can play back, with the next two hours of rain from the
 * forecast beside it. Shown in place of the meteogram (the Chart / Radar switch above it).
 *
 *   radar      RainViewer (api.rainviewer.com): free for personal use, no key; past frames every 10
 *              minutes, tiles up to zoom 7, at most 100 requests a minute (kept under 90 here)
 *   forecast   Open-Meteo, 15-minute steps, whatever provider the weather itself comes from
 *   map        Natural Earth outlines (public domain), bundled in ui/map - no map server
 *
 * Nothing is fetched and no timer runs unless `active` (the popup is open on the radar).
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../map/index.js" as MapIndex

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
    signal zoomPicked(int z)

    // ---- state ----
    property string host: ""
    property var frames: []                  // [{ time, path }], oldest first
    property int current: -1
    property int loadFrom: 0                 // frames from here to the newest have been asked for
    property bool playing: false
    property bool failed: false
    property var steps: []                   // next 2 hours: [{ t, mm }]
    property string outlook: ""
    property var asked: []                   // times of recent tile requests (rate limit)

    readonly property bool imperial: Qt.locale().measurementSystem !== Locale.MetricSystem
    clip: true

    onActiveChanged: active ? refresh() : (playing = false)
    onLatChanged: Qt.callLater(moved)
    onLonChanged: Qt.callLater(moved)
    Component.onCompleted: if (active) refresh()
    function moved() { outlook = ""; steps = []; if (active) refresh() }

    // ---- fetching ----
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
        getJson("https://api.rainviewer.com/public/weather-maps.json", function(d) {
            var past = d && d.radar && d.radar.past ? d.radar.past : []
            failed = past.length === 0
            if (failed) return
            var newest = frames.length ? frames[frames.length - 1].path : ""
            if (past[past.length - 1].path === newest) return
            var atEnd = current < 0 || current === frames.length - 1
            var had = frames.length && loadFrom === 0
            host = d.host
            frames = past
            loadFrom = had ? 0 : past.length - 1
            current = atEnd ? past.length - 1 : Math.min(current, past.length - 1)
            if (current < loadFrom) loadFrom = current
        })
        // two decimals (about 1 km) is plenty, and no more than that is sent
        getJson("https://api.open-meteo.com/v1/forecast?latitude=" + lat.toFixed(2) + "&longitude=" + lon.toFixed(2)
                + "&minutely_15=precipitation,snowfall&forecast_minutely_15=28&timeformat=unixtime", function(d) {
            if (d && d.minutely_15) readForecast(d.minutely_15)
        })
    }

    function clockText(sec) {
        return Qt.formatTime(new Date(sec * 1000), clock12 ? "h:mm AP" : "HH:mm")
    }

    // Open-Meteo gives the rain of the 15 minutes before each time
    function readForecast(m) {
        var now = Date.now() / 1000, list = []
        for (var i = 0; i < m.time.length; i++)
            if (m.time[i] > now)
                list.push({ t: m.time[i] - 900, mm: Number(m.precipitation[i]) || 0, snow: Number(m.snowfall[i]) > 0 })
        steps = list.slice(0, 8)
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
        if (a === list.length) { outlook = i18n("No rain expected in the next %1 hours", Math.round(list.length / 4)); return }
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
        interval: rv.current === rv.frames.length - 1 ? 1400 : 420      // rest a moment on "now"
        running: rv.active && rv.playing
        repeat: true
        onTriggered: {
            var n = rv.current + 1
            rv.current = n >= rv.frames.length ? rv.loadFrom : n
        }
    }

    // ================= heading =================
    RowLayout {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: 6
        PlasmaComponents.Label {
            text: rv.current >= 0 && rv.frames.length
                  ? rv.clockText(rv.frames[rv.current].time) + (rv.current === rv.frames.length - 1 ? " · " + i18n("now") : "")
                  : ""
            opacity: 0.75
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            text: !rv.located ? i18n("Waiting for the position of this place...")
                  : rv.failed && !rv.frames.length ? i18n("Couldn't reach the radar service - trying again shortly") : rv.outlook
            font.bold: true
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }
        PlasmaComponents.ToolButton {
            icon.name: rv.playing ? "media-playback-pause" : "media-playback-start"
            enabled: rv.frames.length > 1
            onClicked: { rv.wantOlder = true; rv.playing = !rv.playing }
            PlasmaComponents.ToolTip { text: rv.playing ? i18n("Pause") : i18n("Play the last two hours") }
        }
        PlasmaComponents.ToolButton {
            icon.name: "zoom-out"
            enabled: rv.zoom > 6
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
        z = Math.max(6, Math.min(9, z))
        if (z === zoom) return
        // other tiles are needed: start again from the frame on show
        playing = false
        wantOlder = false
        loadFrom = Math.max(0, frames.length - 1)
        current = loadFrom
        zoom = z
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
            model: rv.located ? rv.frames : []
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

        // coastlines, borders, counties and towns, over the radar
        Canvas {
            id: outlines
            anchors.fill: parent
            readonly property string key: [map.x0, map.y0, width, height, rv.zoom, rv.located, rv.active].join()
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
                draw("county", "rgba(150,165,180,0.35)", 1)
                draw("border", "rgba(200,210,220,0.75)", 1.4)
                draw("coast", "rgba(225,232,240,0.85)", 1.4)
                // towns: bigger ones first; none on top of another or of the place itself
                ctx.font = "11px sans-serif"
                var most = rv.zoom < 7 ? 5 : rv.zoom < 8 ? 7 : 12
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
        // credits
        PlasmaComponents.Label {
            id: credit
            anchors { right: parent.right; bottom: parent.bottom; margins: 5 }
            text: i18n("Radar: RainViewer · Forecast: Open-Meteo · Map: Natural Earth")
            color: "#ffffff"
            opacity: 0.6
            font.pixelSize: 9
            font.underline: creditArea.containsMouse
            MouseArea {
                id: creditArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally("https://www.rainviewer.com/")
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
    RowLayout {
        id: timeline
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 42
        spacing: 10
        ColumnLayout {
            Layout.preferredWidth: rv.width / 2
            Layout.fillWidth: true
            spacing: 0
            PlasmaComponents.Slider {
                Layout.fillWidth: true
                from: 0
                to: Math.max(1, rv.frames.length - 1)
                stepSize: 1
                enabled: rv.frames.length > 1
                value: rv.current
                onMoved: {
                    rv.playing = false
                    rv.wantOlder = true
                    rv.current = Math.max(rv.loadFrom, Math.round(value))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label { text: i18n("2 hr ago"); font.pixelSize: 11; opacity: 0.6; Layout.fillWidth: true }
                PlasmaComponents.Label { text: i18n("Now"); font.pixelSize: 11; opacity: 0.6 }
            }
        }
        ColumnLayout {
            Layout.preferredWidth: rv.width / 2
            Layout.fillWidth: true
            spacing: 0
            // rain in each quarter of an hour
            Row {
                id: bars
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                Repeater {
                    model: 8
                    Item {
                        required property int index
                        readonly property var step: rv.steps[index]
                        readonly property real mm: step ? step.mm : 0
                        width: bars.width / 8; height: 24
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 1; rightMargin: 1 }
                            height: parent.mm >= 0.1 ? Math.min(22, 5 + parent.mm * 8) : 2
                            radius: 2
                            color: parent.mm < 0.1 ? Kirigami.Theme.disabledTextColor : parent.mm < 0.6 ? "#7cc4ff" : parent.mm < 2 ? "#3d8bff" : "#9a4dff"
                            opacity: parent.mm < 0.1 ? 0.35 : 1
                        }
                        HoverHandler { id: over }
                        PlasmaComponents.ToolTip {
                            visible: over.hovered && parent.step !== undefined
                            text: parent.step ? rv.clockText(parent.step.t) + "  " + parent.mm.toFixed(1) + " mm" : ""
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label { text: i18n("Forecast"); font.pixelSize: 11; opacity: 0.6; Layout.fillWidth: true }
                PlasmaComponents.Label { text: i18n("+2 hr"); font.pixelSize: 11; opacity: 0.6 }
            }
        }
    }
}
