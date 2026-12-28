/*
 * X-Seti - Dec 2026 - Atmosphere: dim the desktop icons at night
 *
 * The Atmosphere wallpaper darkens and blurs the picture at night, but Plasma draws the desktop
 * icons on top of the wallpaper, where it can't reach. This is a faint, click-through, full-screen
 * layer that the KWin script in code/window-watch.py keeps just above the desktop and below every
 * window (title "Weather Atmosphere Dim"): the icons dim a little with the night; windows and
 * panels don't. The moon and stars are drawn here, on top of the dimming, so they stay bright
 * (the wallpaper leaves them out while this layer is in use). The window only exists while
 * there's something to dim.
 */
import QtQuick
import QtQuick.Window
import org.kde.plasma.plasma5support as Plasma5Support

Window {
    id: layer

    property bool wanted: false            // effects on and the Atmosphere wallpaper in use
    property real amount: 0.3              // 0..1 at the darkest of the night (setting)
    property real nightDepth: 0            // 0 day .. 1 night
    readonly property real dim: wanted ? amount * nightDepth : 0
    // for the moon and stars
    property var skyInfo: ({})
    property bool isDaytime: false
    property bool isClearSky: false
    property bool wet: false
    property bool moonStarsOn: true

    property double watcherStartedAt: 0
    property int launches: 0
    property string watcherPath: Qt.resolvedUrl("../../code/window-watch.py").toString().replace(/^file:\/\//, "")

    title: "Weather Atmosphere Dim"
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnBottomHint | Qt.WindowDoesNotAcceptFocus
           | Qt.WindowTransparentForInput
    x: Screen.virtualX
    y: Screen.virtualY
    width: Screen.width
    height: Screen.height
    // The window stays mapped while the feature is on and only its contents come and go:
    // mapping or unmapping a full-screen window makes KWin move the keyboard focus.
    visible: wanted
    Binding { target: layer.contentItem; property: "visible"; value: shade.opacity > 0.01 }

    Rectangle {
        id: shade
        anchors.fill: parent
        color: "#01030a"
        opacity: layer.dim
        Behavior on opacity { NumberAnimation { duration: 4000 } }
    }

    // the moon and stars, above the dimming so they stay bright (nothing else of the sky)
    SkyLayers {
        anchors.fill: parent
        part: "back"
        masterEnabled: layer.wanted && layer.dim > 0.01
        particlesEnabled: false
        isRaining: layer.wet
        isClearSky: layer.isClearSky
        isDaytime: layer.isDaytime
        nightDepth: layer.nightDepth
        cloudiness: layer.skyInfo.cloudiness || 0
        fog: layer.skyInfo.fog === true
        nightProgress: layer.skyInfo.nightProgress !== undefined ? layer.skyInfo.nightProgress : -1
        dayProgress: layer.skyInfo.dayProgress !== undefined ? layer.skyInfo.dayProgress : -1
        moonPhase: layer.skyInfo.moonPhase || 0
        moonPos: layer.skyInfo.moon || null
        lunar: layer.skyInfo.lunarEclipse || null
        horizonY: (layer.skyInfo.switches || {}).skyHorizon !== undefined ? layer.skyInfo.switches.skyHorizon : 0.70
        zenithY: (layer.skyInfo.switches || {}).skyTop !== undefined ? layer.skyInfo.switches.skyTop : 0.08
        moonScale: (layer.skyInfo.switches || {}).moonScale !== undefined ? layer.skyInfo.switches.moonScale : 1
        starScale: (layer.skyInfo.switches || {}).starScale !== undefined ? layer.skyInfo.switches.starScale : 1
        starEvery: (layer.skyInfo.switches || {}).starEvery !== undefined ? layer.skyInfo.switches.starEvery : 0.5
        moonHalo: (layer.skyInfo.switches || {}).moonHalo !== undefined ? layer.skyInfo.switches.moonHalo : 1
        fast: (layer.skyInfo.switches || {}).fast === true
        fogOn: false; sunOn: false; skyTintOn: false; seasonOn: false; rainSoonOn: false
        moonOn: layer.moonStarsOn
    }

    // the KWin helper puts this window in place; start it if it isn't running
    Plasma5Support.DataSource {
        id: io
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            if (sourceName.indexOf("# atmosphere-dim-read") === -1) return
            var st = null
            try { st = JSON.parse((data["stdout"] || "").trim()) } catch (e) {}
            if ((!st || !st.t || Date.now() / 1000 - st.t > 40) && Date.now() - layer.watcherStartedAt > 20000) {
                layer.watcherStartedAt = Date.now()
                layer.launches++
                io.connectSource("python3 '" + layer.watcherPath + "' # atmosphere-watch-dim " + layer.launches)
            }
        }
    }
    Timer {
        interval: 10000
        running: layer.dim > 0.01
        repeat: true
        triggeredOnStart: true
        onTriggered: io.connectSource("cat \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-window.json\" 2>/dev/null # atmosphere-dim-read")
    }
}
