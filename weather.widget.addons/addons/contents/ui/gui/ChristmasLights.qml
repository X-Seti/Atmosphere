/*
 * X-Seti - Dec 2026 - Atmosphere: Christmas lights along the top of the screen
 *
 * A wire in droops with bulbs hanging from it. Pattern, bulb style, colours, size, how many, how fast and
 * how wide are set in Settings > Desktop Effects > Holidays (`sw`: the switches passed on by main.qml).
 * Used by SkyExtras.qml, in the widget and in the wallpaper.
 *
 * The bulbs only change when step() is called: every change redraws the whole desktop, so there are no
 * animations here (one for each bulb once kept every panel and desktop redrawing 60 times a second).
 */
import QtQuick

Item {
    id: xl
    property var sw: ({})
    property real nightDepth: 0
    property real slowEvery: 1                                // seconds between changes of the other slow effects

    readonly property string pattern: sw.lightsPattern || "twinkle"
    readonly property string bulb: sw.lightsStyle || "small"
    readonly property string colourSet: sw.lightsColours || "multi"
    readonly property real size: Number(sw.lightsSize) || 1
    readonly property int count: Math.max(5, Math.min(200, Number(sw.lightsCount) || 60))
    readonly property real every: Math.max(0.1, Number(sw.lightsEvery) || 1)
    // at the same speed as the clouds: change together with them, in one redraw instead of two
    readonly property bool shared: Math.abs(every - slowEvery) < 0.01

    property int n: 0
    function step() { if (pattern !== "steady") n = (n + 1) % 100000 }
    Timer { interval: xl.every * 1000; running: xl.visible && !xl.shared && xl.pattern !== "steady"; repeat: true; onTriggered: xl.step() }

    readonly property var colours: colourSet === "warm" ? ["#ffc46b"]
        : colourSet === "cool" ? ["#e8f3ff", "#7ab8ff"]
        : colourSet === "redgreen" ? ["#ff3b30", "#34c759"]
        : colourSet === "candy" ? ["#ff3b30", "#ffffff"]
        : colourSet === "ice" ? ["#3d8bff", "#ffffff", "#7ad9ff"]
        : ["#ff3b30", "#34c759", "#ffcc00", "#3d8bff", "#ffffff", "#ff7ad9"]

    // which colour bulb i has now
    function colourAt(i) {
        var c = colours.length
        if (pattern === "colourchase") return colours[((i - n) % c + c) % c]
        if (pattern === "together") return colours[Math.floor(n / 2) % c]
        return colours[i % c]
    }
    // how bright, 0 off .. 1 full
    function brightAt(i) {
        if (pattern === "chase") return ((i - n) % 3 + 3) % 3 === 0 ? 1 : 0.12
        if (pattern === "alternate") return (i + n) % 2 ? 1 : 0.12
        if (pattern === "wave") return 0.15 + 0.85 * Math.pow(0.5 + 0.5 * Math.cos(i * 0.45 - n * 0.7), 1.5)
        if (pattern === "sparkle") { var r = Math.sin((i + 1) * 12.9898 + n * 78.233) * 43758.5453; return r - Math.floor(r) > 0.72 ? 1 : 0.3 }
        if (pattern === "together") return n % 2 ? 0.55 : 1
        if (pattern === "twinkle") {                          // each in its own time
            var period = 6 + (i * 337) % 7 + (i * 211) % 5
            return 0.45 + 0.55 * (0.5 + 0.5 * Math.sin(6.2832 * n / period + i))
        }
        return 1
    }

    // ---- bulbs, in a box 20 wide and 32 high, hanging from the middle of the top ----
    readonly property var shapes: ({
        small: '<ellipse cx="10" cy="13" rx="5" ry="7.500" fill="COL"/><ellipse cx="8.500" cy="11" rx="1.400" ry="2.600" fill="#fff" opacity=".6"/>',
        classic: '<path d="M6 6H14C18 13 15 23 10 29C5 23 2 13 6 6Z" fill="COL"/><path d="M7 10C5.500 14 6.500 18 8 21" fill="none" stroke="#fff" stroke-width="1.600" stroke-linecap="round" opacity=".6"/>',
        globe: '<circle cx="10" cy="15" r="9.500" fill="COL"/><ellipse cx="6.800" cy="11.500" rx="2" ry="3" fill="#fff" opacity=".6"/>',
        star: '<path d="M10 4.500L12.900 11.500L20 12L14.600 16.700L16.300 24L10 20L3.700 24L5.400 16.700L0 12L7.100 11.500Z" fill="COL" stroke="COL" stroke-linejoin="round"/><circle cx="10" cy="14.500" r="2.400" fill="#fff" opacity=".55"/>',
        icicle: '<path d="M5.500 5H14.500L11 30Q10 32 9 30Z" fill="COL"/><path d="M8 7L9.300 24" stroke="#fff" stroke-width="1.500" stroke-linecap="round" opacity=".65"/>',
        mini: '<circle cx="10" cy="7" r="3" fill="COL"/><circle cx="9.200" cy="6.200" r="1" fill="#fff" opacity=".7"/>'
    })
    readonly property real middle: bulb === "mini" ? 7 : bulb === "small" ? 13 : bulb === "star" || bulb === "globe" ? 15 : 16      // for the glow
    function picture(col) {
        var cap = bulb === "mini" ? "" : '<rect x="7.300" y="1" width="5.400" height="5.500" rx="1.200" fill="#1f3d2b"/>'
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 32">'
               + (shapes[bulb] || shapes.small).replace(/COL/g, col) + cap + "</svg>")
    }
    function glowPicture(col) {
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40"><defs><radialGradient id="g"><stop offset="0" stop-color="'
               + col + '" stop-opacity=".75"/><stop offset=".45" stop-color="' + col + '" stop-opacity=".25"/><stop offset="1" stop-color="' + col + '" stop-opacity="0"/></radialGradient></defs><circle cx="20" cy="20" r="20" fill="url(#g)"/></svg>')
    }

    // ---- the wire: whole droops, about 260 px each ----
    readonly property int droops: Math.max(1, Math.round(width / 260))
    readonly property real span: width / droops
    Canvas {
        width: parent.width; height: 30
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = "rgba(30,40,30,0.85)"
            ctx.lineWidth = 1.5
            ctx.beginPath()
            for (var i = 0; i < xl.droops; i++) {
                ctx.moveTo(i * xl.span, 4)
                ctx.quadraticCurveTo((i + 0.5) * xl.span, 44, (i + 1) * xl.span, 4)
            }
            ctx.stroke()
        }
        onWidthChanged: requestPaint()
    }
    Repeater {
        model: xl.visible && xl.width > 50 ? xl.count : 0
        Item {
            id: one
            required property int index
            readonly property real bright: { xl.n; return xl.brightAt(index) }
            readonly property string colour: { xl.n; return xl.colourAt(index) }
            readonly property real u: (x % xl.span) / xl.span
            readonly property real k: 0.65 * xl.size            // px for each unit of the drawing
            x: (index + 0.5) * xl.width / xl.count
            y: 3 + 80 * u * (1 - u)
            rotation: (index * 37) % 13 - 6                     // none hangs quite straight
            transformOrigin: Item.TopLeft
            Image {
                readonly property real s: 34 * one.k * (xl.bulb === "mini" ? 0.6 : 1)
                width: s; height: s; x: -s / 2; y: xl.middle * one.k - s / 2
                sourceSize: Qt.size(64, 64)
                source: xl.glowPicture(one.colour)
                opacity: one.bright * (0.45 + 0.55 * xl.nightDepth)
            }
            Image {
                width: 20 * one.k; height: 32 * one.k; x: -width / 2
                sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                source: xl.picture(one.colour)
                opacity: 0.35 + 0.65 * one.bright
            }
        }
    }
}
