/*
 * X-Seti - Dec 2026 - Atmosphere: Seasonal Holidays - lit-up shapes hanging from the top of the screen
 *
 * What to hang comes from code/holidays.js (decor), the drawings and the places of the little lights from
 * holidayShapes.js. The lights change with the fairy lights (`lamps`, ChristmasLights.qml): same pattern,
 * same clock, one redraw for both. Now and then a few shapes drift down; that needs drawing at full speed,
 * so it is a short shower every few minutes, never all the time.
 * Used by SkyExtras.qml, in the widget and in the wallpaper.
 */
import QtQuick
import QtQuick.Effects
import "holidayShapes.js" as Shapes

Item {
    id: hs
    property var decor: null                 // { shapes, colours, fall, menorah }
    property var sw: ({})
    property var lamps: null                 // the fairy lights: pattern, colours and clock
    property real nightDepth: 0
    property real startY: 0                  // where the strings start (under the panel)
    property real startX: 0
    property real span: width
    property bool below: false               // the fairy lights hang there as well: start lower
    property bool belowBig: false            // and they are lanterns or flowers, not small bulbs
    property bool testing: false

    readonly property bool hanging: decor !== null && sw.holidayHanging !== false
    readonly property bool lit: sw.holidayOutline !== false || style === "lights"
    readonly property real box: 92 * (Number(sw.holidaySize) || 1)
    readonly property int count: Math.max(1, Math.min(24, Number(sw.holidayCount) || 9))
    // your own pictures ("path<tab>time"), or the drawings
    readonly property var pictures: style === "own" && decor && decor.pictures ? decor.pictures : []
    readonly property bool mine: pictures.length > 0
    readonly property var list: mine ? pictures : decor && decor.shapes ? decor.shapes : []
    property var edges: ({})                 // picture -> where its lights go, found below
    function pictureUrl(p) { var a = p.split("\t"); return "file://" + a[0].split("/").map(encodeURIComponent).join("/") + "?" + (a[1] || "") }
    function lightsOf(name) { return mine ? (edges[name] || []) : Shapes.shapes[name] ? Shapes.shapes[name].lights : [] }

    // Finds the edge of a picture: seen from its middle, the furthest solid point in each direction; the lights
    // are then spread evenly along that line. The picture is drawn once, 80 x 80, where it can't be seen.
    Repeater {
        model: hs.mine && hs.lit ? hs.pictures : []
        Canvas {
            id: finder
            required property string modelData
            readonly property string url: hs.pictureUrl(modelData)
            readonly property size real: Qt.size(probe.implicitWidth, probe.implicitHeight)
            width: 80; height: 80; x: -200; opacity: 0.01
            Image { id: probe; visible: false; source: finder.url; onStatusChanged: if (status === Image.Ready) finder.loadImage(finder.url) }
            onImageLoaded: requestPaint()
            onPaint: {
                if (hs.edges[modelData] || !isImageLoaded(url) || real.width < 1) return
                var ctx = getContext("2d"), k = 80 / Math.max(real.width, real.height), w = real.width * k, h = real.height * k
                ctx.clearRect(0, 0, 80, 80)
                ctx.drawImage(url, (80 - w) / 2, (80 - h) / 2, w, h)
                var d = ctx.getImageData(0, 0, 80, 80).data, sx = 0, sy = 0, n = 0, i, x, y
                for (y = 0; y < 80; y++) for (x = 0; x < 80; x++) if (d[(y * 80 + x) * 4 + 3] > 100) { sx += x; sy += y; n++ }
                if (!n) return
                sx /= n; sy /= n
                var ring = [], run = [0], out = []
                for (i = 0; i < 120; i++) {
                    var a = i * Math.PI / 60 - Math.PI / 2, far = 0
                    for (var r = 0; r < 80; r += 0.5) {
                        x = Math.round(sx + r * Math.cos(a)); y = Math.round(sy + r * Math.sin(a))
                        if (x >= 0 && y >= 0 && x < 80 && y < 80 && d[(y * 80 + x) * 4 + 3] > 100) far = r
                    }
                    ring.push([(sx + far * Math.cos(a)) * 1.25, (sy + far * Math.sin(a)) * 1.25])
                }
                ring.push(ring[0])
                for (i = 1; i < ring.length; i++) run.push(run[i - 1] + Math.hypot(ring[i][0] - ring[i - 1][0], ring[i][1] - ring[i - 1][1]))
                var total = run[run.length - 1], m = Math.max(10, Math.min(48, Math.round(total / 10.5)))
                for (var j = 0, q = 0; q < m; q++) { while (run[j + 1] < total * q / m) j++; out.push(ring[j]) }
                var all = {}
                for (var e in hs.edges) all[e] = hs.edges[e]
                all[modelData] = out
                hs.edges = all
            }
        }
    }
    readonly property var colours: decor && decor.colours ? decor.colours : (lamps ? lamps.colours : ["#ffe28a"])

    // the colours of the lights: the holiday's own; or 24 steps round the rainbow, spread along each edge, all together,
    // or each shape in its own time; or white
    readonly property string mode: sw.holidayColours || "holiday"
    readonly property bool coloursMove: mode === "rainbow" || mode === "cycle" || mode === "each"
    readonly property var wheel: { var a = []; for (var i = 0; i < 24; i++) a.push(String(Qt.hsla(i / 24, 1, 0.6, 1))); return a }
    readonly property var lampColours: coloursMove ? wheel : lamps && lamps.sets[mode] ? lamps.sets[mode] : mode === "warm" ? ["#ffc46b"] : mode === "cool" ? ["#e8f3ff"] : colours
    readonly property var lampPictures: lampColours.map(lamp)
    readonly property bool tinted: !mine && (style === "neon" || style === "scifi") && coloursMove
    readonly property int beat: lamps ? lamps.n : 0
    // which colour light i of m on shape k has now
    function turn(i, m, k) {
        if (mode === "rainbow") return (Math.round(i * 24 / m) + beat) % 24
        if (mode === "cycle") return beat % 24
        if (mode === "each") return (beat + k * 7) % 24
        return lamps ? lamps.colourIndex(i, lampColours.length) : i % lampColours.length
    }

    readonly property string style: sw.holidayStyle || "colour"
    function drawing(name, tint, st) {
        var s = Shapes.drawing(name, st || style, tint)
        return s === "" ? "" : "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">' + s + "</svg>")
    }
    function lamp(col) {
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40"><defs><radialGradient id="g"><stop offset="0" stop-color="'
               + col + '" stop-opacity=".9"/><stop offset=".4" stop-color="' + col + '" stop-opacity=".35"/><stop offset="1" stop-color="' + col
               + '" stop-opacity="0"/></radialGradient></defs><circle cx="20" cy="20" r="20" fill="url(#g)"/><circle cx="20" cy="20" r="6.500" fill="' + col
               + '"/><circle cx="19" cy="19" r="3" fill="#fff" opacity=".85"/></svg>')
    }

    // every colour of lamp kept loaded, so a change of colour never shows a gap
    Repeater {
        model: hs.lit && hs.hanging ? hs.lampPictures : []
        Image { required property string modelData; visible: false; source: modelData; sourceSize: Qt.size(32, 32) }
    }

    // ---- hanging ----
    Repeater {
        model: hs.hanging && hs.span > 50 && hs.list.length ? hs.count : 0
        Item {
            id: one
            required property int index
            readonly property bool candles: !hs.mine && hs.decor.menorah > 0 && index === Math.floor(hs.count / 2)
            readonly property string shape: candles ? "menorah" + hs.decor.menorah : hs.list[index % hs.list.length]
            readonly property real side: hs.box * (candles ? 1.6 : 1)
            readonly property real cord: (hs.below ? (hs.belowBig ? 58 : 34) : 12) + [0, 46, 18, 64, 30][index % 5] * Math.min(1.5, hs.box / 92)
            x: hs.startX + (index + 0.5) * hs.span / hs.count - side / 2
            y: hs.startY + cord
            width: side; height: side
            Rectangle {                                      // the string
                x: parent.width / 2 - 0.75; y: -one.cord; width: 1.5; height: one.cord + parent.height * 0.08
                color: "#c8b88a"; opacity: 0.7
            }
            Image {
                id: picture
                anchors.fill: parent
                // when the neon or hologram changes colour, it is drawn once in white and tinted below:
                // drawing it again for every colour left gaps while it loaded
                visible: !hs.tinted
                source: hs.mine ? hs.pictureUrl(one.shape) : hs.drawing(one.shape, hs.tinted ? "#ffffff" : "")
                fillMode: Image.PreserveAspectFit
                asynchronous: hs.mine
                sourceSize: Qt.size(Math.ceil(one.side * 1.5), Math.ceil(one.side * 1.5))
                smooth: true
            }
            Loader {
                anchors.fill: parent
                active: hs.tinted
                sourceComponent: MultiEffect {
                    source: picture
                    colorization: 1
                    colorizationColor: hs.wheel[hs.turn(0, 1, hs.mode === "rainbow" ? 0 : one.index) % 24]
                    autoPaddingEnabled: false
                }
            }
            Repeater {
                model: hs.lit ? hs.lightsOf(one.shape) : []
                Image {
                    required property int index
                    required property var modelData
                    readonly property var at: modelData
                    width: one.side * 0.16; height: width
                    x: at[0] / 100 * one.side - width / 2
                    y: at[1] / 100 * one.side - height / 2
                    sourceSize: Qt.size(32, 32)
                    source: hs.lampPictures[hs.turn(index, hs.lightsOf(one.shape).length, one.index) % hs.lampPictures.length]
                    opacity: 0.25 + 0.75 * (hs.lamps ? hs.lamps.brightAt(index + one.index * 5) : 1)
                }
            }
        }
    }

    // ---- a short shower of shapes now and then ----
    readonly property bool falling: visible && decor !== null && sw.holidayFalling !== false && (!!decor.fall || mine)
    property var bits: []
    property real t: 0
    function shower() {
        var out = []
        for (var i = 0; i < 14; i++)
            out.push({ x: Math.random(), late: Math.random() * 0.35, s: 18 + Math.random() * 26, sway: 14 + Math.random() * 40,
                       ph: Math.random() * 6.28, spin: (Math.random() - 0.5) * 500 })
        bits = out
        drift.restart()
    }
    Timer {
        interval: hs.testing ? 25000 : 240000
        running: hs.falling
        repeat: true
        triggeredOnStart: true
        onTriggered: hs.shower()
    }
    onFallingChanged: if (!falling) { drift.stop(); bits = [] }
    NumberAnimation { id: drift; target: hs; property: "t"; from: 0; to: 1; duration: 16000; onFinished: hs.bits = [] }
    Repeater {
        model: hs.bits
        Image {
            required property var modelData
            required property int index
            readonly property var own: hs.style !== "own" || !hs.decor ? [] : hs.decor.fallPictures && hs.decor.fallPictures.length ? hs.decor.fallPictures : hs.pictures
            readonly property real k: Math.max(0, Math.min(1, (hs.t - modelData.late) / 0.65))
            visible: k > 0 && k < 1
            width: modelData.s; height: width
            x: modelData.x * hs.width + Math.sin(k * 9 + modelData.ph) * modelData.sway
            y: -60 + k * (hs.height + 120)
            rotation: modelData.spin * k
            sourceSize: Qt.size(64, 64)
            source: own.length ? hs.pictureUrl(own[index % own.length]) : hs.decor ? hs.drawing(hs.decor.fall, "", hs.style === "lights" ? "neon" : "") : ""
            fillMode: Image.PreserveAspectFit
            opacity: 0.85
        }
    }
}
