/*
 * X-Seti - Dec 2026 - Atmosphere: is the KWin helper running?
 *
 * code/window-watch.py keeps Atmosphere's own windows in place and out of the taskbar, and writes
 * a time stamp every 10 seconds. While a window is wanted this checks the stamp, starts the helper
 * when there isn't one, and says "alive" only when it is there, so no window opens without it.
 */
import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support

Item {
    id: helper

    property bool needed: false
    property bool alive: false
    property double startedAt: 0
    property int launches: 0
    property int reads: 0
    property string watcherPath: Qt.resolvedUrl("../../code/window-watch.py").toString().replace(/^file:\/\//, "")

    onNeededChanged: if (!needed) alive = false

    Plasma5Support.DataSource {
        id: io
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            if (sourceName.indexOf("# atmosphere-helper-read") === -1) return
            var st = null
            try { st = JSON.parse((data["stdout"] || "").trim()) } catch (e) {}
            var ok = !!(st && st.t && st.source !== "none" && Date.now() / 1000 - st.t < 40)
            helper.alive = helper.needed && ok
            if (!ok && helper.needed && Date.now() - helper.startedAt > 20000) {
                helper.startedAt = Date.now()
                helper.launches++
                io.connectSource("python3 '" + helper.watcherPath + "' # atmosphere-watch-helper " + helper.launches)
            }
        }
    }
    Timer {
        interval: helper.alive ? 5000 : 1000
        running: helper.needed
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            helper.reads = helper.reads % 8 + 1
            io.connectSource("cat \"${XDG_RUNTIME_DIR:-/tmp}/atmosphere-window.json\" 2>/dev/null # atmosphere-helper-read " + helper.reads)
        }
    }
}
