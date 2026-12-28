/*
 * X-Seti - Dec 2026 - Atmosphere: living things
 *   birds      small flocks crossing at dawn and dusk
 *   murmuration a starling murmuration at dusk in winter: hundreds of birds turning as one
 *   swifts     sickle-winged swifts racing about on summer evenings
 *   bats       bats flitting at dusk on warm evenings (and on Halloween)
 *   butterflies & bees on warm, sunny, calm days in spring and summer
 * When each appears comes from the widget's sky object (main.qml "life"), passed in as `ex`.
 */
import QtQuick

Item {
    id: life

    property var ex: ({})
    property bool masterEnabled: false
    property real nightDepth: 0
    property real windAngle: 0
    property real windSpeed: 0

    readonly property var sw: ex && ex.switches ? ex.switches : ({})
    function on(name) { return sw[name] !== false }
    readonly property var lf: ex && ex.life ? ex.life : ({})
    readonly property bool birdsWanted: on("birdsOn") && lf.birds === true
    readonly property bool murmurWanted: on("birdsOn") && lf.murmuration === true
    readonly property bool swiftsWanted: on("birdsOn") && lf.swifts === true
    readonly property bool batsWanted: on("batsOn") && lf.bats === true
    readonly property bool bugsWanted: on("insectsOn") && lf.butterflies === true
    readonly property bool testing: sw.fast === true
    readonly property real density: sw.previewDensity !== undefined ? Math.max(0.25, Number(sw.previewDensity)) : 1   // Test preview "Preview amount"
    // birds are dark against the sky by day, nearly black against a dusk sky
    readonly property string ink: nightDepth > 0.3 ? "rgba(8,8,14,0.9)" : "rgba(24,26,34,0.85)"
    // a faint light edge, so they still show against a dark wallpaper (as if catching the last light)
    readonly property string rim: "rgba(255,240,220," + (0.22 - 0.1 * nightDepth) + ")"

    visible: masterEnabled
    property real t: 0

    // ---- everything that flies, moved and drawn together ----
    property var flock: []        // [{x, y, vx, ph, s}]
    property var starlings: []    // [{u: [x,y,z], ph}]
    property var murmur: ({ cx: 0, cy: 0, on: false })
    property var swifts: []
    property var bats: []
    property double nextFlock: 0

    Timer {
        // 10 times a second, three steps at a time: only butterflies and bees move at full speed
        interval: 100
        running: life.visible && (life.birdsWanted || life.murmurWanted || life.swiftsWanted || life.batsWanted
                                  || life.flock.length > 0 || life.murmur.on)
        repeat: true
        onTriggered: { for (var i = 0; i < 3; i++) { life.t += 0.033; life.step() } sky.requestPaint() }
    }

    function step() {
        var W = width, H = height, now = Date.now()
        // a flock now and then, crossing one way or the other
        if (birdsWanted && flock.length === 0 && now > nextFlock) {
            var dir = Math.random() < 0.5 ? 1 : -1, n = 4 + Math.floor(Math.random() * 8)
            var y0 = H * (0.12 + Math.random() * 0.3), v = (2.2 + Math.random() * 1.2) * dir
            var vee = Math.random() < 0.5
            for (var i = 0; i < n; i++) {
                var row = Math.ceil(i / 2), side = i % 2 ? 1 : -1
                flock.push({ x: (dir > 0 ? -60 : W + 60) - dir * (vee ? row * 26 : Math.random() * 90),
                             y: y0 + (vee ? side * row * 15 : (Math.random() - 0.5) * 60),
                             vx: v * (0.97 + Math.random() * 0.06), ph: Math.random() * 6.28, s: 0.8 + Math.random() * 0.4 })
            }
            nextFlock = now + (testing ? 6000 : 60000 + Math.random() * 150000)
        }
        var keep = []
        for (i = 0; i < flock.length; i++) {
            var b = flock[i]
            b.x += b.vx; b.y += Math.sin(t * 1.3 + b.ph) * 0.25; b.ph += 0.42
            if (b.x > -120 && b.x < W + 120) keep.push(b)
        }
        flock = keep
        // the murmuration: a cloud of starlings folding and turning, drifting slowly across
        if (murmurWanted && !murmur.on) {
            var pts = []
            for (i = 0; i < 380; i++) {
                var a = Math.random() * 6.28, z = Math.random() * 2 - 1, r = Math.cbrt(Math.random())
                pts.push({ u: [r * Math.sqrt(1 - z * z) * Math.cos(a), r * Math.sqrt(1 - z * z) * Math.sin(a), r * z], ph: Math.random() * 6.28 })
            }
            starlings = pts
            murmur = { cx: W * 0.25, cy: H * 0.32, on: true }
        } else if (!murmurWanted && murmur.on) murmur = { cx: 0, cy: 0, on: false }
        if (murmur.on) { murmur.cx = W * (0.5 + 0.28 * Math.sin(t * 0.05)); murmur.cy = H * (0.3 + 0.06 * Math.sin(t * 0.09)) }
        // swifts: a few, fast, swooping
        if (swiftsWanted && swifts.length < 5 && Math.random() < 0.02)
            swifts.push({ x: Math.random() < 0.5 ? -30 : W + 30, y: H * (0.1 + Math.random() * 0.4), a: Math.random() * 6.28, sp: 7 + Math.random() * 4 })
        keep = []
        for (i = 0; i < swifts.length; i++) {
            var s = swifts[i]
            s.a += (Math.random() - 0.5) * 0.25
            s.x += Math.cos(s.a) * s.sp; s.y += Math.sin(s.a) * s.sp * 0.6
            if (s.x > -60 && s.x < W + 60 && s.y > -60 && s.y < H * 0.8) keep.push(s)
        }
        swifts = keep
        // bats: erratic, fluttering
        if (batsWanted && bats.length < 5 && Math.random() < 0.03)
            bats.push({ x: Math.random() * W, y: -20, vx: (Math.random() - 0.5) * 4, vy: 2, ph: Math.random() * 6.28, life: 500 + Math.random() * 600 })
        keep = []
        for (i = 0; i < bats.length; i++) {
            var bt = bats[i]
            bt.vx += (Math.random() - 0.5) * 1.6; bt.vy += (Math.random() - 0.5) * 1.4
            bt.vx = Math.max(-5, Math.min(5, bt.vx)); bt.vy = Math.max(-3.5, Math.min(3.5, bt.vy))
            if (bt.y > H * 0.55) bt.vy -= 0.4
            bt.x += bt.vx; bt.y += bt.vy; bt.ph += 0.9; bt.life--
            if (bt.life > 0 && bt.x > -40 && bt.x < W + 40 && bt.y > -40) keep.push(bt)
            else if (bt.life > 0 && bt.y <= -40 && bt.life > 300) keep.push(bt)
        }
        bats = keep
    }

    Canvas {
        id: sky
        anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = life.ink
            ctx.fillStyle = life.ink
            ctx.lineCap = "round"
            // flock birds: a gull-wing "m", flapping
            for (var pass = 0; pass < 2; pass++) {
                ctx.lineWidth = pass === 0 ? 4.5 : 2
                ctx.strokeStyle = pass === 0 ? life.rim : life.ink
                for (var i = 0; i < life.flock.length; i++) {
                    var b = life.flock[i], w = 9 * b.s, f = Math.sin(b.ph) * 5 * b.s
                    ctx.beginPath()
                    ctx.moveTo(b.x - w, b.y - f); ctx.quadraticCurveTo(b.x - w * 0.4, b.y - f * 0.2 - 3, b.x, b.y)
                    ctx.quadraticCurveTo(b.x + w * 0.4, b.y - f * 0.2 - 3, b.x + w, b.y - f)
                    ctx.stroke()
                }
            }
            ctx.strokeStyle = life.ink
            // the murmuration: each bird a speck in a turning, squashing cloud
            if (life.murmur.on) {
                var t = life.t, ca = Math.cos(t * 0.35), sa = Math.sin(t * 0.35), cb = Math.cos(t * 0.22), sb = Math.sin(t * 0.22)
                var sx = 105 + 60 * Math.sin(t * 0.31), sy = 52 + 32 * Math.sin(t * 0.47 + 1)
                for (i = 0; i < life.starlings.length; i++) {
                    var u = life.starlings[i].u
                    var x1 = u[0] * ca - u[2] * sa, z1 = u[0] * sa + u[2] * ca
                    var y1 = u[1] * cb - z1 * sb
                    var px = life.murmur.cx + x1 * sx + Math.sin(t * 2 + life.starlings[i].ph) * 3
                    var py = life.murmur.cy + y1 * sy + Math.sin(x1 * 3 + t * 0.8) * 18
                    ctx.fillStyle = life.rim
                    ctx.fillRect(px - 0.8, py - 0.8, 3.4, 3.0)
                    ctx.fillStyle = life.ink
                    ctx.fillRect(px, py, 1.8, 1.4)
                }
            }
            // swifts: a slim sickle
            ctx.lineWidth = 2.2
            for (i = 0; i < life.swifts.length; i++) {
                var s = life.swifts[i], c = Math.cos(s.a), sn = Math.sin(s.a)
                ctx.beginPath()
                ctx.moveTo(s.x - c * 4 - sn * 11, s.y - sn * 4 + c * 11)
                ctx.quadraticCurveTo(s.x - c * 2, s.y - sn * 2, s.x + c * 5, s.y + sn * 5)
                ctx.quadraticCurveTo(s.x - c * 2, s.y - sn * 2, s.x - c * 4 + sn * 11, s.y - sn * 4 - c * 11)
                ctx.stroke()
            }
            // bats: body with ears, scalloped wings that beat (with the light edge)
            for (i = 0; i < life.bats.length; i++) {
                var bt = life.bats[i], up = Math.sin(bt.ph), sp = 15, x = bt.x, y = bt.y
                ctx.beginPath()
                ctx.moveTo(x - 3, y - 4); ctx.lineTo(x - 4, y - 9); ctx.lineTo(x - 1.5, y - 6)       // ears
                ctx.lineTo(x + 1.5, y - 6); ctx.lineTo(x + 4, y - 9); ctx.lineTo(x + 3, y - 4)
                // right wing: out to the tip, then the scalloped trailing edge back to the body
                ctx.lineTo(x + sp * 0.5, y - 3 - up * 7); ctx.lineTo(x + sp, y - up * 10)
                ctx.quadraticCurveTo(x + sp * 0.8, y + 3 - up * 6, x + sp * 0.66, y + 4 - up * 5)
                ctx.quadraticCurveTo(x + sp * 0.5, y + 1 - up * 4, x + sp * 0.33, y + 5 - up * 2)
                ctx.quadraticCurveTo(x + sp * 0.2, y + 3, x + 2, y + 7)
                ctx.lineTo(x - 2, y + 7)
                ctx.quadraticCurveTo(x - sp * 0.2, y + 3, x - sp * 0.33, y + 5 - up * 2)
                ctx.quadraticCurveTo(x - sp * 0.5, y + 1 - up * 4, x - sp * 0.66, y + 4 - up * 5)
                ctx.quadraticCurveTo(x - sp * 0.8, y + 3 - up * 6, x - sp, y - up * 10)
                ctx.lineTo(x - sp * 0.5, y - 3 - up * 7)
                ctx.closePath()
                ctx.strokeStyle = life.rim; ctx.lineWidth = 2.4; ctx.stroke()
                ctx.fillStyle = life.ink; ctx.fill()
            }
        }
    }

    // ---- butterflies and bees: sprites, fluttering about the lower half ----
    Repeater {
        model: life.bugsWanted ? Math.max(1, Math.round(5 * life.density)) : 0
        Image {
            id: fly
            readonly property int kind: (index * 3 + Math.floor(Math.random() * 10)) % 10
            property real fx: life.width * (0.1 + Math.random() * 0.8)
            property real fy: life.height * (0.45 + Math.random() * 0.4)
            property real ph: Math.random() * 6.28
            width: 30 + (index * 7) % 12; height: width
            source: "../effects/sky/life/butterfly-" + ("0" + kind).slice(-2) + ".png"
            sourceSize.width: 128; sourceSize.height: 128
            smooth: true; mipmap: true
            x: fx - width / 2; y: fy - height / 2
            rotation: Math.sin(ph * 0.3) * 25
            transform: Scale { origin.x: fly.width / 2; xScale: 0.25 + 0.75 * Math.abs(Math.cos(fly.ph * 3.2)) }
            Timer {
                interval: 33; running: life.visible; repeat: true
                onTriggered: {
                    fly.ph += 0.11
                    fly.fx += Math.cos(fly.ph * 0.37) * 1.6 + Math.sin(fly.ph * 0.13 + index) * 0.8
                    fly.fy += Math.sin(fly.ph * 0.29) * 1.1 + Math.sin(fly.ph * 2.1) * 0.9
                    if (fly.fx < -40) fly.fx = life.width + 30
                    if (fly.fx > life.width + 40) fly.fx = -30
                    fly.fy = Math.max(life.height * 0.3, Math.min(life.height - 30, fly.fy))
                }
            }
        }
    }
    Repeater {
        model: life.bugsWanted ? Math.max(1, Math.round(3 * life.density)) : 0
        Image {
            id: bee
            property real bx: life.width * (0.15 + Math.random() * 0.7)
            property real by: life.height * (0.65 + Math.random() * 0.25)
            property real ph: Math.random() * 6.28
            width: 16; height: 16
            source: "../effects/sky/life/bee.png"
            sourceSize.width: 64; sourceSize.height: 64
            x: bx - 8; y: by - 8
            rotation: Math.atan2(Math.sin(ph * 0.8), Math.cos(ph * 0.5)) * 57.3 + 90
            Timer {
                interval: 33; running: life.visible; repeat: true
                onTriggered: {
                    bee.ph += 0.09
                    bee.bx += Math.cos(bee.ph * 0.5) * 2.2 + (Math.random() - 0.5) * 1.5
                    bee.by += Math.sin(bee.ph * 0.8) * 1.4 + (Math.random() - 0.5) * 1.5
                    if (bee.bx < -20) bee.bx = life.width + 10
                    if (bee.bx > life.width + 20) bee.bx = -10
                    bee.by = Math.max(life.height * 0.5, Math.min(life.height - 20, bee.by))
                }
            }
        }
    }
}
