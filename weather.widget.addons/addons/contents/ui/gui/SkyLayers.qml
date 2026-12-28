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
import QtQuick.Effects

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
    // where the sky sits on the screen (settings: Sun and moon): the horizon line and the point
    // straight overhead, as fractions of the height; and how big the moon is drawn
    property real horizonY: 0.70
    property real zenithY: 0.08
    property real moonScale: 1
    property real starScale: 1           // how big the stars are (setting)
    property real slowEvery: 1           // seconds between changes of the sun rays, fog and warning glow (setting)
    property real starEvery: 0.5         // seconds between changes of the twinkling (setting)
    property real moonHalo: 1            // halo strength (settings)
    function skyFracY(alt) { return horizonY - (horizonY - zenithY) * Math.sin(alt * Math.PI / 180) }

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
    property var moonPos: null           // { x 0..1 east..west, alt degrees, tilt degrees } (weatherMapping moonSky)
    property real sunX: -1               // the sun's real place across the screen (0..1), -1: unknown
    property var lunar: null             // a lunar eclipse in progress: { type, umbra 0..1, dim }
    property string leafSet: "uk"
    property real previewDensity: 1      // Test preview "Preview amount": more or fewer leaves, petals, fireflies
    property real quality: 1             // Effects quality (0.4 Low .. 1.5 Ultra)
    property real leavesAmount: 1        // settings x quality: how many autumn leaves
    property real petalsAmount: 1        // settings x quality: how many spring petals
    property real leafSize: 1            // setting: size of leaves and petals
    property int fireflyCount: 30        // how many on a summer night (setting)         // uk | us | ca: which trees the leaves come from
    property bool fast: false            // just after a test preview: effects clear in seconds
    // right after starting (before the first weather is in) everything snaps into place
    property bool settled: false
    Timer { interval: 10000; running: sky.masterEnabled && !sky.settled; onTriggered: sky.settled = true }
    readonly property real fade: (fast || !settled) ? 0.1 : 1

    readonly property bool back: part === "back"
    readonly property bool front: part === "front"
    readonly property bool wet: isRaining || isSnowing
    readonly property real windX: -Math.sin(windAngle * Math.PI / 180) * Math.min(1, windSpeed / 12)

    visible: masterEnabled

    // One slow clock for everything that moves gently: sun rays, fog, the warning glow. The stars have their own.
    // (An endless animation on any of them, or one for each of 90 stars, redraws the whole desktop 60 times a
    // second for as long as it shows. These are slow enough not to need it.)
    property real beat: 0                // seconds, wraps every 10 hours
    Timer {
        interval: Math.max(40, sky.slowEvery * 1000)
        running: sky.visible && (fogLayer.visible || beams.visible || (warnGlow.visible && sky.warnPulse))
        repeat: true
        onTriggered: sky.beat = (sky.beat + interval / 1000) % 36000
    }
    property real starBeat: 0
    Timer {
        interval: Math.max(100, sky.starEvery * 1000)
        running: sky.visible && stars.visible
        repeat: true
        onTriggered: sky.starBeat = (sky.starBeat + interval / 1000) % 36000
    }

    // ================================================================ back

    // overcast: a grey day dims and flattens the colours a little
    Rectangle {
        anchors.fill: parent
        visible: sky.back && sky.skyTintOn
        color: "#2a2f3a"
        opacity: sky.isDaytime ? Math.max(0, (sky.cloudiness - 65) / 35) * 0.16 : 0
        Behavior on opacity { NumberAnimation { duration: 20000 * sky.fade } }
    }

    // sunrise / sunset: a warm glow rising from the horizon
    Rectangle {
        anchors.fill: parent
        visible: sky.back && sky.skyTintOn && opacity > 0.005
        opacity: sky.sunGlow * (1 - Math.min(0.7, sky.cloudiness / 140))
        Behavior on opacity { NumberAnimation { duration: 30000 * sky.fade } }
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
        Behavior on opacity { NumberAnimation { duration: 15000 * sky.fade } }
        Repeater {
            model: stars.visible ? 90 : 0
            Rectangle {
                // from dim to bright and back every 5 to 15 seconds, each star in its own time
                readonly property real period: 5 + Math.random() * 10
                readonly property real phase: Math.random() * 6.28
                readonly property real dim: 0.25 + Math.random() * 0.3
                opacity: dim + (0.95 - dim) * (0.5 + 0.5 * Math.sin(6.2832 * sky.starBeat / period + phase))
                x: Math.random() * stars.width
                y: Math.pow(Math.random(), 1.6) * stars.height * 0.62     // more near the top
                readonly property real size: Math.random() < 0.15 ? 2.8 : 1.8      // a few brighter ones
                width: size * sky.starScale
                height: width
                radius: width / 2
                color: Math.random() < 0.2 ? "#ffe9c8" : (Math.random() < 0.3 ? "#cfe0ff" : "#ffffff")
            }
        }
    }

    // the moon, in its real phase, where it really is: the desktop is the half of the sky you
    // face (south, or north south of the equator) - the east horizon on one side, the west on the
    // other, 180 degrees between - and as high as it is above the horizon. It's up by day too
    // (paler), and its lit side faces the sun.
    Item {
        id: moon
        readonly property bool real: sky.moonPos !== null && sky.moonPos !== undefined && sky.moonPos.alt !== undefined
        readonly property real q: sky.nightProgress < 0 ? 0.5 : sky.nightProgress
        readonly property real alt: real ? sky.moonPos.alt : 30
        readonly property real across: real ? sky.moonPos.x : 0.12 + 0.76 * q
        width: 150 * sky.moonScale
        height: width
        x: sky.width * (0.04 + 0.92 * across) - width / 2
        y: real ? sky.height * sky.skyFracY(Math.max(0, alt)) - height / 2
                : sky.height * (0.30 - 0.18 * Math.sin(Math.PI * q)) - height / 2
        Behavior on x { NumberAnimation { duration: sky.settled && !sky.fast ? 30000 : 0 } }
        Behavior on y { NumberAnimation { duration: sky.settled && !sky.fast ? 30000 : 0 } }
        // turn it so the lit side faces the sun (drawn lit on the right when waxing, left when waning)
        rotation: real ? sky.moonPos.tilt - (sky.moonPhase < 0.5 ? 90 : -90) : 0
        visible: sky.back && sky.moonOn && opacity > 0.01
        opacity: (real ? Math.min(1, Math.max(0, (alt + 1) / 4)) : 1)                  // rising / setting
                 * (sky.isDaytime ? 0.45 : Math.min(1, 0.45 + sky.nightDepth * 1.6))   // pale by day
                 * Math.max(0, 1 - sky.cloudiness / 75)
                 * (sky.wet || sky.fog ? 0 : 1) * (Math.abs(sky.moonPhase - 0.0) < 0.03 || sky.moonPhase > 0.97 ? 0 : 1)
        Behavior on opacity { NumberAnimation { duration: 15000 * sky.fade } }
        property real phase: sky.moonPhase
        property real shadowed: sky.lunar ? sky.lunar.umbra : 0         // in the earth's shadow: no glow
        // a soft halo, stronger the more of it is lit; through thin cloud, a faint coloured corona
        ShaderEffect {
            anchors.fill: parent
            readonly property real lit: (1 - Math.cos(moon.phase * 2 * Math.PI)) / 2 * (1 - 0.9 * moon.shadowed)
            property color tint: Qt.rgba(1, 0.98, 0.9, 1)
            property real core: 0.22
            property real coreI: 0.05 + 0.12 * lit
            property real haloI: (0.06 + 0.20 * lit) * sky.moonHalo
            property real haloK: 2.6
            property real ring: Math.max(0, Math.min(1, (sky.cloudiness - 12) / 15)) * Math.max(0, 1 - (sky.cloudiness - 45) / 20) * lit * sky.moonHalo
            property real ringR: 0.62
            fragmentShader: "../effects/sky/glow.frag.qsb"
        }
        // the moon itself: one of 24 phases (effects/sky/moon/), drawn from real lunar geography
        Image {
            id: moonImage
            anchors.centerIn: parent
            width: 54 * sky.moonScale
            height: width
            source: "../effects/sky/moon/moon-" + ("0" + (Math.round(moon.phase * 24) % 24)).slice(-2) + ".png"
            sourceSize.width: 256; sourceSize.height: 256
            smooth: true
            mipmap: true
            // in the earth's shadow the moon goes dark and coppery red
            layer.enabled: sky.lunar !== null
            layer.effect: MultiEffect {
                colorization: sky.lunar ? 0.85 * sky.lunar.umbra : 0
                colorizationColor: "#a3381a"
                brightness: sky.lunar ? -(0.35 * sky.lunar.umbra + (sky.lunar.dim || 0)) : 0
            }
        }
    }

    // sun rays on a clear day: soft shafts of light from where the sun really is (effects/sky/sunrays.frag),
    // stronger pointing down the screen, fading with distance; added light only, drifting slowly
    property real sunAlt: -90            // the sun's real height (degrees); -90: unknown
    property real sunRays: 1             // strength (settings)
    ShaderEffect {
        id: beams
        anchors.fill: parent
        visible: sky.back && sky.sunOn && opacity > 0.01
        readonly property real p: sky.sunX >= 0 ? Math.min(1.1, Math.max(-0.1, sky.sunX)) : sky.dayProgress < 0 ? 0.5 : sky.dayProgress
        // the same place the sun's glow is drawn (SkyExtras)
        property point sun: Qt.point(width * (0.04 + 0.92 * p),
                                     sky.sunAlt > -90 ? height * sky.skyFracY(Math.max(-0.05, sky.sunAlt)) : -height * 0.1)
        property size size: Qt.size(width, height)
        property real strength: sky.sunRays
        property real warm: Math.min(1, sky.sunGlow * 1.2)
        property real time: sky.beat
        readonly property real breathe: 0.875 + 0.125 * Math.cos(6.2832 * sky.beat / 22)
        // the breathing is kept out of the fade below, or the fade would never finish
        opacity: level * breathe
        property real level: (sky.isDaytime && (sky.isClearSky || sky.cloudiness < 45) && !sky.wet && !sky.fog ? 1 : 0)
                 * (sky.sunAlt > -90 ? Math.min(1, Math.max(0, (sky.sunAlt + 2) / 6)) : 1)
                 * Math.max(0.2, 1 - sky.cloudiness / 60)
        Behavior on level { NumberAnimation { duration: 4000 } }
        fragmentShader: "../effects/sky/sunrays.frag.qsb"
    }

    // fog: rolling, drifting banks of soft noise (effects/sky/fog.frag), thicker near the ground;
    // pale by day, a dim blue-grey at night
    property real fogDensity: 1          // settings
    // depth (settings): 0 off; leaves, petals and fireflies get a distance, near ones bigger and faster
    property real depthAmt: 0
    function dScale(d) { return Math.pow(6, depthAmt * (d - 0.5)) }   // ~0.4x far .. ~2.5x near at full
    function dFade(d) { return 1 - depthAmt * 0.55 * (1 - d) }
    Image { id: fogNoiseImg; source: "../effects/sky/cloudnoise.png"; visible: false; smooth: true }
    ShaderEffectSource { id: fogNoise; sourceItem: fogNoiseImg; hideSource: true; wrapMode: ShaderEffectSource.Repeat; visible: false }
    ShaderEffect {
        id: fogLayer
        anchors.fill: parent
        visible: sky.back && sky.fogOn && opacity > 0.01
        opacity: sky.fog ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 25000 * sky.fade } }
        property real aspect: width / Math.max(1, height)
        property real time: sky.beat
        readonly property real speed: 0.4 + Math.min(1.6, Math.abs(sky.windX) + sky.windSpeed / 10)
        property point wind: Qt.point((sky.windX >= 0 ? 1 : -1) * speed * 4, -0.3 * speed)
        property real density: sky.fogDensity
        property real ground: 0.8
        readonly property real day: sky.isDaytime ? 1 - sky.nightDepth * 0.5 : Math.max(0, 0.35 - sky.nightDepth)
        property color tint: Qt.rgba(0.20 + 0.66 * day, 0.22 + 0.67 * day, 0.27 + 0.66 * day, 1)
        property variant noiseTex: fogNoise
        fragmentShader: "../effects/sky/fog.frag.qsb"
    }

    // rain coming within the hour: the glass starts to mist faintly
    Image {
        anchors.fill: parent
        visible: sky.back && sky.rainSoonOn && opacity > 0.01
        source: "../effects/rain/mist.png"
        fillMode: Image.Tile
        opacity: sky.rainSoon && !sky.wet ? 0.22 : 0
        Behavior on opacity { NumberAnimation { duration: 90000 * sky.fade } }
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
        property int count: Math.round((sky.seasonKind === "leaves" ? (10 + Math.min(12, sky.windSpeed)) * sky.leavesAmount
                          : sky.seasonKind === "petals" ? 22 * sky.petalsAmount
                          : sky.seasonKind === "fireflies" ? sky.fireflyCount * sky.quality : 0) * sky.previewDensity)
        ListModel { id: bits }
        function spawn(anywhere) {
            var k = sky.seasonKind
            var leafColours = ["#c2551f", "#d98a2b", "#a8401c", "#e0b13a", "#8f3a17", "#b8762a"]
            var petalColours = ["#ffd6e6", "#ffffff", "#ffc2da", "#fbe3ee"]
            var dz = sky.depthAmt > 0 ? Math.random() : 0.5, ds = sky.dScale(dz)
            bits.append({
                "x": Math.random() * seasonLayer.width,
                // fireflies keep low, thickest near the ground
                "y": k === "fireflies" ? seasonLayer.height * (1 - 0.6 * Math.pow(Math.random(), 1.8)) - 10
                   : anywhere ? Math.random() * seasonLayer.height
                                                   : -20,
                "vy": (k === "leaves" ? 0.6 + Math.random() * 0.8 : k === "petals" ? 0.35 + Math.random() * 0.4 : 0) * ds,
                "ph": Math.random() * 6.28,
                "rot": Math.random() * 360,
                "spin": (Math.random() - 0.5) * (k === "leaves" ? 4 : 2),
                "sz": (k === "leaves" ? 30 + Math.pow(Math.random(), 1.3) * 42 : k === "petals" ? 14 + Math.pow(Math.random(), 1.3) * 24 : 3 + Math.random() * 2) * ds * (k === "fireflies" ? 1 : sky.leafSize),
                "dz": dz,
                "dop": sky.dFade(dz),
                "leaf": Math.floor(Math.random() * 30),
                "flip": Math.random() * 6.28,                       // tumbling: turns edge-on and over
                "flipSpeed": 0.03 + Math.random() * 0.07,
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
            // leaves and petals 30 times a second; fireflies 10, three steps at a time
            interval: sky.seasonKind === "fireflies" ? 100 : 33
            running: seasonLayer.visible
            repeat: true
            onTriggered: { for (var n = sky.seasonKind === "fireflies" ? 3 : 1; n > 0; n--) step() }
            function step() {
                var k = sky.seasonKind, W = seasonLayer.width, H = seasonLayer.height
                while (bits.count < seasonLayer.count) seasonLayer.spawn(bits.count < seasonLayer.count / 2)
                for (var i = bits.count - 1; i >= 0; i--) {
                    var b = bits.get(i)
                    var ph = b.ph + (k === "fireflies" ? 0.02 : 0.035)
                    var x = b.x, y = b.y
                    if (k === "fireflies") {               // wander low; flash, then dark for a few seconds
                        x += Math.sin(ph * 1.3) * 0.5 + Math.sin(ph * 0.37) * 0.3
                        y += Math.cos(ph * 0.9) * 0.35
                        var period = 1.8 + (b.rot % 100) / 100 * 2.4            // every 3-7 s, each its own rhythm
                        var f = (ph + b.rot) % period, g = 0
                        if (f < 0.35) g = Math.sin(Math.PI * f / 0.35)              // a ~0.6 s flash
                        else if (b.rot > 250 && f > 0.5 && f < 0.8) g = 0.7 * Math.sin(Math.PI * (f - 0.5) / 0.3)   // some flash twice
                        bits.setProperty(i, "glow", g)
                    } else {                               // fall, sway, spin, drift with the wind
                        x += (Math.sin(ph) * (k === "leaves" ? 1.2 : 0.9) + sky.windX * 2.2) * sky.dScale(b.dz)
                        y += b.vy
                        bits.setProperty(i, "rot", b.rot + b.spin)
                        if (k === "leaves" || k === "petals") {
                            // bigger leaves fall slower and swing more as they tumble
                            bits.setProperty(i, "flip", b.flip + b.flipSpeed)
                            y += (Math.abs(Math.cos(b.flip)) - 0.5) * 0.6
                        }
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
                z: model.dz
                opacity: model.dop
                // a leaf: one of 30 from the region's set (effects/sky/leaves/<set>/), spinning and tumbling over as it falls
                Image {
                    visible: sky.seasonKind === "leaves"
                    width: model.sz; height: model.sz
                    x: -width / 2; y: -height / 2
                    source: visible ? "../effects/sky/leaves/" + sky.leafSet + "/leaf-" + (model.leaf < 10 ? "0" : "") + model.leaf + ".png" : ""
                    sourceSize.width: 128; sourceSize.height: 128
                    smooth: true
                    mipmap: true
                    rotation: model.rot
                    // turning over: squashed edge-on, the underside a little darker
                    transform: Scale {
                        origin.x: model.sz / 2; origin.y: model.sz / 2
                        xScale: Math.max(0.08, Math.abs(Math.cos(model.flip)))
                        yScale: 0.85 + 0.15 * Math.abs(Math.sin(model.flip * 0.7))
                    }
                    opacity: Math.cos(model.flip) < 0 ? 0.82 : 0.95
                }
                // blossom: one of 30 petals and flowers (effects/sky/petals/), tumbling like the leaves
                Image {
                    visible: sky.seasonKind === "petals"
                    width: model.sz; height: model.sz
                    x: -width / 2; y: -height / 2
                    source: visible ? "../effects/sky/petals/petal-" + (model.leaf < 10 ? "0" : "") + model.leaf + ".png" : ""
                    sourceSize.width: 128; sourceSize.height: 128
                    smooth: true
                    mipmap: true
                    rotation: model.rot
                    transform: Scale {
                        origin.x: model.sz / 2; origin.y: model.sz / 2
                        xScale: Math.max(0.1, Math.abs(Math.cos(model.flip)))
                        yScale: 0.85 + 0.15 * Math.abs(Math.sin(model.flip * 0.7))
                    }
                    opacity: 0.94
                }
                // a firefly: a bright green-yellow point in a soft glow, lit only when it flashes
                Item {
                    id: fly
                    property real size: model.sz
                    visible: sky.seasonKind === "fireflies" && model.glow > 0.01
                    opacity: model.glow
                    Repeater {
                        model: [ [9, 0.05], [6, 0.08], [3.6, 0.14], [2, 0.3] ]   // halo rings: size x, alpha
                        Rectangle {
                            width: fly.size * modelData[0]; height: width; radius: width / 2
                            x: -width / 2; y: -height / 2
                            color: Qt.rgba(0.82, 1.0, 0.4, modelData[1])
                        }
                    }
                    Rectangle {
                        width: fly.size; height: width; radius: width / 2
                        x: -width / 2; y: -height / 2
                        color: Qt.rgba(0.95, 1.0, 0.7, 1)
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
                      : Math.max(t, p - 0.0042 * sky.frostSpeed * (sky.fast ? 40 : 1))
            sky.frostProgress = p < 0.002 ? 0 : p
        }
    }
    Image { id: frostImg; source: "../effects/sky/frost.png"; visible: false; smooth: true }
    Image { id: fogImg; source: "../effects/sky/noise.png"; visible: false; smooth: true }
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

    // lightning: a flash now and then (often with a bolt) while there's thunder - drawn by a shader
    // (effects/sky/lightning.frag): a jagged bolt with branches, and the sky lit up unevenly
    property real lightningStrength: 1   // settings
    Item {
        id: lightning
        anchors.fill: parent
        visible: sky.front && sky.lightningOn && sky.thunder
        ShaderEffect {
            id: bolt
            anchors.fill: parent
            visible: boltI > 0.002 || flashI > 0.002           // nothing to draw between strikes
            property size size: Qt.size(width, height)
            property real seed: 1
            property real x0: 0.5
            property real yEnd: 0.6
            property real boltI: 0
            property real flashI: 0
            opacity: sky.lightningStrength
            property variant noiseTex: fogNoise
            fragmentShader: "../effects/sky/lightning.frag.qsb"
        }
        function strike() {
            bolt.seed = Math.random() * 100
            bolt.x0 = 0.12 + Math.random() * 0.76
            bolt.yEnd = 0.35 + Math.random() * 0.45
            strikeAnim.boltPeak = Math.random() < 0.6 ? 1 : 0     // sometimes only a flash in the clouds
            strikeAnim.restart()
        }
        SequentialAnimation {
            id: strikeAnim
            property real boltPeak: 1
            ParallelAnimation {
                NumberAnimation { target: bolt; property: "flashI"; to: 0.9; duration: 45 }
                NumberAnimation { target: bolt; property: "boltI"; to: strikeAnim.boltPeak; duration: 30 }
            }
            NumberAnimation { target: bolt; property: "flashI"; to: 0.15; duration: 90 }
            ParallelAnimation {      // the return stroke: a second, brighter pulse
                NumberAnimation { target: bolt; property: "flashI"; to: 0.7; duration: 40 }
                NumberAnimation { target: bolt; property: "boltI"; to: strikeAnim.boltPeak; duration: 40 }
            }
            ParallelAnimation {
                NumberAnimation { target: bolt; property: "flashI"; to: 0; duration: 520; easing.type: Easing.OutQuad }
                NumberAnimation { target: bolt; property: "boltI"; to: 0; duration: 380; easing.type: Easing.InQuad }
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

    // freezing rain: clear ice glazes the screen edges, with little icicles hanging from the top
    property bool glaze: false
    Item {
        id: glazeLayer
        anchors.fill: parent
        visible: sky.front && opacity > 0.01
        opacity: sky.glaze ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 30000 * sky.fade } }
        readonly property real w: 46
        Repeater {
            model: 4
            Rectangle {     // a clear, glassy band along each edge: bright at the very edge, a sheen inside
                readonly property bool horiz: index < 2
                x: index === 3 ? parent.width - width : 0
                y: index === 1 ? parent.height - height : 0
                width: horiz ? parent.width : glazeLayer.w
                height: horiz ? glazeLayer.w : parent.height
                gradient: Gradient {
                    orientation: horiz ? Gradient.Vertical : Gradient.Horizontal
                    GradientStop { position: 0.0; color: (index === 0 || index === 2) ? Qt.rgba(0.86, 0.94, 1, 0.42) : Qt.rgba(0.86, 0.94, 1, 0) }
                    GradientStop { position: 0.35; color: Qt.rgba(0.8, 0.9, 1, 0.12) }
                    GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0.2) }
                    GradientStop { position: 1.0; color: (index === 1 || index === 3) ? Qt.rgba(0.86, 0.94, 1, 0.42) : Qt.rgba(0.86, 0.94, 1, 0) }
                }
            }
        }
        Repeater {          // frozen drips along the top edge
            model: Math.floor(sky.width / 38)
            Image {
                x: index * 38 + (index * 17) % 23
                y: 0
                width: 8 + (index * 7) % 6
                height: 14 + (index * 13) % 26
                source: "../effects/ice/icicle-" + ("0" + ((index * 7) % 30)).slice(-2) + ".png"
                sourceSize.width: 48; sourceSize.height: 192
                opacity: 0.85
            }
        }
    }

    // severe weather: a glow around the edges (width, strength, colour and pulse are settings)
    property real warnWidth: 70          // px
    property real warnAlpha: 0.55        // 0..1 at the very edge
    property bool warnPulse: true
    property color warnColour: Qt.rgba(0.95, 0.12, 0.10, 1)
    Item {
        id: warnGlow
        anchors.fill: parent
        visible: sky.front && sky.warningOn && sky.severe
        readonly property color edge: Qt.rgba(sky.warnColour.r, sky.warnColour.g, sky.warnColour.b, sky.warnAlpha)
        readonly property color clear: Qt.rgba(sky.warnColour.r, sky.warnColour.g, sky.warnColour.b, 0)
        opacity: sky.warnPulse ? 0.6 + 0.25 * Math.sin(6.2832 * sky.beat / 5.2) : 0.85
        Rectangle {          // top
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: sky.warnWidth
            gradient: Gradient {
                GradientStop { position: 0; color: warnGlow.edge }
                GradientStop { position: 1; color: warnGlow.clear }
            }
        }
        Rectangle {          // bottom
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: sky.warnWidth
            gradient: Gradient {
                GradientStop { position: 0; color: warnGlow.clear }
                GradientStop { position: 1; color: warnGlow.edge }
            }
        }
        Rectangle {          // left
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            width: sky.warnWidth
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: warnGlow.edge }
                GradientStop { position: 1; color: warnGlow.clear }
            }
        }
        Rectangle {          // right
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
            width: sky.warnWidth
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: warnGlow.clear }
                GradientStop { position: 1; color: warnGlow.edge }
            }
        }
    }
}
