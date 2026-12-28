/*
 * X-Seti - Dec 2026 - Atmosphere: the weather playing behind the hover details
 * Rain, sleet, snow, hail, storm, fog, clouds or stars on one small canvas. Runs only while on screen.
 */
import QtQuick

Canvas {
    id: fx
    property string kind: ""          // rain | sleet | snow | hail | storm | fog | clouds | stars | ""
    property real intensity: 0.5      // 0..1
    property real wind: 0             // -1..1, sideways
    property real strength: 0.7       // how visible (settings)
    property color ink: "#dfeaf8"     // light on a dark theme, dark on a light one
    readonly property bool shown: visible && kind !== "" && Window.window !== null && Window.window.visible

    property var bits: []
    property real t: 0
    property real flash: 0
    property var bolt: []
    property real nextBolt: 1.5

    onKindChanged: seed()
    onWidthChanged: seed()
    onHeightChanged: seed()
    onShownChanged: if (shown) { seed(); requestPaint() }

    function rnd(a, b) { return a + Math.random() * (b - a) }
    function seed() {
        var n = kind === "rain" || kind === "storm" || kind === "sleet" ? 30 + 50 * intensity : kind === "snow" ? 26 + 40 * intensity
              : kind === "hail" ? 34 : kind === "stars" ? 45 : kind === "fog" ? 7 : kind === "clouds" ? 6 : 0
        var a = []
        for (var i = 0; i < n; i++)
            a.push({ x: rnd(-20, width + 20), y: rnd(-20, height), d: rnd(0.4, 1), p: rnd(0, 6.28),
                     s: kind === "sleet" ? i % 3 === 0 : kind === "snow", v: 0, r: rnd(0.25, 0.6), b: 0 })
        bits = a
        bolt = []; flash = 0; nextBolt = 1.2
        requestPaint()
    }

    Timer {
        interval: fx.kind === "fog" || fx.kind === "clouds" || fx.kind === "stars" ? 80 : 33
        running: fx.shown
        repeat: true
        onTriggered: { fx.step(interval / 1000); fx.requestPaint() }
    }
    function step(dt) {
        t += dt
        for (var i = 0; i < bits.length; i++) {
            var b = bits[i]
            if (kind === "stars") continue
            if (kind === "fog" || kind === "clouds") {
                b.x += (4 + 14 * Math.abs(wind)) * b.d * dt * (wind < 0 ? -1 : 1)
                if (b.x > width * 1.4) b.x = -width * 0.4
                if (b.x < -width * 0.4) b.x = width * 1.4
                continue
            }
            var fall = b.s ? 26 + 34 * b.d : kind === "hail" ? 0 : 330 + 260 * b.d
            if (kind === "hail") {
                b.v += 620 * dt
                b.y += b.v * dt
                if (b.y > height - 3 && b.v > 0) {               // one bounce, then a new one from the top
                    if (b.b++ > 0) { b.y = rnd(-60, -5); b.x = rnd(0, width); b.v = rnd(60, 160); b.b = 0 }
                    else { b.y = height - 3; b.v = -b.v * 0.28 }
                }
            } else b.y += fall * dt
            b.x += (b.s ? 22 : 90) * wind * dt + (b.s ? Math.sin(t * 1.6 + b.p) * 9 * dt : 0)
            if (b.y > height + 14 && kind !== "hail") { b.y = -14; b.x = rnd(-20, width + 20) }
        }
        if (kind === "storm") {
            flash = Math.max(0, flash - dt * 3.2)
            nextBolt -= dt
            if (nextBolt <= 0) {
                nextBolt = rnd(2.5, 6); flash = 1
                var p = [], x = rnd(width * 0.2, width * 0.8), y = 0
                while (y < height * 0.75) { p.push([x, y]); x += rnd(-16, 16); y += rnd(12, 26) }
                bolt = p
            }
        }
    }
    function rgba(a) { return "rgba(" + Math.round(ink.r * 255) + "," + Math.round(ink.g * 255) + "," + Math.round(ink.b * 255) + "," + Math.max(0, Math.min(1, a * strength)) + ")" }

    onPaint: {
        var c = getContext("2d")
        c.clearRect(0, 0, width, height)
        if (kind === "") return
        var i, b
        if (kind === "fog" || kind === "clouds") {
            for (i = 0; i < bits.length; i++) {
                b = bits[i]
                var fog = kind === "fog", rx = width * b.r * (fog ? 1.3 : 0.7), ry = fog ? 26 : 20 + 22 * b.r
                var y = fog ? height * (0.12 + 0.8 * i / bits.length) : height * (0.06 + 0.5 * i / bits.length)
                c.save()
                c.translate(b.x, y); c.scale(rx, ry)
                var g = c.createRadialGradient(0, 0, 0, 0, 0, 1)
                g.addColorStop(0, rgba((fog ? 0.26 : 0.30) * b.d)); g.addColorStop(0.6, rgba((fog ? 0.13 : 0.16) * b.d)); g.addColorStop(1, rgba(0))
                c.fillStyle = g
                c.beginPath(); c.arc(0, 0, 1, 0, 6.2832); c.fill()
                c.restore()
            }
            return
        }
        if (kind === "stars") {
            for (i = 0; i < bits.length; i++) {
                b = bits[i]
                c.fillStyle = rgba(0.25 + 0.45 * (0.5 + 0.5 * Math.sin(t * (0.6 + b.d) + b.p)) * b.d)
                c.beginPath(); c.arc(b.x, b.y, 0.6 + b.d * 0.8, 0, 6.2832); c.fill()
            }
            return
        }
        if (flash > 0) {
            c.fillStyle = "rgba(220,225,255," + 0.22 * flash * strength + ")"
            c.fillRect(0, 0, width, height)
            c.strokeStyle = "rgba(255,250,215," + Math.min(1, flash * 1.3) * strength + ")"
            c.lineWidth = 1.8
            c.beginPath()
            for (i = 0; i < bolt.length; i++) i ? c.lineTo(bolt[i][0], bolt[i][1]) : c.moveTo(bolt[i][0], bolt[i][1])
            c.stroke()
        }
        for (i = 0; i < bits.length; i++) {
            b = bits[i]
            if (b.s || kind === "hail") {
                c.fillStyle = rgba(0.35 + 0.5 * b.d)
                c.beginPath(); c.arc(b.x, b.y, kind === "hail" ? 1.4 + 1.3 * b.d : 0.9 + 1.7 * b.d, 0, 6.2832); c.fill()
            } else {
                c.strokeStyle = "rgba(125,185,255," + (0.25 + 0.4 * b.d) * strength + ")"
                c.lineWidth = 0.7 + 0.8 * b.d
                var l = 8 + 9 * b.d
                c.beginPath(); c.moveTo(b.x, b.y); c.lineTo(b.x - wind * l * 0.35, b.y - l); c.stroke()
            }
        }
    }
}
