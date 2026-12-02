/*
 * X-Seti - Dec 2026 - Atmosphere wallpaper
 *
 * Your picture as the desktop background, with the live weather from the Atmosphere weather
 * widget drawn on it: rain on glass (drops that bend the picture, frost, condensation, channels
 * wiped by running drops), streak rain, snow, wind, sunshine and midnight dimming.
 * Desktop icons, widgets and panels sit on top, so they stay sharp.
 *
 * The widget writes the weather to $XDG_RUNTIME_DIR/atmosphere-weather.json; this wallpaper
 * reads it every 2 s and writes $XDG_RUNTIME_DIR/atmosphere-wallpaper.json (a heartbeat), so
 * the widget knows not to draw its own full-screen overlay as well.
 * Without the widget (or with its effects off) this is a plain picture wallpaper.
 */
import QtQuick
import QtQuick.Window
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

    AtmosphereLayers {
        anchors.fill: parent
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
    }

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
        }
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
            + "cat \"$d/atmosphere-dynamic-image\" 2>/dev/null # atmosphere-wallpaper-read")
    }
}
