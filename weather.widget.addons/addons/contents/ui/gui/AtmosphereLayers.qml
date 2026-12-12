/*
 * X-Seti - Dec 2026 - Atmosphere: all the weather effects, as one Item
 *
 * Used two ways:
 *   - by DesktopAtmosphere.qml, the widget's full-screen overlay window
 *   - by the Atmosphere wallpaper plugin, which also sets `background` to the wallpaper image.
 *     With a background, wet-glass rain becomes rain on glass: each drop is a lens showing the
 *     wallpaper upside down, the glass frosts (the wallpaper blurred) and running drops wipe
 *     clear channels through the frost and condensation.
 *
 * Keep the copy in the wallpaper package in step: install-addon.sh / update.sh copy this file
 * there (wallpaper/contents/ui/AtmosphereLayers.qml).
 */
import QtQuick
import QtQuick.Effects

Item {
    id: atmosphere

    // ---- Weather in ----
    property bool masterEnabled: false
    property bool particlesEnabled: true
    property bool glassMode: false   // wet glass pane vs streak rain
    property bool isRaining: false
    property bool isSnowing: false
    property bool isClearSky: false
    property bool isDaytime: true
    property real nightDepth: 0      // 0 day .. 1 around midnight
    property real rainIntensity: 0.5
    property real windAngle: 0
    property real windSpeed: 0
    property real cloudiness: 0

    // ---- Rain on glass (wallpaper plugin only) ----
    property var extra: ({})          // the widget's whole sky object (sun, planets, events, ...)
    property bool onWallpaper: false   // drawn on the wallpaper (under icons): night can go darker
    property Item background: null   // the wallpaper image item, drawn underneath by the caller
    property real frost: 0.85        // 0..1 how strongly the glass frosts while it rains
    property real dropBrightness: 0  // -1..1, the drops only (lens, rim, glint)
    property real dropContrast: 0    // -1..1

    // ---- sky, air and seasons (SkyLayers.qml) ----
    property real temperature: 10    // degrees C
    property bool fog: false
    property bool thunder: false
    property bool severe: false
    property bool rainSoon: false
    property real dayProgress: -1    // 0 sunrise .. 1 sunset, -1 at night
    property real nightProgress: -1  // 0 sunset .. 1 sunrise, -1 by day
    property real sunGlow: 0         // 0..1 around sunrise / sunset
    property real moonPhase: 0
    property string season: "winter"
    property real frostSpeed: 1      // test mode speeds frost up
    property var switches: ({})      // fogOn, frostOn, lightningOn, sunOn, skyTintOn, seasonOn, moonOn, warningOn, rainSoonOn
    function sw(name) { return switches[name] !== false }
    // a number from the settings (strengths and amounts, 1 = normal)
    function num(name, def) { var v = switches[name]; return v === undefined || isNaN(Number(v)) ? def : Number(v) }
    readonly property real previewDensity: num("previewDensity", 1)      // Test preview "Preview amount" (1 otherwise)
    readonly property real quality: num("quality", 1)                    // Effects quality: 0.4 Low .. 1.5 Ultra
    // Style: realistic, or doodle (also the lite mode) - simple drawn doodles instead of all of this
    readonly property bool doodle: switches.style === "doodle"
    // one frame clock for the falling rain and snow: 60 fps on High/Ultra, 40 on Medium, 30 on Low;
    // each step moves things frameStep times as far, so the speed stays the same
    readonly property int frameMs: quality <= 0.45 ? 33 : quality <= 0.75 ? 25 : 16
    readonly property real frameStep: frameMs / 16

    // ---- depth (settings, off by default): each falling thing gets a distance d, 0 far .. 1 near.
    // Near ones are bigger and move faster (parallax), far ones smaller, slower and fainter, and the
    // near ones are drawn in front. depthAmt 0 = off (everything at the middle distance, as before).
    readonly property real depthAmt: switches.depthOn === true ? Math.max(0, Math.min(1, num("depthAmount", 0.7))) : 0
    function depthPick() { return depthAmt > 0 ? Math.random() : 0.5 }
    // on a curve (equal steps in, equal steps out): at full strength the nearest are ~2.5x their
    // normal size and the furthest ~0.4x; the middle distance stays as before
    function dScale(d) { return Math.pow(6, depthAmt * (d - 0.5)) }
    function dFade(d) { return 1 - depthAmt * 0.55 * (1 - d) }            // far: up to half as bright

    // ---- music (Global Player): 0..1, smoothed ----
    property real musicLevel: 0
    Behavior on musicLevel { NumberAnimation { duration: 90 } }
    readonly property real pulse: 1 + 0.07 * musicLevel
    readonly property bool lensMode: background !== null

    // Internal
    property real nightDimOpacity: 0
    property real sunGlowOpacity: 0
    property real windEffect: Math.min(1.0, windSpeed / 15.0)

    visible: masterEnabled

    // ---- Night dimming ----
    Rectangle {
        id: nightDim
        anchors.fill: parent
        color: "#01030a"
        opacity: atmosphere.nightDimOpacity
        visible: opacity > 0.01
    }

    // ---- Sunshine (warm sky wash + soft rays when clear + day) ----
    Item {
        id: sunLayer
        anchors.fill: parent
        visible: !atmosphere.doodle && atmosphere.isDaytime && atmosphere.isClearSky && atmosphere.sunGlowOpacity > 0.01
        opacity: atmosphere.sunGlowOpacity * (1.0 - atmosphere.cloudiness / 150.0)

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1.0, 0.92, 0.55, 0.22) }
                GradientStop { position: 0.35; color: Qt.rgba(1.0, 0.85, 0.4, 0.08) }
                GradientStop { position: 1.0; color: Qt.rgba(1.0, 0.9, 0.6, 0.0) }
            }
        }

    }

    SkyLayers {
        anchors.fill: parent
        part: "back"
        masterEnabled: atmosphere.masterEnabled && !atmosphere.doodle
        previewDensity: atmosphere.previewDensity
        quality: atmosphere.quality
        leavesAmount: atmosphere.num("leavesAmount", 1) * atmosphere.quality
        petalsAmount: atmosphere.num("petalsAmount", 1) * atmosphere.quality
        leafSize: atmosphere.num("leafSize", 1)
        sunRays: atmosphere.num("sunRays", 1)
        moonHalo: atmosphere.num("moonHalo", 1)
        fogDensity: atmosphere.num("fogDensity", 1)
        depthAmt: atmosphere.depthAmt
        fast: atmosphere.switches.fast === true
        leafSet: atmosphere.switches.leafSet || "uk"
        fireflyCount: atmosphere.switches.fireflies !== undefined ? Number(atmosphere.switches.fireflies) : 30
        moonPos: atmosphere.switches.moon || null
        sunX: atmosphere.extra && atmosphere.extra.sun ? atmosphere.extra.sun.x : -1
        sunAlt: atmosphere.extra && atmosphere.extra.sun ? atmosphere.extra.sun.alt : -90
        horizonY: atmosphere.extra && atmosphere.extra.switches && atmosphere.extra.switches.skyHorizon !== undefined ? atmosphere.extra.switches.skyHorizon : 0.70
        zenithY: atmosphere.extra && atmosphere.extra.switches && atmosphere.extra.switches.skyTop !== undefined ? atmosphere.extra.switches.skyTop : 0.08
        moonScale: atmosphere.extra && atmosphere.extra.switches && atmosphere.extra.switches.moonScale !== undefined ? atmosphere.extra.switches.moonScale : 1
        lunar: atmosphere.extra && atmosphere.extra.lunarEclipse && atmosphere.sw("eclipseOn") ? atmosphere.extra.lunarEclipse : null
        particlesEnabled: atmosphere.particlesEnabled
        isRaining: atmosphere.isRaining
        isSnowing: atmosphere.isSnowing
        isClearSky: atmosphere.isClearSky
        isDaytime: atmosphere.isDaytime
        nightDepth: atmosphere.nightDepth
        cloudiness: atmosphere.cloudiness
        windAngle: atmosphere.windAngle
        windSpeed: atmosphere.windSpeed
        temperature: atmosphere.temperature
        fog: atmosphere.fog
        rainSoon: atmosphere.rainSoon
        dayProgress: atmosphere.dayProgress
        nightProgress: atmosphere.nightProgress
        sunGlow: atmosphere.sunGlow
        moonPhase: atmosphere.moonPhase
        season: atmosphere.season
        fogOn: atmosphere.sw("fogOn")
        sunOn: atmosphere.sw("sunOn")
        skyTintOn: atmosphere.sw("skyTintOn")
        seasonOn: atmosphere.sw("seasonOn")
        moonOn: atmosphere.sw("moonOn")
        rainSoonOn: atmosphere.sw("rainSoonOn")
    }

    // clouds and their shadows, the real sun, eclipses, planets, meteors, aurora, rainbows,
    // steam, dew, heat shimmer, fireworks, holiday touches
    SkyExtras {
        anchors.fill: parent
        ex: atmosphere.extra || ({})
        masterEnabled: atmosphere.masterEnabled && !atmosphere.doodle
        isDaytime: atmosphere.isDaytime
        nightDepth: atmosphere.nightDepth
        wet: atmosphere.isRaining || atmosphere.isSnowing
        windAngle: atmosphere.windAngle
        windSpeed: atmosphere.windSpeed
        cloudiness: atmosphere.cloudiness
        background: atmosphere.background
        onWallpaper: atmosphere.onWallpaper
        moonLight: Number((atmosphere.switches || {}).moonLight) || 0
    }

    // birds, a winter murmuration, swifts, bats, butterflies and bees
    LifeLayer {
        anchors.fill: parent
        ex: atmosphere.extra || ({})
        masterEnabled: atmosphere.masterEnabled && atmosphere.particlesEnabled && !atmosphere.doodle
        nightDepth: atmosphere.nightDepth
        windAngle: atmosphere.windAngle
        windSpeed: atmosphere.windSpeed
    }

    // ---- Wind: what it carries - dust, seed fluff, twigs, grass, bits of leaf; whole leaves
    //      in autumn and petals in spring - tumbling across in a breeze (no rain or snow) ----
    Item {
        id: windLayer
        anchors.fill: parent
        visible: !atmosphere.doodle && atmosphere.particlesEnabled && atmosphere.windEffect > 0.33 && atmosphere.sw("windGustsOn")
                 && !atmosphere.isRaining && !atmosphere.isSnowing
        opacity: 1 - 0.6 * atmosphere.nightDepth
        property int maxBits: Math.round((5 + atmosphere.windEffect * 22) * atmosphere.previewDensity * atmosphere.quality * atmosphere.num("windBitsAmount", 1))
        readonly property real dir: -Math.sin(atmosphere.windAngle * Math.PI / 180) >= 0 ? 1 : -1   // from the west: to the right
        property real gust: 1                                        // the wind comes and goes

        ListModel { id: windModel }

        function spawn(anywhere) {
            // which bit: seed fluff and dust most often (they show best), then twigs, grass, leaf bits
            var pick = [8, 9, 10, 11, 12, 13, 8, 10, 12, 0, 1, 2, 3, 4, 5, 6, 7, 14, 15, 16, 17, 18, 19,
                        20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 9, 11, 13]
            var season = atmosphere.season, r = Math.random(), kind = "bit", v = pick[Math.floor(Math.random() * pick.length)]
            if (season === "autumn" && r < 0.5) { kind = "leaf"; v = Math.floor(Math.random() * 30) }
            else if (season === "spring" && r < 0.3) { kind = "petal"; v = Math.floor(Math.random() * 30) }
            // sizes: dust specks small, puffs big, the rest in between
            var sz = kind === "leaf" ? 16 + Math.random() * 16 : kind === "petal" ? 12 + Math.random() * 10
                   : v < 4 ? 10 + Math.random() * 8 : v < 8 ? 34 + Math.random() * 30 : 22 + Math.random() * 20
            var dz = atmosphere.depthPick()
            sz *= atmosphere.dScale(dz)
            windModel.append({
                "kind": kind, "v": v, "sz": sz, "dz": dz,
                "px": anywhere ? Math.random() * atmosphere.width : (windLayer.dir > 0 ? -sz : atmosphere.width + sz),
                "py": Math.random() * atmosphere.height,
                "vx": (2.5 + Math.random() * 4) * (0.6 + atmosphere.windEffect) * atmosphere.dScale(dz),
                "ph": Math.random() * 6.28, "rot": Math.random() * 360,
                "spin": (Math.random() - 0.5) * (v < 8 && kind === "bit" ? 1 : 9),
                "op": (v >= 4 && v < 8 && kind === "bit" ? 0.5 : 0.85) * atmosphere.dFade(dz)
            })
        }
        onVisibleChanged: if (!visible) windModel.clear()

        Timer {
            interval: 33
            running: windLayer.visible
            repeat: true
            onTriggered: {
                var W = atmosphere.width, H = atmosphere.height, d = windLayer.dir
                windLayer.gust = 0.75 + 0.5 * Math.abs(Math.sin(Date.now() / 2300)) * Math.abs(Math.sin(Date.now() / 900))
                if (windModel.count < windLayer.maxBits && Math.random() < 0.25) windLayer.spawn(windModel.count < 3)
                for (var i = windModel.count - 1; i >= 0; i--) {
                    var b = windModel.get(i)
                    var ph = b.ph + 0.06
                    var x = b.px + d * b.vx * windLayer.gust
                    var y = b.py + Math.sin(ph) * 1.4 + (b.kind === "bit" && b.v < 8 ? -0.1 : 0.25)   // dust rises, the rest settles
                    if (x < -80 || x > W + 80 || y > H + 40 || y < -60) { windModel.remove(i); continue }
                    windModel.setProperty(i, "px", x)
                    windModel.setProperty(i, "py", y)
                    windModel.setProperty(i, "ph", ph)
                    windModel.setProperty(i, "rot", b.rot + b.spin * windLayer.gust)
                }
            }
        }

        Repeater {
            model: windModel
            Image {
                x: px - sz / 2
                y: py - sz / 2
                z: dz
                width: sz
                height: sz
                source: kind === "leaf" ? "../effects/sky/leaves/" + (atmosphere.switches.leafSet || "uk") + "/leaf-" + (v < 10 ? "0" : "") + v + ".png"
                      : kind === "petal" ? "../effects/sky/petals/petal-" + (v < 10 ? "0" : "") + v + ".png"
                      : "../effects/sky/debris/bit-" + (v < 10 ? "0" : "") + v + ".png"
                sourceSize.width: kind === "bit" ? 64 : 128
                sourceSize.height: kind === "bit" ? 64 : 128
                smooth: true
                mipmap: true
                rotation: rot
                // tumbling: turns edge-on now and then (not the dust)
                transform: Scale {
                    origin.x: sz / 2; origin.y: sz / 2
                    xScale: kind === "bit" && v < 8 ? 1 : Math.max(0.15, Math.abs(Math.cos(ph * 0.7)))
                }
                opacity: op
            }
        }
    }

    // ---- Hail: white pellets falling hard, bouncing off the bottom of the screen ----
    Item {
        id: hailLayer
        anchors.fill: parent
        visible: !atmosphere.doodle && atmosphere.particlesEnabled && atmosphere.isRaining && !!(atmosphere.extra && atmosphere.extra.hail)
                 && atmosphere.sw("precipOn")
        ListModel { id: hailModel }
        onVisibleChanged: if (!visible) hailModel.clear()
        Timer {
            interval: 33
            running: hailLayer.visible
            repeat: true
            onTriggered: {
                var W = atmosphere.width, H = atmosphere.height
                var d = atmosphere.previewDensity * atmosphere.quality * atmosphere.num("hailAmount", 1)
                for (var k = 0; k < 3 * d && hailModel.count < 150 * d; k++)
                    hailModel.append({ "px": Math.random() * W, "py": -10 - Math.random() * 60, "vx": rainLayer.fallX * 0.6,
                                       "vy": 15 + Math.random() * 8, "sz": 3 + Math.pow(Math.random(), 2) * 6, "hops": 0, "a": 0.95 })
                for (var i = hailModel.count - 1; i >= 0; i--) {
                    var h = hailModel.get(i)
                    var y = h.py + h.vy, vy = h.vy + 0.9, x = h.px + h.vx, hops = h.hops, a = h.a
                    if (y > H - h.sz && vy > 0) {                     // bounce, a little lower each time
                        y = H - h.sz; vy = -vy * (0.3 + Math.random() * 0.15); hops++
                        hailModel.setProperty(i, "vx", (Math.random() - 0.5) * 4)
                    }
                    if (hops > 2) a -= 0.08
                    if (a <= 0 || x < -20 || x > W + 20) { hailModel.remove(i); continue }
                    hailModel.setProperty(i, "px", x); hailModel.setProperty(i, "py", y)
                    hailModel.setProperty(i, "vy", vy); hailModel.setProperty(i, "hops", hops); hailModel.setProperty(i, "a", a)
                }
            }
        }
        Repeater {
            model: hailModel
            Rectangle {
                x: px - sz / 2; y: py - sz / 2
                width: sz; height: sz; radius: sz / 2
                opacity: a
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#ffffff" }
                    GradientStop { position: 1.0; color: "#c9d8ea" }
                }
            }
        }
    }

    // ---- Rain ----
    Item {
        id: rainLayer
        anchors.fill: parent
        visible: !atmosphere.doodle && atmosphere.particlesEnabled && atmosphere.isRaining && !atmosphere.glassMode
        property int maxDrops: Math.round((60 + atmosphere.rainIntensity * 160) * atmosphere.num("rainAmount", 1) * atmosphere.previewDensity * atmosphere.quality)
        // Wind angle is where the wind blows FROM (met. convention): a west wind (270) pushes right
        property real fallX: -Math.sin(atmosphere.windAngle * Math.PI / 180) * atmosphere.windSpeed * 0.35
        property real fallY: 6 + atmosphere.rainIntensity * 10 + atmosphere.windSpeed * 0.15
        readonly property real speed: atmosphere.num("rainSpeed", 1)     // settings: how fast drops fall

        ListModel { id: rainModel }

        Timer {
            interval: Math.max(20, 120 / Math.max(0.2, atmosphere.rainIntensity * 3))
            running: rainLayer.visible && rainModel.count < rainLayer.maxDrops
            repeat: true
            onTriggered: {
                // several per tick, more in heavier rain
                for (var k = 0; k < 1 + Math.round(atmosphere.rainIntensity * 4) && rainModel.count < rainLayer.maxDrops; k++) {
                    var dz = atmosphere.depthPick(), ds = atmosphere.dScale(dz)
                    rainModel.append({
                        "px": Math.random() * atmosphere.width,
                        "py": -10 - Math.random() * 40,
                        "len": (10 + Math.random() * 22 * (0.4 + atmosphere.rainIntensity)) * ds,
                        "spd": rainLayer.fallY * (0.7 + Math.random() * 0.6) * ds,
                        "op": (0.55 + Math.random() * 0.45) * atmosphere.dFade(dz),
                        "v": Math.floor(Math.random() * 30),            // which streak (effects/rain/streak-NN)
                        "w": (4 + Math.random() * 4) * ds,
                        "dz": dz
                    })
                }
            }
        }

        Timer {
            interval: atmosphere.frameMs
            running: rainLayer.visible && rainModel.count > 0
            repeat: true
            onTriggered: {
                for (var i = rainModel.count - 1; i >= 0; i--) {
                    var d = rainModel.get(i)
                    var nx = d.px + rainLayer.fallX * atmosphere.dScale(d.dz) * rainLayer.speed * atmosphere.frameStep
                    var ny = d.py + d.spd * rainLayer.speed * atmosphere.frameStep
                    if (ny > atmosphere.height + 20 || nx < -20 || nx > atmosphere.width + 20) {
                        rainModel.remove(i)
                    } else {
                        rainModel.setProperty(i, "px", nx)
                        rainModel.setProperty(i, "py", ny)
                    }
                }
            }
        }

        Repeater {
            model: rainModel
            // a motion-blurred drop: faint tail at the top, bright head at the bottom (the leading end)
            Image {
                x: px
                y: py
                z: dz
                width: w
                height: len * 1.6
                source: "../effects/rain/streak-" + (v < 10 ? "0" : "") + v + ".png"
                sourceSize.width: 24; sourceSize.height: 192
                smooth: true
                opacity: op
                // Lean along the direction of travel (tail trails behind, up-wind)
                rotation: -Math.atan2(rainLayer.fallX, rainLayer.fallY) * 180 / Math.PI
            }
        }

        onVisibleChanged: if (!visible) rainModel.clear()
    }



    // ---- Glass pane rain (beads + rivulets + specular highlights) ----
    Item {
        id: glassLayer
        anchors.fill: parent
        visible: !atmosphere.doodle && atmosphere.particlesEnabled && atmosphere.isRaining && atmosphere.glassMode

        // Meteorological wind FROM degrees → push on glass (screen: +x right, +y down)
        property real windFrom: atmosphere.windAngle
        property real windSpd: atmosphere.windSpeed
        // past a fresh breeze (8 m/s) the wind drives drops across the glass much harder
        property real windPushX: -Math.sin(windFrom * Math.PI / 180) * windSpd * 0.08 * (1 + Math.max(0, windSpd - 8) / 5)
        property real windPushY: -Math.cos(windFrom * Math.PI / 180) * windSpd * 0.02

        // Heavier rain → more / larger beads
        property int maxBeads: Math.round((30 + atmosphere.rainIntensity * 110) * atmosphere.quality)
        property real spawnMs: Math.max(40, 320 - atmosphere.rainIntensity * 240)

        // How wet the glass is: builds up over ~40 s of rain, gone at once when the rain layer hides
        property real wet: visible ? 1 : 0
        Behavior on wet { NumberAnimation { duration: glassLayer.visible ? (atmosphere.switches.fast === true ? 3000 : 40000) : 200; easing.type: Easing.OutCubic } }

        // Channels that running drops wipe through the frost and condensation (white = wiped).
        // Drawn at half the screen size, soft-edged; fogs over again in about a minute.
        Canvas {
            id: channels
            width: Math.max(1, Math.round(parent.width / 2))
            height: Math.max(1, Math.round(parent.height / 2))
            antialiasing: true
            property var strokes: []
            property bool fade: false
            property bool wipeAll: true
            onPaint: {
                var ctx = getContext("2d")
                if (wipeAll) {
                    ctx.clearRect(0, 0, width, height)
                    wipeAll = false
                }
                if (fade) {                                 // the glass mists over again, slowly
                    ctx.globalCompositeOperation = "destination-out"
                    ctx.fillStyle = "rgba(0,0,0,0.12)"
                    ctx.fillRect(0, 0, width, height)
                    ctx.globalCompositeOperation = "source-over"
                    fade = false
                }
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                // "lighten" keeps the stronger value instead of piling overlapping pieces up
                ctx.globalCompositeOperation = "qt-lighten"
                // a soft wide pass, then the clear core: wiped channels have soft edges
                for (var pass = 0; pass < 2; pass++) {
                    ctx.strokeStyle = pass === 0 ? "rgba(255,255,255,0.08)" : "rgba(255,255,255,0.5)"
                    for (var i = 0; i < strokes.length; i++) {
                        var k = strokes[i]
                        ctx.lineWidth = pass === 0 ? k[4] * 1.35 : k[4]
                        ctx.beginPath()
                        ctx.moveTo(k[0], k[1])
                        ctx.lineTo(k[2], k[3])
                        ctx.stroke()
                    }
                }
                ctx.globalCompositeOperation = "source-over"
                strokes = []
            }
        }
        ShaderEffectSource {
            id: channelsMask
            sourceItem: channels
            hideSource: true
            smooth: true
            visible: false
        }
        Timer {
            interval: 100
            running: glassLayer.visible
            repeat: true
            onTriggered: if (channels.strokes.length > 0 || channels.fade) channels.requestPaint()
        }
        Timer {
            interval: 2000
            running: glassLayer.visible
            repeat: true
            onTriggered: channels.fade = true
        }

        // Wallpaper plugin: the wallpaper, blurred, is the frosted glass
        MultiEffect {
            id: frostBlur
            anchors.fill: parent
            visible: atmosphere.lensMode
            source: atmosphere.background
            blurEnabled: true
            blur: 1.0
            blurMax: 48
            brightness: 0.035         // misty: a touch lighter than the clear channels, colours kept
            autoPaddingEnabled: false
        }
        ShaderEffectSource {
            id: frostTexture
            sourceItem: frostBlur
            hideSource: true
            visible: false
        }

        // Overlay window: just a faint fog (it can't see what's behind it)
        Rectangle {
            anchors.fill: parent
            visible: !atmosphere.lensMode
            color: Qt.rgba(0.7, 0.8, 0.9, (0.015 + atmosphere.rainIntensity * 0.025) * glassLayer.wet)
        }

        // Thousands of tiny droplets (tileable texture)
        Image {
            id: mistTile
            anchors.fill: parent
            source: "../effects/rain/mist.png"
            fillMode: Image.Tile
            smooth: true
        }
        ShaderEffectSource {
            id: mistTexture
            sourceItem: mistTile
            hideSource: true
            visible: false
        }

        // Frost + condensation, wiped clear along the channels (effects/rain/glass.frag)
        ShaderEffect {
            anchors.fill: parent
            property variant frostTex: frostTexture
            property variant mistTex: mistTexture
            property variant channelTex: channelsMask
            property real frostAmount: atmosphere.lensMode ? atmosphere.frost * glassLayer.wet : 0
            property real mistAmount: Math.min(1, (0.6 + atmosphere.rainIntensity * 0.5) * (1 + 0.3 * atmosphere.musicLevel)) * glassLayer.wet
            fragmentShader: "../effects/rain/glass.frag.qsb"
        }

        // The wallpaper as a texture, for the drop lenses
        ShaderEffectSource {
            id: wallTexture
            visible: false
            sourceItem: atmosphere.background
            hideSource: false
            live: true
        }

        ListModel { id: glassModel }

        function spawnBead() {
            // Light rain: mostly small; heavy: mix including larger
            var r = Math.random()
            var sz
            if (atmosphere.rainIntensity < 0.35)
                sz = 2.5 + r * r * 7
            else if (atmosphere.rainIntensity < 0.7)
                sz = 3 + r * r * 11
            else
                sz = 3.5 + r * r * 16

            // Start near top third of the pane
            glassModel.append({
                "px": Math.random() * atmosphere.width,
                "py": -sz - Math.random() * 30,
                "sz": sz,
                "mass": sz,
                "vy": 0.05 + Math.random() * 0.15,
                "vx": glassLayer.windPushX * (0.2 + Math.random() * 0.4),
                "phase": Math.random() * Math.PI * 2,
                "sliding": 0,
                "op": 0.4 + Math.random() * 0.45,
                "friction": 0.55 + Math.random() * 0.4,
                "trailLen": 0,
                "v": Math.floor(Math.random() * 30),        // which drop image
                "asp": 0.9 + Math.random() * 0.2          // slightly wider or taller
            })
        }

        // A sliding drop leaves small beads stranded along its track
        function strandBead(x, y, size) {
            glassModel.append({
                "px": x, "py": y, "sz": size, "mass": size,
                "vy": 0, "vx": 0, "phase": Math.random() * 6.28, "sliding": 0,
                "op": 0.5 + Math.random() * 0.3, "friction": 0.95, "trailLen": 0,
                "v": Math.floor(Math.random() * 30), "asp": 0.85 + Math.random() * 0.3
            })
        }

        Timer {
            interval: glassLayer.spawnMs
            running: glassLayer.visible && glassModel.count < glassLayer.maxBeads
            repeat: true
            onTriggered: glassLayer.spawnBead()
        }

        Timer {
            interval: 16
            running: glassLayer.visible && glassModel.count > 0
            repeat: true
            onTriggered: {
                var H = atmosphere.height
                var W = atmosphere.width
                var intensity = atmosphere.rainIntensity
                // Gravity along glass; heavier mass slides faster once moving
                var g = 0.018 + intensity * 0.03

                for (var i = glassModel.count - 1; i >= 0; i--) {
                    var d = glassModel.get(i)
                    var sz = d.sz
                    var mass = d.mass
                    var vy = d.vy
                    var vx = d.vx
                    var py = d.py
                    var px = d.px
                    var sliding = d.sliding
                    var phase = d.phase + 0.025
                    var friction = d.friction
                    var trailLen = d.trailLen

                    // Sit / creep: surface tension resists motion
                    if (sliding < 0.5) {
                        // Slow growth (collecting)
                        mass += (0.004 + intensity * 0.012) * (0.5 + Math.random())
                        sz = mass

                        // Tiny jitter from wind while stuck
                        px += glassLayer.windPushX * 0.15 + Math.sin(phase) * 0.08
                        py += 0.02 + Math.max(0, glassLayer.windPushY) * 0.1

                        // Heavier drops overcome friction sooner
                        var threshold = (6 + friction * 8) * (1.15 - intensity * 0.4)
                        if (mass >= threshold || (mass > 5 && Math.random() < 0.0015 * intensity)) {
                            sliding = 1
                            vy = 0.25 + (mass * 0.04) * (1.1 - friction * 0.3)
                        }
                    } else {
                        // Running down: gravity + mass, reduced by friction
                        var accel = g * (0.6 + mass * 0.05) * (1.2 - friction * 0.5)
                        vy += accel
                        // Terminal velocity scales with mass
                        var vmax = 1.2 + mass * 0.22 + intensity * 1.5
                        if (vy > vmax)
                            vy = vmax

                        // Wind: horizontal dominant; strong wind also skews path
                        vx = vx * 0.92 + glassLayer.windPushX * 0.35
                        vx += Math.sin(phase * 1.3) * 0.05 + (Math.random() - 0.5) * 0.08   // runs wander a little
                        vy += glassLayer.windPushY * 0.05

                        trailLen = Math.min(55, trailLen * 0.97 + vy * 2.2)

                        if (sz > 3.5 && Math.random() < 0.06 && glassModel.count < glassLayer.maxBeads + 60) {
                            mass -= 0.08                                   // the drop loses a little water
                            glassLayer.strandBead(px + (Math.random() - 0.5) * sz * 0.6,
                                                  py - sz * (0.8 + Math.random() * 0.6),
                                                  0.9 + Math.random() * 1.4)
                        }
                    }

                    var ox = px, oy = py
                    px += vx
                    py += sliding > 0.5 ? vy : vy * 0.15

                    // Merge: slower drop absorbs into nearby; combined runs faster
                    var absorbed = false
                    if (i % 2 === 0) {
                        for (var j = glassModel.count - 1; j >= 0; j--) {
                            if (j === i) continue
                            var o = glassModel.get(j)
                            var dx = o.px - px
                            var dy = o.py - py
                            var dist = Math.sqrt(dx * dx + dy * dy)
                            var touch = (sz + o.sz) * 0.5
                            if (dist < touch) {
                                // Keep the lower / larger as survivor
                                var keepSelf = (mass >= o.mass && py >= o.py)
                                if (keepSelf) {
                                    mass += o.mass * 0.65
                                    sz = Math.min(24, 2 + mass * 0.85)
                                    if (o.sliding > 0.5 || mass > 10)
                                        sliding = 1
                                    vy = Math.max(vy, o.vy) * 0.9 + 0.15
                                    glassModel.remove(j)
                                    if (j < i) i--
                                } else {
                                    // absorbed by the other drop: gone - write nothing back
                                    // (index i now belongs to another drop)
                                    glassModel.remove(i)
                                    absorbed = true
                                }
                                break
                            }
                        }
                        if (absorbed || i < 0 || i >= glassModel.count)
                            continue
                    }

                    if (sliding > 0.5 && sz > 6)  // big running drops wipe a channel about half their width
                        channels.strokes.push([ox / 2, oy / 2, px / 2, py / 2, Math.max(1.2, sz * 0.5)])

                    if (py > H + 40 || px < -50 || px > W + 50) {
                        glassModel.remove(i)
                        continue
                    }

                    glassModel.setProperty(i, "px", px)
                    glassModel.setProperty(i, "py", py)
                    glassModel.setProperty(i, "sz", sz)
                    glassModel.setProperty(i, "mass", mass)
                    glassModel.setProperty(i, "vy", vy)
                    glassModel.setProperty(i, "vx", vx)
                    glassModel.setProperty(i, "phase", phase)
                    glassModel.setProperty(i, "sliding", sliding)
                    glassModel.setProperty(i, "trailLen", trailLen)
                }
            }
        }

        // All the drops, as one layer so brightness / contrast apply to them together
        Item {
            id: beadLayer
            anchors.fill: parent
            layer.enabled: atmosphere.dropBrightness !== 0 || atmosphere.dropContrast !== 0
            layer.effect: MultiEffect {
                brightness: atmosphere.dropBrightness
                contrast: atmosphere.dropContrast
            }

            Repeater {
                model: glassModel
                Item {
                    id: bead
                    x: px - sz
                    y: py - sz
                    width: sz * 2
                    height: sz * 2
                    opacity: op
                    z: Math.round(sz)

                    // Wet track above the drop - where it has slid from. On real glass this is
                    // barely visible: a thin, slightly brighter film that fades out behind the drop.
                    Rectangle {
                        visible: !atmosphere.lensMode && sliding > 0.5 && trailLen > 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: sz - trailLen
                        width: Math.max(1, sz * 0.45)
                        height: trailLen
                        radius: width / 2
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(0.85, 0.92, 1.0, 0.0) }
                            GradientStop { position: 0.7; color: Qt.rgba(0.85, 0.92, 1.0, 0.05) }
                            GradientStop { position: 1.0; color: Qt.rgba(0.9, 0.95, 1.0, 0.12) }
                        }
                    }

                    // The drop: mostly clear, dark refraction rim, light gathered low inside,
                    // one sharp glint (pre-rendered, 6 irregular shapes). Stretches while running.
                    // Wallpaper plugin: the drop is a lens - the wallpaper behind it upside down and shrunk
                    Image {
                        id: lensMap
                        visible: false
                        source: atmosphere.lensMode ? "../effects/rain/lens-" + v + ".png" : ""
                        sourceSize.width: 128
                        sourceSize.height: 128
                        smooth: true
                    }
                    ShaderEffect {
                        visible: atmosphere.lensMode && lensMap.status === Image.Ready
                        x: look.x
                        y: look.y
                        width: look.width
                        height: look.height
                        property variant wall: wallTexture
                        property variant lens: lensMap
                        property vector4d rect: Qt.vector4d((bead.x + x) / Math.max(1, atmosphere.width),
                                                            (bead.y + y) / Math.max(1, atmosphere.height),
                                                            width / Math.max(1, atmosphere.width),
                                                            height / Math.max(1, atmosphere.height))
                        property real reach: 3.2
                        property real dark: 0.5
                        fragmentShader: "../effects/rain/droplens.frag.qsb"
                    }

                    Image {
                        id: look
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: sz * 2 * asp * atmosphere.pulse
                        height: sz * 2 / asp * atmosphere.pulse * (sliding > 0.5 ? 1.0 + Math.min(0.3, vy * 0.05) : 1.0)
                        source: "../effects/rain/drop-" + v + ".png"
                        smooth: true
                        mipmap: true
                        sourceSize.width: 128
                        sourceSize.height: 128
                    }
                }
            }
        }

        onVisibleChanged: {
            if (!visible) {
                glassModel.clear()
            } else {
                channels.wipeAll = true          // fresh, unwiped glass
                channels.requestPaint()
            }
        }
    }

    // ---- Snow ----
    Item {
        id: snowLayer
        readonly property real speed: atmosphere.num("snowSpeed", 1)     // settings: how fast flakes fall
        anchors.fill: parent
        visible: !atmosphere.doodle && atmosphere.particlesEnabled && (atmosphere.isSnowing || snowLayer.sleet)
        // sleet: wet flakes mixed into the rain - fewer, smaller, falling faster
        readonly property bool sleet: atmosphere.isRaining && !!(atmosphere.extra && atmosphere.extra.sleet) && atmosphere.sw("precipOn")
        property int maxFlakes: Math.round((sleet && !atmosphere.isSnowing ? 35 : 30 + 50 * Math.min(1, atmosphere.rainIntensity + 0.3)) * atmosphere.num("snowAmount", 1) * atmosphere.previewDensity * atmosphere.quality)
        property real drift: -Math.sin(atmosphere.windAngle * Math.PI / 180) * atmosphere.windSpeed * 0.25

        ListModel { id: snowModel }

        Timer {
            interval: Math.max(40, 200 / Math.max(0.3, atmosphere.rainIntensity + 0.5))
            running: snowLayer.visible && snowModel.count < snowLayer.maxFlakes
            repeat: true
            onTriggered: {
                // mostly small soft flakes; the bigger (nearer) ones show their crystals
                var wetFlake = snowLayer.sleet && !atmosphere.isSnowing
                var sz = wetFlake ? 3 + Math.random() * 6 : 3 + Math.pow(Math.random(), 2.4) * 19
                var dz = atmosphere.depthPick(), ds = atmosphere.dScale(dz)
                sz *= ds
                var v = wetFlake ? Math.floor(Math.random() * 10)
                      : sz > 9 ? 10 + Math.floor(Math.random() * 20)
                      : (Math.random() < 0.7 ? Math.floor(Math.random() * 10) : 10 + Math.floor(Math.random() * 20))
                snowModel.append({
                    "v": v,
                    "rot": Math.random() * 360,
                    "spin": (Math.random() - 0.5) * 1.6,
                    "px": Math.random() * atmosphere.width,
                    "py": -10,
                    "sz": sz,
                    "spd": (0.8 + Math.random() * 1.8) * (0.7 + sz / ds / 22) * (wetFlake ? 2.6 : 1) * ds,   // near (and wet) flakes fall faster
                    "wob": Math.random() * Math.PI * 2,
                    "op": (0.5 + Math.random() * 0.4) * atmosphere.dFade(dz),
                    "dz": dz
                })
            }
        }

        Timer {
            interval: atmosphere.frameMs
            running: snowLayer.visible && snowModel.count > 0
            repeat: true
            onTriggered: {
                for (var i = snowModel.count - 1; i >= 0; i--) {
                    var f = snowModel.get(i)
                    var wob = f.wob + 0.04 * atmosphere.frameStep
                    var nx = f.px + (snowLayer.drift + Math.sin(wob) * 0.8) * atmosphere.dScale(f.dz) * snowLayer.speed * atmosphere.frameStep
                    var ny = f.py + f.spd * snowLayer.speed * atmosphere.frameStep
                    if (ny > atmosphere.height + 10) {
                        snowModel.remove(i)
                    } else {
                        snowModel.setProperty(i, "px", nx)
                        snowModel.setProperty(i, "py", ny)
                        snowModel.setProperty(i, "wob", wob)
                        snowModel.setProperty(i, "rot", f.rot + f.spin * atmosphere.frameStep)
                    }
                }
            }
        }

        Repeater {
            model: snowModel
            // one of 30 flakes (effects/sky/snow/): soft clumps, crystals, plates, needles
            Image {
                x: px - sz / 2
                y: py - sz / 2
                z: dz
                width: sz
                height: sz
                source: "../effects/sky/snow/flake-" + (v < 10 ? "0" : "") + v + ".png"
                sourceSize.width: 96; sourceSize.height: 96
                smooth: true
                mipmap: true
                rotation: rot
                opacity: op + 0.1
            }
        }

        onVisibleChanged: if (!visible) snowModel.clear()
    }

    // ---- Smooth day/night / sun targets ----
    Timer {
        interval: 500
        running: atmosphere.masterEnabled
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            // Night: how dark comes from the widget's settings (default 75%); a bright moon on a
            // clear night lifts it a little, cloud makes it a little darker. Over windows (the
            // overlay, no wallpaper underneath) it stays lighter so you can still work.
            var sw = atmosphere.switches || {}
            var dark = sw.nightDark !== undefined ? Number(sw.nightDark) : 0.85
            if (!atmosphere.lensMode && atmosphere.background === null && !atmosphere.onWallpaper)
                dark = Math.min(dark, 0.45)
            var targetNight = atmosphere.nightDepth * dark * (1 - 0.22 * (Number(sw.moonLight) || 0))
                              * (1 + Math.min(0.12, atmosphere.cloudiness / 800.0))
            var targetSun = (atmosphere.isDaytime && atmosphere.isClearSky)
                ? (0.35 + 0.25 * (1.0 - atmosphere.cloudiness / 100.0))
                : 0.0
            atmosphere.nightDimOpacity = atmosphere.nightDimOpacity * 0.9 + targetNight * 0.1
            atmosphere.sunGlowOpacity = atmosphere.sunGlowOpacity * 0.9 + targetSun * 0.1
        }
    }


    // Doodle style / lite mode: simple drawn doodles for the weather (at most 30 of each)
    DoodleLayer {
        anchors.fill: parent
        active: atmosphere.masterEnabled && atmosphere.doodle && atmosphere.particlesEnabled
        quality: atmosphere.quality
        rain: atmosphere.isRaining && atmosphere.sw("precipOn")
        snow: atmosphere.isSnowing && atmosphere.sw("precipOn")
        hail: atmosphere.isRaining && !!(atmosphere.extra && atmosphere.extra.hail) && atmosphere.sw("precipOn")
        sleet: snowLayer.sleet
        thunder: atmosphere.thunder && atmosphere.sw("lightningOn")
        isDaytime: atmosphere.isDaytime
        seasonKind: !atmosphere.sw("seasonOn") ? ""
                    : atmosphere.season === "autumn" ? "leaves"
                    : atmosphere.season === "spring" && atmosphere.isDaytime ? "petals"
                    : atmosphere.season === "summer" && !atmosphere.isDaytime ? "fireflies" : ""
        cloudiness: atmosphere.cloudiness
        rainIntensity: atmosphere.rainIntensity
        windSpeed: atmosphere.windSpeed
        windAngle: atmosphere.windAngle
        nightDepth: atmosphere.nightDepth
    }

    SkyLayers {
        anchors.fill: parent
        part: "front"
        masterEnabled: atmosphere.masterEnabled && !atmosphere.doodle
        lightningStrength: atmosphere.num("lightningStrength", 1)
        fast: atmosphere.switches.fast === true
        temperature: atmosphere.temperature
        thunder: atmosphere.thunder
        severe: atmosphere.severe
        frostOn: atmosphere.sw("frostOn")
        frostSpeed: atmosphere.frostSpeed
        lightningOn: atmosphere.sw("lightningOn")
        warningOn: atmosphere.sw("warningOn")
        glaze: atmosphere.isRaining && !!(atmosphere.extra && atmosphere.extra.freezing) && atmosphere.sw("precipOn")
        warnWidth: atmosphere.switches.warnWidth !== undefined ? Number(atmosphere.switches.warnWidth) : 70
        warnAlpha: atmosphere.switches.warnAlpha !== undefined ? Number(atmosphere.switches.warnAlpha) : 0.55
        warnPulse: atmosphere.switches.warnPulse !== false
        warnColour: atmosphere.switches.warnColour === "amber" ? Qt.rgba(1.0, 0.55, 0.05, 1)
                  : atmosphere.switches.warnColour === "yellow" ? Qt.rgba(1.0, 0.85, 0.1, 1)
                  : Qt.rgba(0.95, 0.12, 0.10, 1)
    }

}
