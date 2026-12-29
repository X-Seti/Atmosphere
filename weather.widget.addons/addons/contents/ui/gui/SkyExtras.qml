/*
 * X-Seti - Dec 2026 - Atmosphere: more sky - clouds and their shadows, the sun at its real
 * place, solar eclipses, planets, shooting stars, aurora, rainbows, steam, dew, heat shimmer,
 * fireworks and holiday touches.
 *
 * Everything comes from the widget's "sky" object (main.qml), passed in as `ex`:
 *   ex.sun {x, alt, az}, ex.planets [{name, x, alt, mag}], ex.meteors {rate, shower},
 *   ex.solarEclipse {cover, ratio, angle}, ex.aurora 0..1, ex.rainbow 0..1, ex.rainbowX,
 *   ex.steam / ex.dew / ex.heat 0..1, ex.events {fireworks, halloween, christmas, santa},
 *   ex.moon {x, alt}, ex.cloudiness, ex.windSpeed, ex.switches {cloudsOn, ...}
 * Screen positions use the same 180-degree view as the moon: east horizon on one side, west on
 * the other, the horizon 70% of the way down.
 */
import QtQuick

Item {
    id: sx

    property var ex: ({})
    property bool masterEnabled: false
    property bool isDaytime: true
    property real nightDepth: 0
    property bool wet: false              // raining or snowing now
    property real windAngle: 0
    property real windSpeed: 0
    property real cloudiness: 0
    property Item background: null       // the wallpaper (heat shimmer bends it)
    property bool onWallpaper: false      // drawn under the icons: clouds can be solid, shadows shown
    property real moonLight: 0

    readonly property var sw: ex && ex.switches ? ex.switches : ({})
    function on(name) { return sw[name] !== false }
    function num(name, def) { var v = sw[name]; return v === undefined || isNaN(Number(v)) ? def : Number(v) }
    readonly property var sun: ex && ex.sun ? ex.sun : ({ x: 0.5, alt: isDaytime ? 30 : -30, az: 180 })
    // screen position for a place in the sky (same mapping as the moon)
    function skyX(x) { return width * (0.04 + 0.92 * x) }
    // where the sky sits on the screen (settings: Sun and moon): horizon line and overhead point
    readonly property real horizonY: sw.skyHorizon !== undefined ? Number(sw.skyHorizon) : 0.70
    readonly property real zenithY: sw.skyTop !== undefined ? Number(sw.skyTop) : 0.08
    readonly property real sunScale: sw.sunScale !== undefined ? Number(sw.sunScale) : 1
    function skyY(alt) { return height * (horizonY - (horizonY - zenithY) * Math.sin(Math.max(-0.2, alt) * Math.PI / 180)) }
    readonly property real degPx: width / 180
    readonly property real windX: -Math.sin(windAngle * Math.PI / 180)
    // light: 1 full day .. 0 night (from the sun's height)
    readonly property real daylight: Math.max(0, Math.min(1, (sun.alt + 4) / 10))
    readonly property real dusk: Math.max(0, 1 - Math.abs(sun.alt - 1) / 7)        // sunrise / sunset colour

    visible: masterEnabled
    property real time: 0
    property real step: 0.08             // seconds since the last tick
    // Aurora, the rainbow, heat shimmer, steam and the Christmas lights share one slow clock (setting: once a
    // second), clouds have their own (set by the wind): each change redraws the whole desktop. Only rain, hail,
    // snow, leaves, petals, butterflies and bees move at full speed.
    Timer {
        interval: Math.max(40, sx.num("slowEvery", 1) * 1000)
        running: sx.visible && (shimmer.visible || aurora.visible || rainbow.visible || steam.count > 0
                                || (lights.needed && lights.shared && lights.moves))
        repeat: true
        onTriggered: {
            sx.step = interval / 1000
            sx.time = (sx.time + sx.step) % 36000              // wraps every 10 hours
            if (lights.needed && lights.shared) lights.step()
        }
    }
    Timer {
        // the stronger the wind, the faster they go and the more often they are redrawn: always about 2.5
        // pixels at a time, so slow clouds cost next to nothing and fast ones don't jump
        readonly property real pixels: (0.6 + sx.windSpeed * 0.35) * sx.num("cloudSpeed", 1)          // a second
        interval: Math.max(100, Math.min(8000, 2500 / Math.max(0.1, pixels)))
        running: sx.visible && clouds.visible
        repeat: true
        onTriggered: {
            // clouds drift with the wind; the faster layer is the lower, nearer one. The noise
            // repeats every 1.0, so wrapping keeps the numbers small (no precision jitter after days)
            var v = pixels / 3600 * interval / 1000 * (sx.windX >= 0 ? -1 : 1)
            function wrap(t) { return t - Math.floor(t) }
            clouds.d1 = Qt.point(wrap(clouds.d1.x + v), wrap(clouds.d1.y + v * 0.08))
            clouds.d2 = Qt.point(wrap(clouds.d2.x + v * 1.45), wrap(clouds.d2.y + v * 0.12))
        }
    }

    Image { id: cloudNoise; source: "../effects/sky/cloudnoise.png"; visible: false; smooth: true }
    ShaderEffectSource { id: cloudTex; sourceItem: cloudNoise; hideSource: true; wrapMode: ShaderEffectSource.Repeat; visible: false }

    // ---- heat shimmer: the wallpaper wavers low down on hot days (wallpaper only) ----
    ShaderEffectSource { id: wallTex; sourceItem: sx.background; hideSource: false; live: true; visible: false }
    ShaderEffect {
        id: shimmer
        anchors.fill: parent
        visible: sx.onWallpaper && sx.background !== null && sx.on("heatOn") && (sx.ex.heat || 0) > 0.01
        property variant source: wallTex
        property real time: sx.time
        property real amount: sx.ex.heat || 0
        property real band: 0.4
        fragmentShader: "../effects/sky/shimmer.frag.qsb"
    }

    // ---- solar eclipse: the daylight drains away as the moon covers the sun ----
    readonly property var eclipse: sx.on("eclipseOn") && ex && ex.solarEclipse && ex.solarEclipse.cover > 0 ? ex.solarEclipse : null
    Rectangle {
        anchors.fill: parent
        color: "#020410"
        opacity: sx.eclipse ? Math.pow(sx.eclipse.cover, 3) * (sx.onWallpaper ? 0.85 : 0.4) : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 3000 } }
    }

    // ---- cloud shadows passing over the wallpaper (sunny, broken cloud) ----
    ShaderEffect {
        anchors.fill: parent
        visible: clouds.visible && (clouds.shadowsOnly || (sx.onWallpaper && sx.on("cloudShadowsOn")))
                 && sx.sun.alt > 8 && sx.cloudiness > 12 && sx.cloudiness < 88
        property variant noiseTex: cloudTex
        property point drift1: Qt.point(clouds.d1.x + 0.06, clouds.d1.y + 0.035)
        property point drift2: Qt.point(clouds.d2.x + 0.06, clouds.d2.y + 0.035)
        property real cover: clouds.cover
        property real aspect: clouds.aspect
        property real shadow: 1
        property real strength: (clouds.shadowsOnly ? 0.22 : 0.14) * Math.min(1, (sx.sun.alt - 8) / 15)
        property color litColour: "black"
        property color shadeColour: "black"
        property point sunDir: Qt.point(0, 0)
        fragmentShader: "../effects/sky/clouds.frag.qsb"
    }

    // ---- aurora: when a geomagnetic storm reaches your latitude (NOAA's Kp index) ----
    ShaderEffect {
        id: aurora
        anchors.fill: parent
        visible: sx.on("auroraOn") && (sx.ex.aurora || 0) > 0.02 && sx.nightDepth > 0.5 && sx.cloudiness < 75 && !sx.wet
        opacity: Math.min(1, (sx.nightDepth - 0.5) * 3) * (1 - sx.cloudiness / 80)
        property variant noiseTex: cloudTex
        property real time: sx.time
        property real strength: (sx.ex.aurora || 0) * sx.num("auroraAmount", 1)
        property real aspect: width / Math.max(1, height)
        fragmentShader: "../effects/sky/aurora.frag.qsb"
    }

    // ---- planets: steady points of light (they don't twinkle) ----
    Repeater {
        model: sx.on("planetsOn") && sx.ex.planets ? sx.ex.planets : []
        Item {
            readonly property var p: modelData
            // how dark it must be: Venus shows in twilight, the others once it's darker
            readonly property real need: p.name === "venus" ? -2 : p.name === "jupiter" ? -4 : -6
            readonly property real size: Math.max(2.2, 4.8 - (p.mag + 4.5) * 0.55)
            visible: p.alt > 0.5 && sx.sun.alt < need + 3 && !sx.wet
            opacity: Math.min(1, (need + 3 - sx.sun.alt) / 3) * Math.min(1, p.alt / 3) * Math.max(0, 1 - sx.cloudiness / 60)
            x: sx.skyX(p.x)
            y: sx.skyY(p.alt)
            Rectangle {      // glow
                width: parent.size * 4.5; height: width; radius: width / 2
                x: -width / 2; y: -height / 2
                color: p.name === "mars" ? Qt.rgba(1, 0.55, 0.35, 0.12) : p.name === "saturn" ? Qt.rgba(1, 0.92, 0.7, 0.1)
                                          : Qt.rgba(1, 1, 0.92, 0.14)
            }
            Rectangle {
                width: parent.size; height: width; radius: width / 2
                x: -width / 2; y: -height / 2
                color: p.name === "mars" ? "#ffb38a" : p.name === "saturn" ? "#f3e2b0" : p.name === "jupiter" ? "#fff6e0" : "#ffffff"
            }
        }
    }

    // ---- shooting stars: a few an hour on any dark clear night, many more in a shower ----
    Item {
        id: meteors
        anchors.fill: parent
        visible: sx.on("meteorsOn") && sx.nightDepth > 0.6 && sx.cloudiness < 55 && !sx.wet
        readonly property real rate: sx.ex.meteors && Number(sx.ex.meteors.rate) > 0 ? Number(sx.ex.meteors.rate) * sx.num("meteorAmount", 1) : 6 * sx.num("meteorAmount", 1)   // per hour
        Timer {
            id: meteorTimer
            running: meteors.visible
            repeat: true
            interval: 1000
            onTriggered: {
                // one-second chances: rate per hour (moonlight drowns the faint ones)
                var p = meteors.rate / 3600 * (1 - 0.5 * sx.moonLight)
                if (Math.random() < p) meteors.launch()
            }
        }
        function launch() {
            var m = meteorComp.createObject(meteors, {
                "x0": meteors.width * (0.1 + Math.random() * 0.8), "y0": meteors.height * (0.05 + Math.random() * 0.45),
                "angle": 115 + Math.random() * 50 + (Math.random() < 0.5 ? 0 : 0), "len": 90 + Math.random() * 180,
                "fireball": Math.random() < 0.06 })
        }
        Component {
            id: meteorComp
            Item {
                id: met
                property real x0: 0
                property real y0: 0
                property real angle: 135
                property real len: 150
                property bool fireball: false
                property real t: 0
                x: x0 + Math.cos(angle * Math.PI / 180) * len * 1.8 * t
                y: y0 + Math.sin(angle * Math.PI / 180) * len * 1.8 * t
                Rectangle {
                    width: met.len * (0.35 + 0.65 * Math.min(1, met.t * 3)); height: met.fireball ? 3 : 1.6
                    x: -width; y: -height / 2
                    transformOrigin: Item.Right
                    rotation: met.angle
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0) }
                        GradientStop { position: 1.0; color: met.fireball ? Qt.rgba(0.75, 1, 0.8, 1) : Qt.rgba(1, 1, 1, 0.95) }
                    }
                    opacity: 1 - Math.max(0, met.t - 0.6) / 0.4
                }
                NumberAnimation on t { from: 0; to: 1; duration: met.fireball ? 1500 : 450 + Math.random() * 500
                                       onFinished: met.destroy() }
            }
        }
    }

    // ---- the sun: a soft glow where it really is (and its disc in an eclipse) ----
    ShaderEffect {
        id: sunGlow
        width: 520 * sx.sunScale; height: width
        x: sx.skyX(sx.sun.x) - width / 2
        y: sx.skyY(sx.sun.alt) - height / 2
        visible: sx.on("sunOn") && sx.sun.alt > -3 && !sx.wet && sx.cloudiness < 90
        opacity: Math.min(1, (sx.sun.alt + 3) / 6) * (1 - sx.cloudiness / 100) * (sx.eclipse ? 1 - sx.eclipse.cover * 0.9 : 1)
                 * (sx.sw.sunGlow !== undefined ? Number(sx.sw.sunGlow) : 1)
        // white at midday, golden as it gets low
        property color tint: Qt.rgba(1, (246 - 70 * sx.dusk) / 255, (220 - 130 * sx.dusk) / 255, 1)
        property real core: 0.11
        property real coreI: 0.55
        property real haloI: 0.42
        property real haloK: 3.4
        property real ring: 0
        property real ringR: 0.5
        fragmentShader: "../effects/sky/glow.frag.qsb"
    }
    // the eclipse itself: the sun's disc with the moon across it (and the corona when total)
    Item {
        visible: !!sx.eclipse && sx.sun.alt > -1
        x: sx.skyX(sx.sun.x)
        y: sx.skyY(sx.sun.alt)
        readonly property real rad: 30 * sx.sunScale
        Rectangle {      // corona, when (nearly) total
            width: parent.rad * 5; height: width; radius: width / 2
            x: -width / 2; y: -height / 2
            opacity: sx.eclipse ? Math.max(0, (sx.eclipse.cover - 0.93) / 0.07) : 0
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.38; color: Qt.rgba(0.9, 0.95, 1, 0.0) }
                GradientStop { position: 0.42; color: Qt.rgba(0.95, 0.97, 1, 0.55) }
                GradientStop { position: 1.0; color: Qt.rgba(0.9, 0.95, 1, 0) }
            }
        }
        Rectangle {
            width: parent.rad * 2; height: width; radius: width / 2
            x: -width / 2; y: -height / 2
            color: "#fffbea"
        }
        Rectangle {      // the moon, dark, offset towards where it really is
            readonly property real off: sx.eclipse ? sx.eclipse.sep / 0.2666 * parent.rad : 0
            readonly property real a: sx.eclipse ? sx.eclipse.angle * Math.PI / 180 : 0
            width: parent.rad * 2 * (sx.eclipse ? sx.eclipse.ratio : 1); height: width; radius: width / 2
            x: Math.sin(a) * off - width / 2
            y: -Math.cos(a) * off - height / 2
            color: "#0a0c14"
        }
    }

    // ---- a rainbow opposite the sun, after (or in light) rain with the sun low ----
    // drawn per pixel from the angle to the point opposite the sun (effects/sky/rainbow.frag):
    // soft spectral bands, the secondary bow, supernumerary bands, the bright sky inside and the
    // dark band between the bows; patchy along the arc; width from the settings
    ShaderEffect {
        id: rainbow
        anchors.fill: parent
        visible: sx.on("rainbowOn") && (sx.ex.rainbow || 0) > 0.02
        opacity: Math.min(1, (sx.ex.rainbow || 0) * 1.1)
        Behavior on opacity { NumberAnimation { duration: 8000 } }
        property size size: Qt.size(width, height)
        // where: opposite the sun (real), or a fixed place from the settings (across, and how far
        // down the screen the bow's centre is - below the bottom edge gives a low, flat arc)
        readonly property bool fixedPlace: sx.sw.rainbowFixed === true
        property point centre: fixedPlace
            ? Qt.point(sx.width * (sx.sw.rainbowAcross !== undefined ? Number(sx.sw.rainbowAcross) : 0.5),
                       sx.height * (sx.sw.rainbowHeight !== undefined ? Number(sx.sw.rainbowHeight) : 0.9))
            : Qt.point(sx.skyX(sx.ex.rainbowX !== undefined ? sx.ex.rainbowX : 0.8),
                       sx.height * sx.horizonY + sx.sun.alt * sx.degPx)
        // size: how big the whole bow is on the screen (100%: a real rainbow's size)
        property real degPx: sx.degPx * (sx.sw.rainbowSize !== undefined ? Number(sx.sw.rainbowSize) : 1)
        property real bandScale: sx.sw.rainbowWidth !== undefined ? Number(sx.sw.rainbowWidth) : 1
        property real strength: sx.onWallpaper ? 0.85 : 0.6
        property real fadeFrom: Math.min(sx.height * 0.55, centre.y)
        property real time: sx.time
        property variant noiseTex: cloudTex
        fragmentShader: "../effects/sky/rainbow.frag.qsb"
    }

    // ---- clouds: as much sky covered as the forecast says, drifting with the wind ----
    ShaderEffect {
        id: clouds
        anchors.fill: parent
        visible: sx.on("cloudsOn") && sx.cloudiness > 4
        // settings: only the shadows drift over the wallpaper (the clouds keep moving, unseen),
        // and inverted - dark clouds for bright wallpapers
        readonly property bool shadowsOnly: sx.sw.cloudShadowsOnly === true
        readonly property bool inverted: sx.sw.cloudInvert === true
        opacity: shadowsOnly ? 0 : 1
        property variant noiseTex: cloudTex
        property point d1: Qt.point(0.13, 0.37)
        property point d2: Qt.point(0.71, 0.05)
        property point drift1: d1
        property point drift2: d2
        property real cover: Math.min(0.97, sx.cloudiness / 100 * 0.9 + 0.04)
        Behavior on cover { NumberAnimation { duration: 20000 } }
        property real aspect: width / Math.max(1, height)
        property real shadow: 0
        // over windows (no Atmosphere wallpaper) only wisps, so you can still see your work
        readonly property real density: { var d = sx.sw.cloudDensity !== undefined ? Number(sx.sw.cloudDensity) : 0.85; return d > 1 ? d / 100 : d }   // 0..1 (a percentage is accepted too)
        readonly property string colourMode: sx.sw.cloudColour || "natural"
        property real strength: (sx.onWallpaper ? density : Math.min(density, 0.28)) * (sx.wet ? 0.7 : 1)
                                * (0.55 + 0.45 * sx.daylight)          // fainter at night, not a black sheet
        // lit by the sun (golden-pink near sunrise and sunset), by the moon, or dark at night - or a
        // fixed colour from the settings (white, grey, storm)
        readonly property real day: sx.daylight
        function mixc(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t] }
        readonly property var litRGB: {
            if (colourMode === "white") return [0.97, 0.97, 0.98]
            if (colourMode === "grey") return [0.68, 0.70, 0.74]
            if (colourMode === "storm") return [0.38, 0.40, 0.45]
            var night = [0.16 + 0.12 * sx.moonLight, 0.17 + 0.12 * sx.moonLight, 0.22 + 0.12 * sx.moonLight]
            var c = mixc(night, [0.97, 0.97, 0.98], day)
            return mixc(c, [1.0, 0.80, 0.66], sx.dusk * 0.65)
        }
        readonly property var shadeRGB: {
            if (colourMode === "white") return [0.80, 0.82, 0.86]
            if (colourMode === "grey") return [0.42, 0.44, 0.48]
            if (colourMode === "storm") return [0.14, 0.15, 0.18]
            var c = mixc([0.06, 0.06, 0.09], [0.60, 0.62, 0.68], day)
            return mixc(c, [0.62, 0.50, 0.58], sx.dusk * 0.6)
        }
        // inverted: light becomes dark (tops dark, undersides lighter) so they show on a bright wallpaper;
        // colours that are already dark (natural clouds at night) stay as they are, never turn light
        function invc(c) { return (c[0] + c[1] + c[2]) / 3 > 0.5 ? [1 - c[0] * 0.85, 1 - c[1] * 0.85, 1 - c[2] * 0.85] : c }
        readonly property var litUse: inverted ? invc(litRGB) : litRGB
        readonly property var shadeUse: inverted ? invc(shadeRGB) : shadeRGB
        property color litColour: Qt.rgba(litUse[0], litUse[1], litUse[2], 1)
        property color shadeColour: Qt.rgba(shadeUse[0], shadeUse[1], shadeUse[2], 1)
        property point sunDir: Qt.point(sx.sun.x - 0.5, 0.3)
        fragmentShader: "../effects/sky/clouds.frag.qsb"
    }

    // ---- steam rising off wet ground when the sun comes out after rain ----
    // 12 wisps, each picking one of 30 plumes (effects/sky/wisp-00..29.png) and a new place, size,
    // flip and lean every time it rises; they drift with the wind, spread and fade as they go up
    Repeater {
        id: steam
        model: sx.visible && sx.on("steamOn") && (sx.ex.steam || 0) > 0.02 ? 12 : 0
        Image {
            id: wisp
            property int kind: 0
            property real px: 0
            property real scale0: 1
            property real lean: 0
            property real t: 0
            property int dur: 10000
            function reseed() {
                kind = Math.floor(Math.random() * 30)
                px = Math.random()
                scale0 = 0.7 + Math.random() * 0.8
                lean = (Math.random() - 0.5) * 16
                dur = 8000 + Math.random() * 9000
            }
            source: "../effects/sky/wisp-" + ("0" + kind).slice(-2) + ".png"
            width: 175 * scale0 * (1 + 0.5 * t)
            height: width * 1.5
            mirror: index % 2 === 1
            rotation: lean + sx.windX * 10 * t
            x: sx.width * px - width / 2 + sx.windX * t * 120
            y: sx.height - height * 0.75 - t * sx.height * 0.28
            opacity: Math.min(1, (sx.ex.steam || 0) * 0.95 * sx.num("steamAmount", 1)) * Math.sin(Math.PI * Math.min(1, t * 1.15))
            // moved by the shared clock above: an endless animation would redraw the desktop 60 times a second
            property real wait: index * 0.9
            Connections {
                target: sx
                function onTimeChanged() {
                    if (wisp.wait > 0) { wisp.wait -= sx.step; return }
                    wisp.t += sx.step * 1000 / wisp.dur
                    if (wisp.t >= 1) { wisp.t = 0; wisp.wait = index * 0.9; wisp.reseed() }
                }
            }
            Component.onCompleted: reseed()
        }
    }

    // ---- morning dew: tiny droplets on the glass after a clear, damp night ----
    Image {
        anchors.fill: parent
        visible: sx.on("dewOn") && (sx.ex.dew || 0) > 0.02
        source: "../effects/rain/mist.png"
        fillMode: Image.Tile
        opacity: (sx.ex.dew || 0) * 0.42
        Behavior on opacity { NumberAnimation { duration: 20000 } }
    }

    // ---- fireworks: Bonfire Night, New Year, the 4th of July, Canada Day ----
    Canvas {
        id: fireworks
        anchors.fill: parent
        readonly property real busy: sx.ex.events ? (sx.ex.events.fireworks || 0) : 0
        visible: sx.on("fireworksOn") && busy > 0 && sx.nightDepth > 0.3
        property var rockets: []
        property var sparks: []
        readonly property var colours: ["255,214,90", "255,80,70", "90,255,140", "110,160,255", "255,255,255",
                                        "220,110,255", "255,150,40", "120,255,255"]
        onVisibleChanged: if (!visible) { rockets = []; sparks = [] }
        Timer {
            interval: 100                                            // 10 times a second, three steps at a time
            running: fireworks.visible
            repeat: true
            onTriggered: { for (var i = 0; i < 3; i++) fireworks.step(); fireworks.requestPaint() }
        }
        function step() {
            var W = width, H = height
            if (Math.random() < 0.012 + busy * 0.07)                 // launch: a few a minute .. a barrage
                rockets.push({ x: W * (0.12 + Math.random() * 0.76), y: H + 5, vx: (Math.random() - 0.5) * 1.2,
                               vy: -(7.5 + Math.random() * 4.5), fuse: H * (0.12 + Math.random() * 0.33) })
            var keep = []
            for (var i = 0; i < rockets.length; i++) {
                var r = rockets[i]
                r.x += r.vx; r.y += r.vy; r.vy += 0.09
                if (r.y < r.fuse || r.vy > -1.2) burst(r.x, r.y)
                else keep.push(r)
            }
            rockets = keep
            var alive = []
            for (i = 0; i < sparks.length; i++) {
                var s = sparks[i]
                s.vx *= s.drag; s.vy = s.vy * s.drag + s.g
                s.x += s.vx; s.y += s.vy; s.life -= 1
                if (s.life > 0) alive.push(s)
            }
            sparks = alive
        }
        function burst(x, y) {
            var kind = Math.random(), col = colours[Math.floor(Math.random() * colours.length)]
            var col2 = Math.random() < 0.35 ? colours[Math.floor(Math.random() * colours.length)] : col
            var n = 70 + Math.floor(Math.random() * 70), speed = 3.2 + Math.random() * 3.2
            var willow = kind < 0.2, crackle = kind > 0.85
            for (var i = 0; i < n; i++) {
                var a = Math.random() * Math.PI * 2, v = speed * (0.75 + Math.random() * 0.35)
                sparks.push({ x: x, y: y, vx: Math.cos(a) * v, vy: Math.sin(a) * v,
                              col: willow ? "255,200,90" : (i % 2 ? col : col2),
                              g: willow ? 0.045 : 0.035, drag: willow ? 0.975 : 0.965,
                              life: (willow ? 75 : 45) + Math.random() * 25, max: willow ? 100 : 70, crackle: crackle })
            }
        }
        onPaint: {
            var ctx = getContext("2d")
            // fade the last frame a little: the sparks leave trails
            ctx.globalCompositeOperation = "destination-out"
            ctx.fillStyle = "rgba(0,0,0,0.2)"
            ctx.fillRect(0, 0, width, height)
            ctx.globalCompositeOperation = "source-over"
            for (var i = 0; i < rockets.length; i++) {
                ctx.fillStyle = "rgba(255,220,160,0.9)"
                ctx.fillRect(rockets[i].x - 1, rockets[i].y - 1, 2, 4)
            }
            for (i = 0; i < sparks.length; i++) {
                var s = sparks[i], a = Math.min(1, s.life / s.max * 1.6)
                if (s.crackle && Math.random() < 0.3) a *= 2
                ctx.fillStyle = "rgba(" + s.col + "," + Math.min(1, a) + ")"
                ctx.fillRect(s.x - 1.6, s.y - 1.6, 3.2, 3.2)
            }
        }
    }

    // ---- holiday touches ----
    // Halloween evening: an orange and violet glow low down (the bats come from the living things)
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 0.3
        visible: !!(sx.on("holidayOn") && sx.ex.events && sx.ex.events.halloween === true)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.5, 0.2, 0.6, 0) }
            GradientStop { position: 0.6; color: Qt.rgba(0.7, 0.3, 0.6, 0.06) }
            GradientStop { position: 1.0; color: Qt.rgba(1.0, 0.5, 0.1, 0.16) }
        }
    }
    // Christmas: lights along the top (ChristmasLights.qml); on Christmas Eve night a sleigh crosses the sky
    ChristmasLights {
        id: lights
        // along the top of the screen, or hanging from under the panel when that's at the top;
        // the whole screen wide, or only as wide as the panel (setting)
        readonly property bool here: sx.ex.panelScreen !== undefined && sx.ex.panelScreen === Screen.name
        readonly property bool fit: sx.sw.lightsPanelWidth === true && here && sx.ex.panelWidth > 100
        x: fit ? sx.ex.panelX : 0
        width: fit ? Math.min(sx.width - x, sx.ex.panelWidth) : sx.width
        y: sx.ex.topPanel > 0 && sx.ex.topPanelScreen === Screen.name ? sx.ex.topPanel : 0
        height: 100
        visible: !!(sx.on("holidayOn") && sx.on("holidayString") && holidayShapes.decor)
        own: holidayShapes.decor ? holidayShapes.decor.string : null
        sw: sx.sw
        nightDepth: sx.nightDepth
        slowEvery: sx.num("slowEvery", 1)
        alsoUsed: holidayShapes.visible && holidayShapes.hanging && (holidayShapes.lit || holidayShapes.coloursMove)
        coloursMove: holidayShapes.coloursMove
    }
    // Seasonal Holidays: lit-up shapes on strings, and a few drifting down now and then
    HolidayShapes {
        id: holidayShapes
        anchors.fill: parent
        visible: !!(sx.on("holidayOn") && decor)
        // compared as text: the weather is read again every 2 seconds, and the same shapes shouldn't be made anew
        readonly property string decorText: JSON.stringify((sx.ex.events && sx.ex.events.decor) || null)
        decor: JSON.parse(decorText)
        sw: sx.sw
        lamps: lights
        nightDepth: sx.nightDepth
        startX: lights.x; span: lights.width; startY: lights.y
        below: lights.visible
        belowBig: lights.big
        testing: sx.sw.testing === true
    }
    Canvas {
        id: sleigh
        width: 230; height: 70
        visible: !!(sx.on("holidayOn") && sx.ex.events && sx.ex.events.santa === true && sx.nightDepth > 0.4)
        property real t: -1
        // across the moon if it's up, else high in the sky
        readonly property real yLine: sx.ex.moon && sx.ex.moon.alt > 5 ? sx.skyY(sx.ex.moon.alt) - 30 : sx.height * 0.2
        x: -width + (sx.width + width * 2) * t
        y: yLine - Math.sin(Math.PI * t) * 30
        Timer {
            interval: 600000; running: sleigh.visible; repeat: true; triggeredOnStart: true
            onTriggered: { sleigh.t = 0; flight.restart() }
        }
        NumberAnimation on t { id: flight; from: 0; to: 1; duration: 14000; running: false }
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.fillStyle = "rgba(10,12,20,0.92)"
            ctx.strokeStyle = "rgba(10,12,20,0.92)"
            ctx.lineWidth = 2
            // the sleigh and its rider
            ctx.beginPath()
            ctx.moveTo(8, 44); ctx.lineTo(60, 44); ctx.quadraticCurveTo(70, 44, 66, 34)
            ctx.lineTo(60, 28); ctx.lineTo(20, 28); ctx.lineTo(14, 36); ctx.closePath(); ctx.fill()
            ctx.beginPath(); ctx.moveTo(4, 50); ctx.quadraticCurveTo(40, 54, 68, 48); ctx.stroke()      // runner
            ctx.beginPath(); ctx.arc(38, 20, 8, 0, Math.PI * 2); ctx.fill()                             // rider
            ctx.beginPath(); ctx.arc(24, 24, 7, 0, Math.PI * 2); ctx.fill()                             // sack
            // the reins and three reindeer pulling ahead
            ctx.beginPath(); ctx.moveTo(62, 32); ctx.lineTo(210, 30); ctx.stroke()
            for (var i = 0; i < 3; i++) {
                var rx = 100 + i * 42
                ctx.beginPath(); ctx.ellipse(rx, 30, 26, 10); ctx.fill()                               // body
                ctx.beginPath(); ctx.moveTo(rx + 22, 32); ctx.lineTo(rx + 30, 22); ctx.lineTo(rx + 34, 22); ctx.lineTo(rx + 27, 34); ctx.fill()
                ctx.beginPath(); ctx.moveTo(rx + 31, 21); ctx.lineTo(rx + 28, 12); ctx.moveTo(rx + 31, 21); ctx.lineTo(rx + 36, 13)
                ctx.moveTo(rx + 29, 15); ctx.lineTo(rx + 25, 13); ctx.stroke()                         // antlers
                ctx.beginPath(); ctx.moveTo(rx + 4, 38); ctx.lineTo(rx - 2, 50); ctx.moveTo(rx + 12, 38); ctx.lineTo(rx + 18, 50)
                ctx.moveTo(rx + 20, 37); ctx.lineTo(rx + 26, 47); ctx.stroke()                         // legs, galloping
            }
        }
        Component.onCompleted: requestPaint()
    }
}
