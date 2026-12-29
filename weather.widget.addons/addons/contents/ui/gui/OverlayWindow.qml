/*
 * X-Seti - Dec 2026 - Atmosphere: the one window above the others
 *
 * Snow, ice and water on the windows (SnowCaps.qml) and the wet screen when idle (IdleWet.qml)
 * are drawn in here together. The window is transparent, click-through and full screen, and is
 * only open while one of them has something to show. The KWin script in code/window-watch.py
 * finds it by its title, keeps it on top and out of the taskbar, and gives the keyboard back to
 * the window you were using; without that helper it stays closed.
 */
import QtQuick
import QtQuick.Window

Window {
    id: overlay

    property bool contentShowing: false     // something in here has something to show
    property bool helperAlive: false        // from HelperWatch.qml
    property bool held: false               // stays a little longer, so light showers don't open and close it
    readonly property bool wantsHelper: contentShowing || held

    title: "Weather Atmosphere Overlay"
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
           | Qt.WindowTransparentForInput
    x: Screen.virtualX
    y: Screen.virtualY
    width: Screen.width
    height: Screen.height
    visible: wantsHelper && helperAlive

    onContentShowingChanged: {
        if (contentShowing) { held = true; holdTimer.stop() }
        else holdTimer.restart()
    }
    Timer { id: holdTimer; interval: 30000; onTriggered: overlay.held = false }
}
