/*
 * X-Seti - Dec 2026 - Atmosphere: lights along the top of the screen, for Christmas and the other holidays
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
    // another holiday's own string: { bulb, colours } (code/holidays.js); Christmas uses the settings
    property var own: null
    readonly property string bulb: own && own.bulb ? own.bulb : (sw.lightsStyle || "small")
    readonly property bool big: !!(own && own.bulb)          // lanterns, flowers ...: fewer and larger than bulbs
    readonly property string colourSet: sw.lightsColours || "multi"
    readonly property real size: (Number(sw.lightsSize) || 1) * (big ? 1.7 : 1)
    readonly property int count: Math.max(5, Math.min(200, Math.round((Number(sw.lightsCount) || 60) * (big ? 0.55 : 1))))
    readonly property real every: Math.max(0.1, Number(sw.lightsEvery) || 1)
    // at the same speed as the clouds: change together with them, in one redraw instead of two
    readonly property bool shared: Math.abs(every - slowEvery) < 0.01

    property bool alsoUsed: false                             // the holiday shapes (HolidayShapes.qml) follow this clock too
    readonly property bool needed: visible || alsoUsed
    property bool coloursMove: false                         // the shapes' lights change colour, whatever the pattern
    // colours that change: running along the string, all together, or each bulb in its own time (24 steps round the rainbow)
    readonly property string change: { var c = big ? (sw.holidayColours || "") : colourSet; return c === "rainbow" || c === "cycle" || c === "each" ? c : "" }
    readonly property var wheel: { var a = []; for (var i = 0; i < 24; i++) a.push(String(Qt.hsla(i / 24, 1, 0.6, 1))); return a }
    readonly property bool moves: pattern !== "steady" || (visible && change !== "") || (alsoUsed && coloursMove)
    property int n: 0
    function step() { if (moves) n = (n + 1) % 100000 }
    Timer { interval: xl.every * 1000; running: xl.needed && !xl.shared && xl.moves; repeat: true; onTriggered: xl.step() }

    readonly property var sets: ({
        retro: ["#2f6bff", "#ff2a1f", "#ff8a1c", "#ffd21f", "#23c552", "#a03cff"],      // the classic box: blue, red, orange, yellow, green, purple
        rgb: ["#ff1a1a", "#19ff3c", "#1e46ff"] })
    readonly property var colours: own && own.colours ? own.colours : sets[colourSet] ? sets[colourSet] : colourSet === "warm" ? ["#ffc46b"]
        : colourSet === "cool" ? ["#e8f3ff", "#7ab8ff"]
        : colourSet === "redgreen" ? ["#ff3b30", "#34c759"]
        : colourSet === "candy" ? ["#ff3b30", "#ffffff"]
        : colourSet === "ice" ? ["#3d8bff", "#ffffff", "#7ad9ff"]
        : ["#ff3b30", "#34c759", "#ffcc00", "#3d8bff", "#ffffff", "#ff7ad9"]

    // which colour bulb i has now
    function colourIndex(i, c) {
        if (pattern === "colourchase") return ((i - n) % c + c) % c
        if (pattern === "together") return Math.floor(n / 2) % c
        return i % c
    }
    function colourAt(i) {
        if (change === "rainbow") return wheel[(i + n) % 24]
        if (change === "cycle") return wheel[n % 24]
        if (change === "each") return wheel[(n + i * 7) % 24]
        return colours[colourIndex(i, colours.length)]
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
        mini: '<circle cx="10" cy="7" r="3" fill="COL"/><circle cx="9.200" cy="6.200" r="1" fill="#fff" opacity=".7"/>',
        // the other holidays' strings
        lantern: '<ellipse cx="10" cy="14" rx="9" ry="7.500" fill="COL"/><path d="M10 6.500V21.500M6.500 7C3.500 11 3.500 17 6.500 21M13.500 7C16.500 11 16.500 17 13.500 21" fill="none" stroke="#ffd76a" stroke-width=".9" opacity=".8"/><rect x="6" y="5" width="8" height="2.200" rx=".8" fill="#f4c542"/><rect x="6" y="20.800" width="8" height="2.200" rx=".8" fill="#f4c542"/><path d="M10 23V31M8 23V29M12 23V29" stroke="#f4c542" stroke-width="1" stroke-linecap="round"/>',
        marigold: '<circle cx="16.2" cy="14.0" r="2.6" fill="COL"/><circle cx="15.0" cy="17.6" r="2.6" fill="COL"/><circle cx="11.9" cy="19.9" r="2.6" fill="COL"/><circle cx="8.1" cy="19.9" r="2.6" fill="COL"/><circle cx="5.0" cy="17.6" r="2.6" fill="COL"/><circle cx="3.8" cy="14.0" r="2.6" fill="COL"/><circle cx="5.0" cy="10.4" r="2.6" fill="COL"/><circle cx="8.1" cy="8.1" r="2.6" fill="COL"/><circle cx="11.9" cy="8.1" r="2.6" fill="COL"/><circle cx="15.0" cy="10.4" r="2.6" fill="COL"/><circle cx="13.0" cy="14.0" r="2.4" fill="COL"/><circle cx="11.9" cy="16.3" r="2.4" fill="COL"/><circle cx="9.3" cy="16.9" r="2.4" fill="COL"/><circle cx="7.3" cy="15.3" r="2.4" fill="COL"/><circle cx="7.3" cy="12.7" r="2.4" fill="COL"/><circle cx="9.3" cy="11.1" r="2.4" fill="COL"/><circle cx="11.9" cy="11.7" r="2.4" fill="COL"/><circle cx="10" cy="14" r="2" fill="#7a2e00" opacity=".55"/><path d="M10 23C7 25 7 28 10 31C13 28 13 25 10 23Z" fill="#2f8f3a"/>',
        moon: '<path d="M13 5C6 5 2 9.500 2 15C2 20.500 6 25 13 25C9 23 7 19.500 7 15C7 10.500 9 7 13 5Z" fill="COL"/><path d="M14 10.500L15.200 13.500L18.500 13.700L16 15.800L16.800 19L14 17.200L11.200 19L12 15.800L9.500 13.700L12.800 13.500Z" fill="#ffffff"/>',
        heart: '<path d="M10 24C4 19 1 15.500 1.500 11.500C2 7.500 7 6.500 10 10.500C13 6.500 18 7.500 18.500 11.500C19 15.500 16 19 10 24Z" fill="COL"/><path d="M4.500 11.500Q5 9.500 7 9.700" fill="none" stroke="#fff" stroke-width="1.300" stroke-linecap="round" opacity=".7"/>',
        clover: '<circle cx="10" cy="9.500" r="4.200" fill="COL"/><circle cx="5.600" cy="15.500" r="4.200" fill="COL"/><circle cx="14.400" cy="15.500" r="4.200" fill="COL"/><path d="M10 13C10 18 11 22 13 25" fill="none" stroke="COL" stroke-width="2" stroke-linecap="round"/>',
        egg: '<path d="M10 5C14.500 5 17 12 17 16.500C17 21 14 24 10 24C6 24 3 21 3 16.500C3 12 5.500 5 10 5Z" fill="COL"/><path d="M4 13L7 15L10 13L13 15L16 13M3.500 18.500L7 20L10 18.500L13 20L16.500 18.500" fill="none" stroke="#fff" stroke-width="1.200" opacity=".85"/>',
        pumpkin: '<ellipse cx="10" cy="15.500" rx="9" ry="7.800" fill="COL"/><path d="M10 8V23M6 8.700C3.500 12 3.500 19 6 22.300M14 8.700C16.500 12 16.500 19 14 22.300" fill="none" stroke="#6b2a00" stroke-width=".9" opacity=".5"/><path d="M4.800 13L8 14.500L5.800 16.300ZM15.200 13L12 14.500L14.200 16.300ZM5 18.300L8 19.300L10 18.500L12 19.300L15 18.300C14 21.500 6 21.500 5 18.300Z" fill="#fff2a0"/>',
        star6: '<path d="M10 4L18.700 19H1.300ZM10 24L1.300 9H18.700Z" fill="COL"/><path d="M10 7L16 17.500H4ZM10 21L4 10.500H16Z" fill="none" stroke="#fff" stroke-width="1" opacity=".8"/>',
        flower: '<circle cx="14.8" cy="14.0" r="4" fill="COL"/><circle cx="11.5" cy="18.6" r="4" fill="COL"/><circle cx="6.1" cy="16.8" r="4" fill="COL"/><circle cx="6.1" cy="11.2" r="4" fill="COL"/><circle cx="11.5" cy="9.4" r="4" fill="COL"/><circle cx="10" cy="14" r="2.800" fill="#fff" opacity=".9"/>'
    })
    readonly property real middle: big ? 14 : bulb === "mini" ? 7 : bulb === "small" ? 13 : bulb === "star" || bulb === "globe" ? 15 : 16      // for the glow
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
    // every colour kept loaded while the colours change, so there are no gaps
    Repeater {
        model: xl.visible && xl.change !== "" ? xl.wheel : []
        Item {
            required property string modelData
            visible: false
            Image { source: xl.glowPicture(modelData); sourceSize: Qt.size(64, 64) }
            Image { source: xl.picture(modelData); sourceSize: Qt.size(Math.ceil(20 * 0.65 * xl.size * 2), Math.ceil(32 * 0.65 * xl.size * 2)) }
        }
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
