/*
 * X-Seti - Living desktop atmosphere for Weather Widget Plus
 * Full-screen overlay window: rain, snow, wind, sunshine, night dimming (the effects themselves
 * are in AtmosphereLayers.qml, shared with the Atmosphere wallpaper plugin).
 * Stacks under normal windows when possible; can hide for excluded apps.
 * Not shown while the Atmosphere wallpaper is in use - it draws the same effects under the icons.
 */
import QtQuick
import QtQuick.Window
import org.kde.plasma.plasma5support as Plasma5Support

Window {
    id: atmosphere

    // ---- API from main.qml ----
    property bool masterEnabled: false
    property bool particlesEnabled: true
    property bool glassMode: false   // wet glass pane vs streak rain
    property bool isRaining: false
    property bool isSnowing: false
    property bool isClearSky: false
    property bool isDaytime: true
    property real nightDepth: 0      // 0 day .. 1 around midnight (from main.qml)
    property real dropBrightness: 0  // -1..1
    property var sky: ({})           // temperature, fog, thunder, ... (main.qml "sky")
    property real musicLevel: 0
    property real dropContrast: 0    // -1..1
    property real rainIntensity: 0.5
    property real windAngle: 0
    property real windSpeed: 0
    property real cloudiness: 0
    property string excludeApps: ""
    property bool hideOnExcludedFocus: true
    property bool hideOnFullscreen: true

    // Internal
    property bool suppressedByApp: false
    property string activeWindowClass: ""

    title: "Weather Atmosphere"
    color: "transparent"
    flags: Qt.FramelessWindowHint
           | Qt.WindowStaysOnBottomHint
           | Qt.WindowDoesNotAcceptFocus
           | Qt.WindowTransparentForInput
    // The window stays mapped while the feature is on and only its contents come and go:
    // mapping or unmapping a full-screen window makes KWin move the keyboard focus.
    visibility: masterEnabled ? Window.FullScreen : Window.Hidden

    // Cover primary screen
    x: 0
    y: 0
    width: Screen.width
    height: Screen.height

    onVisibleChanged: {
        if (visible) {
            width = Screen.width
            height = Screen.height
        }
    }

    // ---- Active window: hide for excluded apps and fullscreen windows ----
    // code/window-watch.py loads a small KWin script and writes the active window's class and
    // fullscreen state to $XDG_RUNTIME_DIR/atmosphere-window.json (Wayland and X11). If KWin
    // can't be reached it falls back to xdotool / kdotool (class only, no fullscreen).
    property bool activeFullscreen: false
    property bool watchNeeded: masterEnabled && (hideOnExcludedFocus || hideOnFullscreen)
    property string watcherPath: Qt.resolvedUrl("../../code/window-watch.py").toString().replace(/^file:\/\//, "")
    property string watcherMode: "kwin"     // "kwin" | "fallback"
    property int watcherLaunches: 0
    property double watcherStartedAt: 0

    Plasma5Support.DataSource {
        id: winProbe
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            var out = (data["stdout"] || "").trim()
            disconnectSource(sourceName)
            if (sourceName.indexOf("# atmosphere-state") !== -1)
                atmosphere.readWatcherState(out)
            else if (sourceName.indexOf("# atmosphere-fallback") !== -1) {
                atmosphere.activeWindowClass = out.toLowerCase()
                atmosphere.activeFullscreen = false
                atmosphere.evaluateSuppression()
            }
            // "# atmosphere-watch N": the watcher exited (another copy runs, KWin gone, ...)
        }
    }

    function startWatcher() {
        watcherLaunches++
        watcherStartedAt = Date.now()
        winProbe.connectSource("python3 '" + watcherPath + "' # atmosphere-watch " + watcherLaunches)
    }
    function stopWatcher() {
        // The helper is shared with the settling-snow layer, so it keeps running (it is tiny and
        // stops by itself with plasmashell); just forget what it told us.
        activeWindowClass = ""
        activeFullscreen = false
        suppressedByApp = false
    }
    function readWatcherState(text) {
        var st = null
        try { st = JSON.parse(text) } catch (e) {}
        var now = Date.now()
        if (st && st.source === "none") {
            watcherMode = "fallback"               // no KWin scripting: use xdotool / kdotool
        } else if (st && st.source === "kwin" && now - st.t * 1000 < 30000) {
            activeWindowClass = (st["class"] || "") + " " + (st.name || "")
            activeFullscreen = st.fullscreen === true
            evaluateSuppression()
            return
        }
        if (watcherMode === "kwin" && now - watcherStartedAt > 20000)
            startWatcher()                         // missing or stale: (re)start it
    }

    Timer {
        interval: 1000
        running: atmosphere.watchNeeded
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (atmosphere.watcherMode === "kwin")
                winProbe.connectSource("cat \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-window.json\" 2>/dev/null # atmosphere-state")
            else
                winProbe.connectSource("bash -c 'xdotool getactivewindow getwindowclassname 2>/dev/null "
                                       + "|| kdotool getactivewindow classname 2>/dev/null || true' # atmosphere-fallback")
        }
    }
    onWatchNeededChanged: if (!watchNeeded) stopWatcher()
    Component.onDestruction: if (watchNeeded) stopWatcher()

    function evaluateSuppression() {
        var cls = (activeWindowClass || "").toLowerCase().trim()
        var hit = false
        if (hideOnExcludedFocus && cls.length) {
            var list = (excludeApps || "").toLowerCase().split(/[,;\n]+/)
            for (var i = 0; i < list.length; i++) {
                var token = list[i].trim()
                if (token.length && cls.indexOf(token) !== -1) {
                    hit = true
                    break
                }
            }
        }
        // fullscreen video / games - but never our own overlay or the desktop itself
        if (!hit && hideOnFullscreen && activeFullscreen
                && cls.indexOf("plasmashell") === -1 && cls.indexOf("kwin") === -1)
            hit = true
        suppressedByApp = hit
    }

    AtmosphereLayers {
        anchors.fill: parent
        visible: atmosphere.masterEnabled && !atmosphere.suppressedByApp
        masterEnabled: atmosphere.masterEnabled
        particlesEnabled: atmosphere.particlesEnabled
        glassMode: atmosphere.glassMode
        isRaining: atmosphere.isRaining
        isSnowing: atmosphere.isSnowing
        isClearSky: atmosphere.isClearSky
        isDaytime: atmosphere.isDaytime
        nightDepth: atmosphere.nightDepth
        dropBrightness: atmosphere.dropBrightness
        temperature: atmosphere.sky.temperature !== undefined ? atmosphere.sky.temperature : 10
        fog: atmosphere.sky.fog === true
        thunder: atmosphere.sky.thunder === true
        severe: atmosphere.sky.severe === true
        rainSoon: atmosphere.sky.rainSoon === true
        dayProgress: atmosphere.sky.dayProgress !== undefined ? atmosphere.sky.dayProgress : -1
        nightProgress: atmosphere.sky.nightProgress !== undefined ? atmosphere.sky.nightProgress : -1
        sunGlow: atmosphere.sky.sunGlow || 0
        moonPhase: atmosphere.sky.moonPhase || 0
        season: atmosphere.sky.season || "winter"
        frostSpeed: atmosphere.sky.frostSpeed || 1
        switches: atmosphere.sky.switches || ({})
        musicLevel: atmosphere.musicLevel
        extra: atmosphere.sky
        dropContrast: atmosphere.dropContrast
        rainIntensity: atmosphere.rainIntensity
        windAngle: atmosphere.windAngle
        windSpeed: atmosphere.windSpeed
        cloudiness: atmosphere.cloudiness
    }

    onMasterEnabledChanged: {
        if (!masterEnabled)
            suppressedByApp = false
    }
}
