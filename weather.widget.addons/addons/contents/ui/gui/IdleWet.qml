/*
 * X-Seti - Dec 2026 - Atmosphere: idle "wet everything"
 *
 * Leave the computer alone for a while when it rains or snows and the weather covers the whole
 * screen - windows, icons and panels too: rain turns the screen into wet glass (frosted, with
 * drops that act as lenses and channels wiped clear), snow falls over a softly misted screen.
 * Move the mouse (or press a key, where the session reports keys) and it goes at once; only the
 * wallpaper / desktop effects stay.
 *
 * How:
 *   - code/window-watch.py (the shared KWin helper) writes $XDG_RUNTIME_DIR/atmosphere-idle.json:
 *     when the mouse last moved (from KWin) and whether a video / call is keeping the screen awake.
 *   - when idle long enough: a screenshot of the screen (spectacle, in the background, kept in
 *     $XDG_RUNTIME_DIR and deleted afterwards) becomes the glass the drops look through.
 *     Without spectacle the drops and snow are drawn straight over the windows instead.
 *   - this window ("Weather Atmosphere Idle") is click-through, and the KWin script keeps it
 *     above everything, full screen.
 * Not shown while a fullscreen / excluded app is active, or while something inhibits the screen
 * saver (video, presentation).
 */
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import org.kde.plasma.plasma5support as Plasma5Support

Window {
    id: layer

    // ---- when ----
    property bool wanted: false             // effects on and it's raining or snowing
    property bool featureOn: false          // the setting alone (keeps the window mapped, see below)
    property real minutes: 3                // idle time before the screen gets wet
    property bool testFast: false           // test previews: 10 seconds
    property bool seeThrough: true          // use a screenshot as the glass
    property string excludeApps: ""
    property bool hideOnExcludedFocus: true
    property bool hideOnFullscreen: true

    // ---- what (same as the desktop overlay) ----
    property bool raining: false
    property bool snowing: false
    property bool particles: true
    property real rainIntensity: 0.6
    property real windAngle: 0
    property real windSpeed: 0
    property real cloudiness: 0
    property real nightDepth: 0
    property bool isDaytime: true
    property real frost: 0.85
    property real dropBrightness: 0
    property real dropContrast: 0
    property var sky: ({})
    property real musicLevel: 0

    // ---- state ----
    property string phase: "off"            // off | shooting | on
    property double startedAt: 0            // the activity time when we covered the screen
    property string shotPath: ""
    property int fadeMs: 3000               // slow in, instant out
    property double watcherStartedAt: 0
    property int launches: 0
    readonly property real threshold: testFast ? 10 : Math.max(0.5, minutes) * 60
    property string watcherPath: Qt.resolvedUrl("../../code/window-watch.py").toString().replace(/^file:\/\//, "")

    title: "Weather Atmosphere Idle"
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
           | Qt.WindowTransparentForInput
    x: Screen.virtualX
    y: Screen.virtualY
    width: Screen.width
    height: Screen.height
    // The window stays mapped while the feature is on and only its contents come and go:
    // mapping or unmapping a full-screen window makes KWin move the keyboard focus.
    visible: featureOn
    Binding { target: layer.contentItem; property: "visible"; value: layer.phase === "on" || content.opacity > 0.01 }

    onWantedChanged: if (!wanted) leave()

    // ---- watching ----
    Plasma5Support.DataSource {
        id: io
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            var out = data["stdout"] || ""
            if (sourceName.indexOf("# atmosphere-idle-read") !== -1) layer.take(out)
            else if (sourceName.indexOf("# atmosphere-idle-shot") !== -1) layer.shot(out.trim())
        }
    }
    Timer {
        interval: layer.phase === "off" ? 2000 : 200
        running: layer.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: io.connectSource("d=\"${XDG_RUNTIME_DIR:-/tmp}\"; cat \"$d/atmosphere-idle.json\" 2>/dev/null; "
                                      + "printf '\\n@@\\n'; cat \"$d/atmosphere-window.json\" 2>/dev/null # atmosphere-idle-read")
    }

    function take(out) {
        var parts = out.split("\n@@\n"), st = null, win = null
        try { st = JSON.parse(parts[0]) } catch (e) {}
        try { win = JSON.parse(parts[1] || "") } catch (e) {}
        var now = Date.now() / 1000
        if (!st || !st.t || now - st.t > 40) {                // no helper yet (or it stopped)
            if (Date.now() - watcherStartedAt > 20000) {
                watcherStartedAt = Date.now()
                launches++
                io.connectSource("python3 '" + watcherPath + "' # atmosphere-watch-idle " + launches)
            }
            return
        }
        var activity = Number(st.activity) || now
        if (phase !== "off") {
            if (activity > startedAt + 0.05 || st.inhibited === true || suppressed(win)) leave()
            return
        }
        if (now - activity >= threshold && st.inhibited !== true && !suppressed(win))
            begin(activity)
    }

    function suppressed(win) {
        if (!win) return false
        var cls = ((win["class"] || "") + " " + (win.name || "")).toLowerCase()
        if (hideOnFullscreen && win.fullscreen === true && cls.indexOf("plasmashell") === -1) return true
        if (hideOnExcludedFocus) {
            var list = (excludeApps || "").toLowerCase().split(/[,;\n]+/)
            for (var i = 0; i < list.length; i++) {
                var token = list[i].trim()
                if (token.length && cls.indexOf(token) !== -1) return true
            }
        }
        return false
    }

    function begin(activity) {
        startedAt = activity
        fadeMs = 3000
        if (!seeThrough) { phase = "on"; return }
        phase = "shooting"
        io.connectSource("f=\"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-idle-shot.png\"; rm -f \"$f\"; "
                         + "command -v spectacle >/dev/null && timeout 15 spectacle -b -n -f -o \"$f\" >/dev/null 2>&1; "
                         + "[ -s \"$f\" ] && echo \"$f\" # atmosphere-idle-shot " + Date.now())
    }

    function shot(path) {
        if (phase !== "shooting") {                           // woken up while it was taken
            if (path !== "") io.connectSource("rm -f '" + path + "' # atmosphere-idle-clean")
            return
        }
        shotPath = path
        phase = "on"
    }

    function leave() {
        fadeMs = 150
        phase = "off"
    }
    // once faded out, the screenshot goes
    onVisibleChanged: if (!visible && shotPath !== "") {
        io.connectSource("rm -f '" + shotPath + "' # atmosphere-idle-clean")
        shotPath = ""
    }
    Component.onDestruction: if (shotPath !== "") io.connectSource("rm -f '" + shotPath + "' # atmosphere-idle-clean")

    // ---- the screen, as glass ----
    // the whole desktop (all screens) as one picture; this screen's part of it
    readonly property rect desk: {
        var s = Qt.application.screens, x1 = 1e9, y1 = 1e9, x2 = -1e9, y2 = -1e9
        for (var i = 0; i < s.length; i++) {
            x1 = Math.min(x1, s[i].virtualX); y1 = Math.min(y1, s[i].virtualY)
            x2 = Math.max(x2, s[i].virtualX + s[i].width); y2 = Math.max(y2, s[i].virtualY + s[i].height)
        }
        return s.length ? Qt.rect(x1, y1, x2 - x1, y2 - y1) : Qt.rect(0, 0, width, height)
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: layer.phase === "on" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: layer.fadeMs } }

        Item {
            id: screenGlass
            anchors.fill: parent
            clip: true
            visible: layer.shotPath !== "" && shotImage.status === Image.Ready
            Image {
                id: shotImage
                x: layer.desk.x - Screen.virtualX
                y: layer.desk.y - Screen.virtualY
                width: layer.desk.width
                height: layer.desk.height
                source: layer.shotPath !== "" ? "file://" + layer.shotPath : ""
                cache: false
                smooth: true
            }
        }
        readonly property bool haveGlass: screenGlass.visible

        // snow: the screen misted over, snow falling in front
        MultiEffect {
            anchors.fill: parent
            visible: content.haveGlass && !layer.raining
            source: screenGlass
            blurEnabled: true
            blur: 0.55
            blurMax: 32
            brightness: 0.07
            saturation: -0.25
            autoPaddingEnabled: false
        }
        Rectangle {
            anchors.fill: parent
            visible: !layer.raining
            color: "#ffffff"
            opacity: content.haveGlass ? 0.06 : 0.1
        }

        AtmosphereLayers {
            anchors.fill: parent
            // rain: the screenshot becomes frosted glass with lens drops and clear channels
            background: (content.haveGlass && layer.raining) ? screenGlass : null
            masterEnabled: true
            particlesEnabled: layer.particles
            glassMode: layer.raining
            isRaining: layer.raining
            isSnowing: layer.snowing
            isClearSky: false
            isDaytime: layer.isDaytime
            nightDepth: 0                          // the screen underneath is already dimmed
            rainIntensity: layer.rainIntensity
            windAngle: layer.windAngle
            windSpeed: layer.windSpeed
            cloudiness: layer.cloudiness
            frost: layer.frost
            dropBrightness: layer.dropBrightness
            dropContrast: layer.dropContrast
            temperature: layer.sky.temperature !== undefined ? layer.sky.temperature : 10
            thunder: layer.sky.thunder === true
            severe: layer.sky.severe === true
            frostSpeed: 30                          // ice at the edges straight away when freezing
            season: layer.sky.season || "winter"
            switches: ({ fogOn: false, sunOn: false, skyTintOn: false, moonOn: false, seasonOn: false,
                         rainSoonOn: false, frostOn: (layer.sky.switches || {}).frostOn !== false,
                         lightningOn: (layer.sky.switches || {}).lightningOn !== false,
                         warningOn: (layer.sky.switches || {}).warningOn !== false })
            musicLevel: layer.musicLevel
            extra: layer.sky
        }
    }
}
