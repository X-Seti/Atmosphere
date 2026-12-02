/*
 * X-Seti - Dec 2026 - Atmosphere: sky, air and season effects
 *
 * Used twice by AtmosphereLayers.qml:
 *   part: "back"  - overcast dimming, sunrise / sunset glow, stars, the moon in its real phase,
 *                   sun beams, drifting fog, "rain coming" mist, autumn leaves / spring blossom /
 *                   summer fireflies (drawn under the rain and snow)
 *   part: "front" - frost creeping in from the edges, lightning, the severe-weather edge glow
 *                   (drawn over everything)
 * Each effect has its own switch (Settings > Desktop Effects > More effects).
 */
import QtQuick

Item {
    id: sky

    property string part: "back"

    // ---- weather in ----
    property bool masterEnabled: false
    property bool particlesEnabled: true
    property bool isRaining: false
    property bool isSnowing: false
    property bool isClearSky: false
    property bool isDaytime: true
    property real nightDepth: 0
    property real cloudiness: 0
    property real windAngle: 0
    property real windSpeed: 0
    property real temperature: 10        // degrees C
    property bool fog: false
    property bool thunder: false
    property bool severe: false
    property bool rainSoon: false
    property real dayProgress: -1        // 0 sunrise .. 1 sunset; -1 at night
    property real nightProgress: -1      // 0 sunset .. 1 sunrise; -1 by day
    property real sunGlow: 0             // 0..1, strongest at sunrise / sunset
    property real moonPhase: 0           // 0 new, 0.5 full
    property string season: "winter"

    // ---- switches ----
    property bool fogOn: true
    property bool frostOn: true
    property bool lightningOn: true
    property bool sunOn: true
    property bool skyTintOn: true
    property bool seasonOn: true
    property bool moonOn: true
    property bool warningOn: true
    property bool rainSoonOn: true
    property real frostSpeed: 1          // test mode speeds frost up

    readonly property bool back: part === "back"
    readonly property bool front: part === "front"
    readonly property bool wet: isRaining || isSnowing
    readonly property real windX: -Math.sin(windAngle * Math.PI / 180) * Math.min(1, windSpeed / 12)

    visible: masterEnabled

    // ================================================================ back

    // overcast: a grey day dims and flattens the colours a little
    Rectangle {
        anchors.fill: parent
        visible: sky.back && sky.skyTintOn
        color: "#2a2f3a"
        opacity: sky.isDaytime ? Math.max(0, (sky.cloudiness - 65) / 35) * 0.16 : 0
        Behavior on opacity { NumberAnimation { duration: 20000 } }
    }

    // sunrise / sunset: a warm glow rising from the horizon
    Rectangle {
        anchors.fill: parent
        visible: sky.back && sky.skyTintOn && opacity > 0.005
        opacity: sky.sunGlow * (1 - Math.min(0.7, sky.cloudiness / 140))
        Behavior on opacity { NumberAnimation { duration: 30000 } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1.0, 0.55, 0.35, 0.0) }
            GradientStop { position: 0.45; color: Qt.rgba(1.0, 0.55, 0.30, 0.06) }
            GradientStop { position: 0.85; color: Qt.rgba(1.0, 0.48, 0.22, 0.20) }
            GradientStop { position: 1.0; color: Qt.rgba(1.0, 0.40, 0.18, 0.26) }
        }
    }

    // stars, deep into a clear night
    Item {
        id: stars
        anchors.fill: parent
        visible: sky.back && sky.moonOn && opacity > 0.01
        opacity: Math.max(0, (sky.nightDepth - 0.35) / 0.65) * Math.max(0, 1 - sky.cloudiness / 55)
                 * (sky.wet || sky.fog ? 0 : 1)
        Behavior on opacity { NumberAnimation { duration: 15000 } }
        Repeater {
            model: stars.visible ? 90 : 0
            Rectangle {
                property real tw: 2500 + Math.random() * 5000
                x: Math.random() * stars.width
                y: Math.pow(Math.random(), 1.6) * stars.height * 0.62     // more near the top
                width: Math.random() < 0.15 ? 2.8 : 1.8
                height: width
                radius: width / 2
                color: Math.random() < 0.2 ? "#ffe9c8" : (Math.random() < 0.3 ? "#cfe0ff" : "#ffffff")
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.25 + Math.random() * 0.3; to: 0.95; duration: tw; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.25 + Math.random() * 0.3; duration: tw; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // the moon, in its real phase, crossing the sky through the night
    Canvas {
        id: moon
        readonly property real q: sky.nightProgress < 0 ? 0.5 : sky.nightProgress
        width: 64
        height: 64
        x: sky.width * (0.12 + 0.76 * q) - width / 2
        y: sky.height * (0.30 - 0.18 * Math.sin(Math.PI * q)) - height / 2
        visible: sky.back && sky.moonOn && opacity > 0.01
        opacity: Math.min(1, sky.nightDepth * 2.2) * Math.max(0, 1 - sky.cloudiness / 75)
                 * (sky.wet || sky.fog ? 0 : 1) * (Math.abs(sky.moonPhase - 0.0) < 0.03 || sky.moonPhase > 0.97 ? 0 : 1)
        Behavior on opacity { NumberAnimation { duration: 15000 } }
        property real phase: sky.moonPhase
        onPhaseChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            var r = 18, cx = width / 2, cy = height / 2
            // soft glow
            var g = ctx.createRadialGradient(cx, cy, r * 0.8, cx, cy, r * 1.75)
            g.addColorStop(0, "rgba(255,250,230,0.22)")
            g.addColorStop(1, "rgba(255,250,230,0)")
            ctx.fillStyle = g
            ctx.fillRect(0, 0, width, height)
            // the dark disc, faintly visible
            ctx.fillStyle = "rgba(40,48,70,0.45)"
            ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill()
            // the lit part: outer half-circle + an ellipse for the terminator
            var p = phase, waxing = p < 0.5
            var k = Math.cos(p * 2 * Math.PI)               // 1 new .. -1 full
            ctx.fillStyle = "#f3efe2"
            ctx.beginPath()
            ctx.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, !waxing)          // lit limb
            var steps = 24
            for (var i = 0; i <= steps; i++) {                                // terminator
                var a = Math.PI / 2 - i * Math.PI / steps
                ctx.lineTo(cx + (waxing ? 1 : -1) * k * r * Math.cos(a), cy + r * Math.sin(a))
            }
            ctx.closePath()
            ctx.fill()
            // a few maria (darker patches), only where lit - drawn lightly
            ctx.globalCompositeOperation = "source-atop"
            ctx.fillStyle = "rgba(150,150,140,0.28)"
            ctx.beginPath(); ctx.arc(cx - 5, cy - 4, 5, 0, Math.PI * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(cx + 4, cy + 3, 4, 0, Math.PI * 2); ctx.fill()
            ctx.beginPath(); ctx.arc(cx - 2, cy + 8, 3, 0, Math.PI * 2); ctx.fill()
            ctx.globalCompositeOperation = "source-over"
        }
        Component.onCompleted: requestPaint()
    }

    // sun beams on a clear day, coming from where the sun is (left in the morning, right later)
    Item {
        id: beams
        anchors.fill: parent
        clip: true
        visible: sky.back && sky.sunOn && opacity > 0.01
        readonly property real p: sky.dayProgress < 0 ? 0.5 : sky.dayProgress
        opacity: (sky.isDaytime && (sky.isClearSky || sky.cloudiness < 45) && !sky.wet && !sky.fog ? 1 : 0)
                 * (0.55 + 0.45 * Math.sin(Math.PI * p)) * Math.max(0.2, 1 - sky.cloudiness / 60)
        Behavior on opacity { NumberAnimation { duration: 20000 } }
        Item {
            id: sun
            x: beams.width * (0.08 + 0.84 * beams.p)
            y: -beams.height * 0.25
            Repeater {
                model: 5
                Rectangle {
                    property real spread: (index - 2) * 9 + (beams.p - 0.5) * 50
                    width: 90 + index * 23 % 70
                    height: beams.height * 1.6
                    x: -width / 2
                    transformOrigin: Item.Top
                    rotation: spread
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.rgba(1.0, 0.93, 0.7, 0.0) }
                        GradientStop { position: 0.5; color: Qt.rgba(1.0, 0.93, 0.7, 0.15 + 0.05 * (index % 2)) }
                        GradientStop { position: 1.0; color: Qt.rgba(1.0, 0.93, 0.7, 0.0) }
                    }
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.55; duration: 7000 + index * 1300; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 7000 + index * 1300; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }

    // fog: two banks of soft noise drifting with the wind
    Item {
        id: fogLayer
        anchors.fill: parent
        clip: true
        visible: sky.back && sky.fogOn && opacity > 0.01
        opacity: sky.fog ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 25000 } }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0.85, 0.88, 0.92, 0.14) }
        Repeater {
            model: 2
            Image {
                property real speed: (index === 0 ? 0.25 : 0.45) * (sky.windX >= 0 ? 1 : -1) * (0.4 + Math.abs(sky.windX))
                width: fogLayer.width + 1024
                height: fogLayer.height
                source: "../effects/sky/fog.png"
                fillMode: Image.Tile
                opacity: index === 0 ? 0.55 : 0.35
                scale: index === 0 ? 1.0 : 1.6
                property real shift: 0
                x: -512 + (shift % 512)
                NumberAnimation on shift {
                    running: fogLayer.visible
                    from: 0; to: 512 * (index === 0 ? 1 : -1)
                    duration: index === 0 ? 120000 : 85000
                    loops: Animation.Infinite
                }
            }
        }
    }

    // rain coming within the hour: the glass starts to mist faintly
    Image {
        anchors.fill: parent
        visible: sky.back && sky.rainSoonOn && opacity > 0.01
        source: "../effects/rain/mist.png"
        fillMode: Image.Tile
        opacity: sky.rainSoon && !sky.wet ? 0.22 : 0
        Behavior on opacity { NumberAnimation { duration: 90000 } }
    }

    // ---- seasons: autumn leaves, spring blossom, summer fireflies ----
    readonly property string seasonKind: {
        if (!seasonOn || !particlesEnabled || wet || fog) return ""
        if (season === "autumn") return "leaves"
        if (season === "spring" && isDaytime) return "petals"
        if (season === "summer" && nightDepth > 0.25 && temperature >= 12 && cloudiness < 90) return "fireflies"
        return ""
    }
    Item {
        id: seasonLayer
        anchors.fill: parent
        visible: sky.back && sky.seasonKind !== ""
        property int count: sky.seasonKind === "leaves" ? Math.round(10 + Math.min(12, sky.windSpeed))
                          : sky.seasonKind === "petals" ? 18 : sky.seasonKind === "fireflies" ? 22 : 0
        ListModel { id: bits }
        function spawn(anywhere) {
            var k = sky.seasonKind
            var leafColours = ["#c2551f", "#d98a2b", "#a8401c", "#e0b13a", "#8f3a17", "#b8762a"]
            var petalColours = ["#ffd6e6", "#ffffff", "#ffc2da", "#fbe3ee"]
            bits.append({
                "x": Math.random() * seasonLayer.width,
                "y": anywhere || k === "fireflies" ? Math.random() * seasonLayer.height * (k === "fireflies" ? 0.55 : 1) + (k === "fireflies" ? seasonLayer.height * 0.4 : 0)
                                                   : -20,
                "vy": k === "leaves" ? 0.6 + Math.random() * 0.8 : k === "petals" ? 0.35 + Math.random() * 0.4 : 0,
                "ph": Math.random() * 6.28,
                "rot": Math.random() * 360,
                "spin": (Math.random() - 0.5) * (k === "leaves" ? 4 : 2),
                "sz": k === "leaves" ? 13 + Math.random() * 11 : k === "petals" ? 5 + Math.random() * 5 : 3 + Math.random() * 2,
                "col": k === "leaves" ? leafColours[Math.floor(Math.random() * leafColours.length)]
                     : k === "petals" ? petalColours[Math.floor(Math.random() * petalColours.length)] : "#dcff7a",
                "glow": 0
            })
        }
        onVisibleChanged: if (!visible) bits.clear()
        Connections {
            target: sky
            function onSeasonKindChanged() { bits.clear() }
        }
        Timer {
            interval: 33
            running: seasonLayer.visible
            repeat: true
            onTriggered: {
                var k = sky.seasonKind, W = seasonLayer.width, H = seasonLayer.height
                while (bits.count < seasonLayer.count) seasonLayer.spawn(bits.count < seasonLayer.count / 2)
                for (var i = bits.count - 1; i >= 0; i--) {
                    var b = bits.get(i)
                    var ph = b.ph + (k === "fireflies" ? 0.02 : 0.035)
                    var x = b.x, y = b.y
                    if (k === "fireflies") {               // wander, blink
                        x += Math.sin(ph * 1.3) * 0.5 + Math.sin(ph * 0.37) * 0.3
                        y += Math.cos(ph * 0.9) * 0.35
                        bits.setProperty(i, "glow", Math.max(0, Math.sin(ph * 1.7 + b.rot)))
                    } else {                               // fall, sway, spin, drift with the wind
                        x += Math.sin(ph) * (k === "leaves" ? 1.2 : 0.9) + sky.windX * 2.2
                        y += b.vy
                        bits.setProperty(i, "rot", b.rot + b.spin)
                    }
                    if (y > H + 30 || x < -40 || x > W + 40) { bits.remove(i); continue }
                    bits.setProperty(i, "x", x)
                    bits.setProperty(i, "y", y)
                    bits.setProperty(i, "ph", ph)
                }
            }
        }
        Repeater {
            model: bits
            Item {
                x: model.x
                y: model.y
                // a leaf: a pointed oval with a centre vein
                Rectangle {
                    visible: sky.seasonKind === "leaves"
                    width: model.sz; height: model.sz * 0.55; radius: height / 2
                    x: -width / 2; y: -height / 2
                    rotation: model.rot
                    color: model.col
                    opacity: 0.9
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.85; height: 1; color: Qt.darker(model.col, 1.4); opacity: 0.6 }
                }
                // a blossom petal
                Rectangle {
                    visible: sky.seasonKind === "petals"
                    width: model.sz; height: model.sz * 0.7; radius: height / 2
                    x: -width / 2; y: -height / 2
                    rotation: model.rot
                    color: model.col
                    opacity: 0.92
                }
                // a firefly: a soft green-yellow glow that blinks
                Rectangle {
                    visible: sky.seasonKind === "fireflies"
                    width: model.sz * 5; height: width; radius: width / 2
                    x: -width / 2; y: -height / 2
                    color: Qt.rgba(0.85, 1.0, 0.45, 0.16 * model.glow)
                    Rectangle {
                        anchors.centerIn: parent
                        width: model.sz; height: width; radius: width / 2
                        color: Qt.rgba(0.92, 1.0, 0.6, 0.95 * model.glow)
                    }
                }
            }
        }
    }

    // ================================================================ front

    // frost: grows in from the edges and corners while it's freezing, melts back when it isn't
    property real frostProgress: 0
    readonly property real frostTarget: frostOn && temperature <= 0 ? Math.max(0.3, Math.min(1, -temperature / 6 + 0.3)) : 0
    Timer {
        interval: 2000
        running: sky.masterEnabled && (sky.frostProgress > 0 || sky.frostTarget > 0)
        repeat: true
        onTriggered: {
            var t = sky.frostTarget, p = sky.frostProgress
            // ~12 min to grow fully, ~8 min to melt
            p = t > p ? Math.min(t, p + 0.0028 * sky.frostSpeed * (1 + (t - p)))
                      : Math.max(t, p - 0.0042 * sky.frostSpeed)
            sky.frostProgress = p < 0.002 ? 0 : p
        }
    }
    Image { id: frostImg; source: "../effects/sky/frost.png"; visible: false; smooth: true }
    Image { id: fogImg; source: "../effects/sky/fog.png"; visible: false; smooth: true }
    ShaderEffectSource { id: frostTex; sourceItem: frostImg; hideSource: true; wrapMode: ShaderEffectSource.Repeat; visible: false }
    ShaderEffectSource { id: noiseTex; sourceItem: fogImg; hideSource: true; wrapMode: ShaderEffectSource.Repeat; visible: false }
    ShaderEffect {
        anchors.fill: parent
        visible: sky.front && sky.frostProgress > 0.003
        property variant frostTex: frostTex
        property variant noiseTex: noiseTex
        property real progress: sky.frostProgress
        property real aspect: width / Math.max(1, height)
        fragmentShader: "../effects/sky/frost.frag.qsb"
    }

    // lightning: a flash now and then (sometimes with a bolt) while there's thunder
    Item {
        id: lightning
        anchors.fill: parent
        visible: sky.front && sky.lightningOn && sky.thunder
        Rectangle {
            id: flash
            anchors.fill: parent
            color: "#eef3ff"
            opacity: 0
        }
        Canvas {
            id: bolt
            anchors.fill: parent
            opacity: 0
            property var path: []
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                if (!path.length) return
                for (var pass = 0; pass < 2; pass++) {
                    ctx.strokeStyle = pass === 0 ? "rgba(180,200,255,0.35)" : "rgba(255,255,255,0.95)"
                    ctx.lineWidth = pass === 0 ? 7 : 2
                    for (var b = 0; b < path.length; b++) {
                        var pts = path[b]
                        ctx.beginPath()
                        ctx.moveTo(pts[0][0], pts[0][1])
                        for (var i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1])
                        ctx.stroke()
                    }
                }
            }
        }
        function strike() {
            // sometimes a visible bolt from the top, with a branch or two
            if (Math.random() < 0.45) {
                var paths = [], x = width * (0.15 + Math.random() * 0.7), y = 0, pts = [[x, y]]
                var end = height * (0.35 + Math.random() * 0.35)
                while (y < end) {
                    x += (Math.random() - 0.5) * 38
                    y += 12 + Math.random() * 22
                    pts.push([x, y])
                    if (Math.random() < 0.12) {
                        var bx = x, by = y, br = [[bx, by]]
                        for (var j = 0; j < 6; j++) { bx += (Math.random() - 0.3) * 30; by += 10 + Math.random() * 16; br.push([bx, by]) }
                        paths.push(br)
                    }
                }
                paths.unshift(pts)
                bolt.path = paths
            } else {
                bolt.path = []
            }
            bolt.requestPaint()
            strikeAnim.restart()
        }
        SequentialAnimation {
            id: strikeAnim
            ParallelAnimation {
                NumberAnimation { target: flash; property: "opacity"; to: 0.45; duration: 45 }
                NumberAnimation { target: bolt; property: "opacity"; to: 1; duration: 30 }
            }
            NumberAnimation { target: flash; property: "opacity"; to: 0.08; duration: 90 }
            NumberAnimation { target: flash; property: "opacity"; to: 0.35; duration: 40 }
            ParallelAnimation {
                NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 520; easing.type: Easing.OutQuad }
                NumberAnimation { target: bolt; property: "opacity"; to: 0; duration: 380 }
            }
        }
        Timer {
            id: strikeTimer
            running: lightning.visible
            repeat: true
            interval: 9000
            onTriggered: {
                lightning.strike()
                interval = 6000 + Math.random() * 26000          // every 6-32 s
            }
        }
    }

    // severe weather: a slow red glow around the edges
    Item {
        anchors.fill: parent
        visible: sky.front && sky.warningOn && sky.severe
        SequentialAnimation on opacity {
            running: parent.visible
            loops: Animation.Infinite
            NumberAnimation { from: 0.35; to: 0.85; duration: 2600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.85; to: 0.35; duration: 2600; easing.type: Easing.InOutSine }
        }
        Rectangle {          // top
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 70
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.95, 0.12, 0.10, 0.55) }
                GradientStop { position: 1; color: Qt.rgba(0.95, 0.12, 0.10, 0) }
            }
        }
        Rectangle {          // bottom
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 70
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.95, 0.12, 0.10, 0) }
                GradientStop { position: 1; color: Qt.rgba(0.95, 0.12, 0.10, 0.55) }
            }
        }
        Rectangle {          // left
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            width: 70
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0.95, 0.12, 0.10, 0.55) }
                GradientStop { position: 1; color: Qt.rgba(0.95, 0.12, 0.10, 0) }
            }
        }
        Rectangle {          // right
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
            width: 70
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0.95, 0.12, 0.10, 0) }
                GradientStop { position: 1; color: Qt.rgba(0.95, 0.12, 0.10, 0.55) }
            }
        }
    }
}
