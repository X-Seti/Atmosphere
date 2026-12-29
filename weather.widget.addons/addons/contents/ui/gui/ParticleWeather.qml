/*
 * X-Seti - Dec 2026 - Atmosphere: rain, snow, sleet, hail and wind-blown bits as ONE particle system
 *
 * Replaces the four separate layers (each a ListModel + Timer + Repeater, moving every drop and
 * flake from JavaScript 30-60 times a second). Here a single QtQuick.Particles ParticleSystem
 * does it all: each kind is one ImageParticle (one batched draw on the GPU), and the motion is
 * worked out on the GPU from each particle's start, speed and acceleration, so the CPU only does
 * the emitting. Only the snow wobble and the wind bob (Wander) touch particles every frame, and
 * on Low quality they are switched off.
 *
 * Used by AtmosphereLayers.qml (atm = that item). Keep the wallpaper copy in step (install-wallpaper.sh).
 */
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Particles

Item {
    id: pw
    property var atm: null

    readonly property real wd: Math.max(1, width)
    readonly property real ht: Math.max(1, height)
    function num(n, d) { return atm ? atm.num(n, d) : d }
    function sw(n) { return atm ? atm.sw(n) : true }
    readonly property real q: atm ? atm.quality : 1
    readonly property real pd: atm ? atm.previewDensity : 1
    readonly property real ri: atm ? atm.rainIntensity : 0.5
    readonly property real depth: atm ? atm.depthAmt : 0          // 0 off .. 1: wider spread of sizes and speeds
    readonly property bool lively: q > 0.45                         // Low quality: no wobble / bob
    readonly property bool base: !!atm && atm.masterEnabled && atm.particlesEnabled && !atm.doodle

    // ---- what is on ----
    readonly property bool sleet: !!atm && atm.isRaining && !!(atm.extra && atm.extra.sleet) && sw("precipOn")
    readonly property bool rainOn: base && atm.isRaining && !atm.glassMode
    readonly property bool snowOn: base && (atm.isSnowing || sleet)
    readonly property bool hailOn: base && atm.isRaining && !!(atm.extra && atm.extra.hail) && sw("precipOn")
    readonly property real windEffect: atm ? Math.min(1, atm.windSpeed / 15) : 0
    readonly property bool windOn: base && windEffect > 0.33 && sw("windGustsOn") && !atm.isRaining && !atm.isSnowing
    readonly property bool anyOn: rainOn || snowOn || hailOn || blowing

    // Wind-blown bits come in gusts by day, and not after dark, when you can hardly see them: things
    // crossing the whole screen need drawing 60 times a second, and it's windy for hours on end.
    // A test preview blows all the time.
    readonly property bool preview: !!atm && atm.switches.testing === true
    readonly property bool windWanted: windOn && (preview || atm.nightDepth < 0.6)
    property bool gust: false               // new bits are setting off
    property bool blowing: false            // some are still on their way across
    onWindWantedChanged: { gust = false; if (windWanted) startGust(); else blowing = false }
    function startGust() { gust = true; blowing = true; gustEnd.restart() }
    Timer { id: gustEnd; interval: 5000; onTriggered: if (!pw.preview) { pw.gust = false; gustTail.restart() } }
    Timer { id: gustTail; interval: pw.windLife; onTriggered: { pw.blowing = false; gustNext.restart() } }
    Timer {
        id: gustNext                        // the stronger the wind, the sooner the next one
        interval: 1000 * (150 - 90 * pw.windEffect)
        onTriggered: if (pw.windWanted) pw.startGust()
    }
    onPreviewChanged: if (!preview && gust) gustEnd.restart()
    onGustChanged: if (gust) { gustTail.stop(); gustNext.stop() }

    // ---- rain (speeds in px per second: the old per-frame numbers x 60) ----
    // wind angle is where the wind blows FROM: a west wind (270) pushes right
    readonly property real fallX: atm ? -Math.sin(atm.windAngle * Math.PI / 180) * atm.windSpeed * 0.35 : 0
    readonly property real fallY: 6 + ri * 10 + (atm ? atm.windSpeed : 0) * 0.15
    readonly property real rainVx: fallX * 60 * num("rainSpeed", 1)
    readonly property real rainVy: Math.max(60, fallY * 60 * num("rainSpeed", 1))
    readonly property int maxDrops: Math.max(4, Math.round((60 + ri * 160) * num("rainAmount", 1) * pd * q))
    readonly property real rainLen: (10 + 11 * (0.4 + ri)) * 1.6
    readonly property real rainDx: rainVx / rainVy * ht                // sideways travel over one fall
    readonly property int rainLife: Math.round(1000 * (ht + 160) / (rainVy * 0.6))
    readonly property var rainSet: [0, 8, 16, 24]

    // ---- snow and sleet ----
    readonly property bool wet: sleet && !(atm && atm.isSnowing)
    readonly property real snowSpd: num("snowSpeed", 1)
    readonly property real drift: atm ? -Math.sin(atm.windAngle * Math.PI / 180) * atm.windSpeed * 0.25 * 60 * snowSpd : 0
    readonly property int maxFlakes: Math.max(2, Math.round((wet ? 35 : 30 + 50 * Math.min(1, ri + 0.3)) * num("snowAmount", 1) * pd * q))
    readonly property real softVy: 100 * snowSpd * (wet ? 2.6 : 1)
    readonly property real crystalVy: 141 * snowSpd
    readonly property int softCount: wet ? maxFlakes : Math.round(maxFlakes * 0.7)
    readonly property int crystalCount: wet ? 0 : maxFlakes - softCount
    readonly property real snowDx: drift / softVy * ht

    // ---- hail ----
    readonly property real hailD: pd * q * num("hailAmount", 1)

    // ---- wind: dust, seed fluff, twigs, leaves in autumn, petals in spring ----
    readonly property real windDir: atm && -Math.sin(atm.windAngle * Math.PI / 180) < 0 ? -1 : 1
    readonly property int maxBits: Math.max(1, Math.round((5 + windEffect * 22) * pd * q * num("windBitsAmount", 1)))
    readonly property real windV: 135 * (0.6 + windEffect)
    readonly property int windLife: Math.round(1000 * (wd + 160) / (windV * 0.55))
    readonly property string season: atm ? atm.season : ""
    readonly property real seasonShare: season === "autumn" ? 0.5 : season === "spring" ? 0.3 : 0
    readonly property real windDim: atm ? 1 - 0.6 * atm.nightDepth : 1
    readonly property string leafSet: atm && atm.switches.leafSet ? atm.switches.leafSet : "uk"
    readonly property string leafDir: "../effects/sky/leaves/" + leafSet + "/"
    // share of the bits, by kind: plain bits all year, leaves in autumn, petals in spring
    function windShare(kind) {
        return kind === "dust" ? (1 - seasonShare) * 4 / 36
             : kind === "twig" ? (1 - seasonShare) * 28 / 108
             : kind === "leaf" ? (season === "autumn" ? 0.5 / 3 : 0)
             : (season === "spring" ? 0.15 : 0)
    }
    // group, kind, image (leaves: inside leafDir), size, alpha, spin (deg/s).
    // This list must never change while running: a changed model deletes and remakes the painters,
    // and Qt's ParticleSystem keeps pointers to the deleted ones (it crashed plasmashell at start,
    // when the season arrived). Season and leaf set are read inside the delegate instead.
    readonly property var windKinds: [
        { g: "dust",   k: "dust",  src: "../effects/sky/debris/bit-02.png", sz: 14, a: 0.85, spin: 15 },
        { g: "puff",   k: "dust",  src: "../effects/sky/debris/bit-05.png", sz: 49, a: 0.5,  spin: 15 },
        { g: "twigA",  k: "twig",  src: "../effects/sky/debris/bit-09.png", sz: 32, a: 0.85, spin: 135 },
        { g: "twigB",  k: "twig",  src: "../effects/sky/debris/bit-12.png", sz: 32, a: 0.85, spin: 135 },
        { g: "twigC",  k: "twig",  src: "../effects/sky/debris/bit-21.png", sz: 32, a: 0.85, spin: 135 },
        { g: "leafA",  k: "leaf",  src: "leaf-03.png", sz: 24, a: 0.85, spin: 135 },
        { g: "leafB",  k: "leaf",  src: "leaf-11.png", sz: 24, a: 0.85, spin: 135 },
        { g: "leafC",  k: "leaf",  src: "leaf-19.png", sz: 24, a: 0.85, spin: 135 },
        { g: "petalA", k: "petal", src: "../effects/sky/petals/petal-02.png", sz: 17, a: 0.85, spin: 135 },
        { g: "petalB", k: "petal", src: "../effects/sky/petals/petal-12.png", sz: 17, a: 0.85, spin: 135 }
    ]

    ParticleSystem {
        id: ps
        anchors.fill: parent
        running: pw.anyOn && pw.visible
    }

    // ================= RAIN: four streak shapes =================
    Repeater {
        model: pw.rainSet
        Item {
            id: rv
            required property int modelData
            anchors.fill: parent
            ImageParticle {
                system: ps
                groups: ["rain" + rv.modelData]
                source: "../effects/rain/streak-sq-" + (rv.modelData < 10 ? "0" : "") + rv.modelData + ".png"
                alpha: 0.78
                alphaVariation: 0.22
                rotation: -90                    // the streak stands upright; autoRotation leans it with the wind
                autoRotation: true
                entryEffect: ImageParticle.None
            }
            Emitter {
                system: ps
                group: "rain" + rv.modelData
                enabled: pw.rainOn
                x: Math.min(0, -pw.rainDx) - 20
                y: -pw.rainLen - 30
                width: pw.wd + Math.abs(pw.rainDx) + 40
                height: 20
                emitRate: pw.maxDrops / 4 * pw.rainVy / (pw.ht + 80)
                maximumEmitted: Math.ceil(pw.maxDrops / 4 * 1.25)
                lifeSpan: pw.rainLife
                size: pw.rainLen * (1 + 0.2 * pw.depth)
                sizeVariation: pw.rainLen * (0.45 + 0.5 * pw.depth)
                velocity: PointDirection {
                    x: pw.rainVx; xVariation: Math.abs(pw.rainVx) * (0.15 + 0.4 * pw.depth)
                    y: pw.rainVy; yVariation: pw.rainVy * (0.3 + 0.3 * pw.depth)
                }
            }
        }
    }

    // ================= SNOW: soft flakes and crystals (sleet: soft, small, fast) =================
    Repeater {
        model: [ { g: "soft0", v: 2, crystal: false }, { g: "soft1", v: 6, crystal: false },
                 { g: "cry0", v: 14, crystal: true }, { g: "cry1", v: 23, crystal: true } ]
        Item {
            id: sv
            required property var modelData
            readonly property int count: (modelData.crystal ? pw.crystalCount : pw.softCount) / 2
            readonly property real vy: modelData.crystal ? pw.crystalVy : pw.softVy
            readonly property real sz: modelData.crystal ? 15 : pw.wet ? 6 : 7
            anchors.fill: parent
            ImageParticle {
                system: ps
                groups: ["snow" + sv.modelData.g]
                source: "../effects/sky/snow/flake-" + (sv.modelData.v < 10 ? "0" : "") + sv.modelData.v + ".png"
                alpha: 0.8
                alphaVariation: 0.2
                rotationVariation: 180
                rotationVelocityVariation: 48
                entryEffect: ImageParticle.None
            }
            Emitter {
                system: ps
                group: "snow" + sv.modelData.g
                enabled: pw.snowOn && sv.count > 0
                x: Math.min(0, -pw.snowDx) - 40
                y: -40
                width: pw.wd + Math.abs(pw.snowDx) + 80
                height: 20
                emitRate: sv.count * sv.vy / (pw.ht + 60)
                maximumEmitted: Math.ceil(sv.count * 1.3) + 1
                lifeSpan: Math.round(1000 * (pw.ht + 120) / (sv.vy * 0.5))
                size: sv.sz * (1 + 0.3 * pw.depth)
                sizeVariation: sv.sz * (0.45 + 0.6 * pw.depth)
                velocity: PointDirection {
                    x: pw.drift; xVariation: 12
                    y: sv.vy; yVariation: sv.vy * (0.4 + 0.3 * pw.depth)
                }
            }
        }
    }
    // the gentle side-to-side wobble of falling flakes
    Wander {
        system: ps
        groups: ["snowsoft0", "snowsoft1", "snowcry0", "snowcry1"]
        enabled: pw.lively && pw.snowOn
        affectedParameter: Wander.Velocity
        xVariance: 48 * pw.snowSpd
        pace: 40
    }

    // ================= HAIL: hard pellets that bounce off the bottom =================
    ImageParticle {
        system: ps
        groups: ["hail"]
        source: "../effects/rain/hail.png"
        alpha: 0.95
        entryEffect: ImageParticle.Fade
    }
    Emitter {
        system: ps
        group: "hail"
        enabled: pw.hailOn
        x: 0; y: -60
        width: pw.wd; height: 50
        emitRate: 60 * pw.hailD
        maximumEmitted: Math.ceil(150 * pw.hailD)
        // the fall (570 px/s down, 820 px/s2 gravity) plus a couple of bounces, then they fade
        lifeSpan: Math.round(1000 * (-570 + Math.sqrt(570 * 570 + 4 * 410 * (pw.ht + 60))) / 820) + 800
        lifeSpanVariation: 250
        size: 6
        sizeVariation: 3
        velocity: PointDirection { x: pw.fallX * 18; xVariation: 20; y: 570; yVariation: 120 }
        acceleration: PointDirection { y: 820 }
    }
    Affector {
        system: ps
        groups: ["hail"]
        x: -50; y: pw.ht - 8
        width: pw.wd + 100; height: 80
        onAffectParticles: (particles, dt) => {
            for (var i = 0; i < particles.length; i++) {
                var p = particles[i]
                if (p.vy > 0) {                          // bounce, a little lower each time
                    p.y = pw.ht - 8
                    p.vy = -p.vy * (0.3 + Math.random() * 0.15)
                    p.vx = (Math.random() - 0.5) * 120
                    p.update = true
                }
            }
        }
    }

    // ================= WIND: bits tumbling across from the windward side =================
    Repeater {
        model: pw.windKinds
        Item {
            id: wv
            required property var modelData
            readonly property int count: Math.round(pw.maxBits * pw.windShare(modelData.k))
            anchors.fill: parent
            ImageParticle {
                system: ps
                groups: ["wind" + wv.modelData.g]
                source: (wv.modelData.k === "leaf" ? pw.leafDir : "") + wv.modelData.src
                alpha: wv.modelData.a
                alphaVariation: 0.1
                opacity: pw.windDim
                rotationVariation: 180
                rotationVelocityVariation: wv.modelData.spin
            }
            Emitter {
                system: ps
                group: "wind" + wv.modelData.g
                enabled: pw.gust && wv.count > 0
                x: pw.windDir > 0 ? -70 : pw.wd + 10
                y: 0; width: 60; height: pw.ht
                emitRate: wv.count * pw.windV / (pw.wd + 160)
                maximumEmitted: Math.ceil(wv.count * 1.4) + 1
                lifeSpan: pw.windLife
                startTime: pw.windLife               // the screen starts with some already on it
                size: wv.modelData.sz * (1 + 0.3 * pw.depth)
                sizeVariation: wv.modelData.sz * (0.3 + 0.5 * pw.depth)
                velocity: PointDirection {
                    x: pw.windDir * pw.windV; xVariation: pw.windV * 0.45
                    y: wv.modelData.g === "dust" ? -3 : 7.5; yVariation: 6
                }
            }
        }
    }
    // the bob as they ride the breeze
    Wander {
        system: ps
        groups: ["winddust", "windpuff", "windtwigA", "windtwigB", "windtwigC",
                 "windleafA", "windleafB", "windleafC", "windpetalA", "windpetalB"]
        enabled: pw.lively && pw.blowing
        affectedParameter: Wander.Velocity
        yVariance: 42
        pace: 30
    }

    // ================= anything that has fallen past the bottom goes =================
    Age {
        system: ps
        groups: ["rain0", "rain8", "rain16", "rain24", "snowsoft0", "snowsoft1", "snowcry0", "snowcry1"]
        x: -pw.wd; y: pw.ht + 40
        width: pw.wd * 3; height: 4000
        lifeLeft: 0
        once: true
    }
}
