/*
 * X-Seti - Dec 2026 - Atmosphere wallpaper
 *
 * Your picture as the desktop background, with the live weather from the Atmosphere weather
 * widget drawn on it: rain on glass (drops that bend the picture, frost, condensation, channels
 * wiped by running drops), streak rain, snow, wind, sunshine and midnight dimming, plus fog,
 * frost, lightning, sun beams, window shadows, moon and stars, seasons and music-reactive rain.
 * Choose it in Screen Locking settings too, and the lock screen shows the weather as well.
 * Desktop icons, widgets and panels sit on top, so they stay sharp.
 *
 * The widget writes the weather to $XDG_RUNTIME_DIR/atmosphere-weather.json; this wallpaper
 * reads it every 2 s and writes $XDG_RUNTIME_DIR/atmosphere-wallpaper.json (a heartbeat), so
 * the widget knows not to draw its own full-screen overlay as well.
 * Without the widget (or with its effects off) this is a plain picture wallpaper.
 */
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import "gui"

WallpaperItem {
    id: root

    // ---- picture ----
    readonly property string configuredImage: (root.configuration.Image || "").toString()
    // the widget's dynamic wallpaper (morning / afternoon / evening / night) wins while it's on
    property string dynamicImage: ""
    readonly property string imageSource: {
        var p = dynamicImage !== "" ? dynamicImage : configuredImage
        if (p === "") return ""
        return (p.indexOf("file:") === 0 || p.indexOf("/") !== 0) ? p : "file://" + p
    }

    Rectangle {
        anchors.fill: parent
        color: root.configuration.Color || "#101418"
    }

    Image {
        id: picture
        anchors.fill: parent
        source: root.imageSource
        fillMode: root.configuration.FillMode !== undefined ? root.configuration.FillMode : Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        mipmap: true
        sourceSize.width: width * Screen.devicePixelRatio
        sourceSize.height: height * Screen.devicePixelRatio
    }

    // overcast days drain some colour and light out of the picture
    readonly property bool fxOn: widgetAlive && weather.enabled === true
    property bool settled: false               // first few seconds: no slow fades
    Timer { interval: 10000; running: root.fxOn && !root.settled; onTriggered: root.settled = true }
    readonly property var sw: (weather.sky && weather.sky.switches) ? weather.sky.switches : ({})
    readonly property real overcast: (fxOn && sw.skyTintOn !== false && weather.day !== false)
                                     ? Math.max(0, (Number(weather.cloudiness) || 0) - 50) / 50 : 0
    // at night colour goes (you can't see colour in the dark): towards black and white with a
    // faint blue-grey cast; how much is set in the widget (Desktop Effects > Night)
    readonly property real nightFade: fxOn ? (Number(weather.nightDepth) || 0)
                                             * (sw.nightColour !== undefined ? Number(sw.nightColour) : 0.85)
                                             * (1 - 0.3 * (Number(sw.moonLight) || 0)) : 0
    readonly property real nightBlur: fxOn ? (Number(weather.nightDepth) || 0)
                                             * (sw.nightBlur !== undefined ? Number(sw.nightBlur) : 0.4) : 0
    MultiEffect {
        anchors.fill: picture
        source: picture
        visible: (root.overcast > 0.01 || root.nightFade > 0.01 || root.nightBlur > 0.01) && picture.status === Image.Ready
        // at night the picture goes soft, out of focus (the moon and stars stay sharp on top)
        blurEnabled: root.nightBlur > 0.01
        blur: root.nightBlur
        blurMax: 48
        autoPaddingEnabled: false
        saturation: -Math.min(1, 0.45 * root.overcast + root.nightFade)
        brightness: -0.08 * root.overcast
        colorization: 0.22 * root.nightFade
        colorizationColor: "#6d84b0"
        Behavior on saturation { NumberAnimation { duration: (root.sw.fast === true || !root.settled) ? 1500 : 20000 } }
    }

    // ---- window shadows on the wallpaper when the sun is out ----
    property var shadowWindows: []
    readonly property bool shadowsOn: fxOn && sw.shadowsOn !== false && weather.clear === true
                                      && weather.day !== false && weather.sky && weather.sky.dayProgress >= 0
    readonly property real sunP: (weather.sky && weather.sky.dayProgress >= 0) ? weather.sky.dayProgress : 0.5
    Item {
        id: shadows
        anchors.fill: parent
        visible: root.shadowsOn && root.shadowWindows.length > 0
        opacity: 0.32 * (1 - (Number(root.weather.cloudiness) || 0) / 100) * (1 - (Number(root.weather.nightDepth) || 0))
        Behavior on opacity { NumberAnimation { duration: 4000 } }
        layer.enabled: visible
        layer.effect: MultiEffect { blurEnabled: true; blur: 0.6; blurMax: 32 }
        // the lower the sun, the longer the shadow; it falls away from the sun
        readonly property real len: 18 + 70 * Math.abs(root.sunP - 0.5) * 2
        readonly property real dx: (root.sunP < 0.5 ? 1 : -1) * len
        readonly property real dy: 10 + len * 0.35
        Repeater {
            model: root.shadowWindows
            Rectangle {
                x: modelData.x - Screen.virtualX + shadows.dx
                y: modelData.y - Screen.virtualY + shadows.dy
                width: modelData.w; height: modelData.h
                radius: 6
                color: "#000000"
            }
        }
    }

    // nothing chosen yet
    Text {
        anchors.centerIn: parent
        visible: root.imageSource === ""
        text: "Atmosphere: choose a picture in Desktop and Wallpaper settings"
        color: "#c8d0da"
        font.pointSize: 14
    }

    // ---- weather from the widget ----
    property var weather: ({})
    property double weatherAt: 0            // when the widget last wrote it (epoch s)
    readonly property bool widgetAlive: weatherAt > 0 && (Date.now() / 1000 - weatherAt) < 120

    // a full-size window hides the desktop: nothing is drawn until it can be seen again (rain on glass is a
    // lot of work to do behind a window). The window list comes from the widget's KWin helper, when it runs.
    property bool covered: false
    function hides(w) {
        return w.fs || (w.x <= Screen.virtualX + 2 && w.x + w.w >= Screen.virtualX + root.width - 2 && w.h >= root.height * 0.88
                        && w.y >= Screen.virtualY - 2 && w.y < Screen.virtualY + root.height)
    }
    AtmosphereLayers {
        anchors.fill: parent
        visible: masterEnabled && !root.covered
        background: picture.status === Image.Ready ? picture : null
        // set in the weather widget: Settings > Desktop Effects
        frost: (root.weather.frost !== undefined ? Number(root.weather.frost) : 85) / 100
        dropBrightness: (Number(root.weather.dropBrightness) || 0) / 100
        dropContrast: (Number(root.weather.dropContrast) || 0) / 100

        masterEnabled: root.widgetAlive && root.weather.enabled === true
        particlesEnabled: root.weather.particles !== false
        glassMode: root.weather.glass === true
        isRaining: root.weather.raining === true
        isSnowing: root.weather.snowing === true
        isClearSky: root.weather.clear === true
        isDaytime: root.weather.day !== false
        nightDepth: Number(root.weather.nightDepth) || 0
        rainIntensity: Number(root.weather.intensity) || 0.5
        windAngle: Number(root.weather.windAngle) || 0
        windSpeed: Number(root.weather.windSpeed) || 0
        cloudiness: Number(root.weather.cloudiness) || 0

        onWallpaper: true
        extra: root.sky
        // the rest of the sky (fog, frost, lightning, sun, moon, seasons, warnings ...)
        temperature: root.sky.temperature !== undefined ? Number(root.sky.temperature) : 10
        fog: root.sky.fog === true
        thunder: root.sky.thunder === true
        severe: root.sky.severe === true
        rainSoon: root.sky.rainSoon === true
        dayProgress: root.sky.dayProgress !== undefined ? Number(root.sky.dayProgress) : -1
        nightProgress: root.sky.nightProgress !== undefined ? Number(root.sky.nightProgress) : -1
        sunGlow: Number(root.sky.sunGlow) || 0
        moonPhase: Number(root.sky.moonPhase) || 0
        season: root.sky.season || "winter"
        frostSpeed: Number(root.sky.frostSpeed) || 1
        switches: root.sw
        musicLevel: root.musicLevel
    }
    readonly property var sky: weather.sky || ({})

    Plasma5Support.DataSource {
        id: io
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            var out = (data["stdout"] || "")
            disconnectSource(sourceName)
            var parts = out.split("\n@@\n")
            try {
                var w = JSON.parse(parts[0])
                root.weather = w
                root.weatherAt = Number(w.t) || 0
            } catch (e) {}
            root.dynamicImage = (parts.length > 1 ? parts[1] : "").trim()
            var ws = []
            try { ws = JSON.parse(parts[2]).windows || [] } catch (e) {}
            root.covered = ws.some(root.hides)
        }
    }

    // window positions (from the widget's KWin helper) for the shadows
    Plasma5Support.DataSource {
        id: winIO
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            var d = null
            try { d = JSON.parse((data["stdout"] || "").trim()) } catch (e) {}
            var list = []
            if (d && d.windows)
                for (var i = 0; i < d.windows.length; i++)
                    if (!d.windows[i].fs) list.push(d.windows[i])
            root.shadowWindows = list
        }
    }
    Timer {
        interval: 700
        running: root.shadowsOn
        repeat: true
        triggeredOnStart: true
        onTriggered: winIO.connectSource("cat \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-windows.json\" 2>/dev/null # atmosphere-wallpaper-windows")
        onRunningChanged: if (!running) root.shadowWindows = []
    }

    // music: Global Player's levels make rain on glass pulse with the bass
    property real musicLevel: 0
    Plasma5Support.DataSource {
        id: musicIO
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            var lv = null
            try { lv = JSON.parse((data["stdout"] || "").trim()) } catch (e) {}
            if (!lv || !lv.t || Date.now() / 1000 - lv.t > 2) { root.musicLevel = 0; return }
            var b = lv.bands || [], bass = 0
            for (var i = 0; i < Math.min(3, b.length); i++) bass = Math.max(bass, Number(b[i]) || 0)
            root.musicLevel = Math.min(1, b.length ? bass : Math.max(Number(lv.left) || 0, Number(lv.right) || 0))
        }
    }
    Timer {
        interval: 200
        running: root.fxOn && root.sw.musicOn !== false && root.weather.raining === true && root.weather.glass === true
        repeat: true
        onTriggered: musicIO.connectSource("cat \"${XDG_RUNTIME_DIR:-/tmp}/gpd-levels.json\" 2>/dev/null # atmosphere-wallpaper-music")
        onRunningChanged: if (!running) root.musicLevel = 0
    }

    // read the weather (and any dynamic picture); say we're here
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: io.connectSource(
            "d=\"${XDG_RUNTIME_DIR:-/tmp}\"; printf '{\"t\":%s}' \"$(date +%s)\" > \"$d/atmosphere-wallpaper.json\"; "
            + "cat \"$d/atmosphere-weather.json\" 2>/dev/null; printf '\\n@@\\n'; "
            + "cat \"$d/atmosphere-dynamic-image\" 2>/dev/null; printf '\\n@@\\n'; "
            + "cat \"$d/atmosphere-windows.json\" 2>/dev/null # atmosphere-wallpaper-read")
    }
}
