/*
 * Copyright 2015  Martin Kotelnik <clearmartin@seznam.cz>
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License as
 * published by the Free Software Foundation; either version 2 of
 * the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http: //www.gnu.org/licenses/>.
 */
import QtQuick
import QtQuick.Window
import QtQml.Models
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import Qt5Compat.GraphicalEffects
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import "../code/unit-utils.js" as UnitUtils
import "../code/icons.js" as IconTools
import "../code/weatherMapping.js" as WeatherMap
import QtQuick.Effects

Item {
    visible: true
    width: imageWidth
    height: imageHeight + labelHeight// Day Label + Time Label

    property int widgetWidth: main.widgetWidth
    property int widgetHeight: main.widgetHeight
    property int hourSpanOm: main.hourSpanOm
    property int imageWidth: widgetWidth - (labelWidth * 2) // 800 950
    property int imageHeight: widgetHeight  - (labelHeight * 1.75) - cloudarea - windarea
    property int labelWidth: textMetrics.width
    property int labelHeight: textMetrics.height

    property int mgAxisFontSize: main.mgAxisFontSize
    property int mgPressureFontSize: main.mgPressureFontSize
    property int mgHoursFontSize: main.mgHoursFontSize
    property int mgTrailingZeroesFontSize: main.mgTrailingZeroesFontSize

    // property bool tempLabelVisible: plasmoid.configuration.tempLabelVisible
    // property bool pressureLabelVisible: plasmoid.configuration.pressureLabelVisible
    property int tempLabelPosition: plasmoid.configuration.tempLabelPosition
    property int pressureLabelPosition: plasmoid.configuration.pressureLabelPosition
    // property bool precLabelVisChoice: plasmoid.configuration.precLabelVisChoice

    property int cloudarea: 0
    property int windarea: 28

    property bool meteogramModelChanged: main.meteogramModelChanged

    property int temperatureYGridCount: 21   // Number of vertical grid Temperature elements
    property double temperatureIncrementDegrees: 0 // Major Step - How much each Temperature grid element rises by in Degrees
    property double temperatureIncrementPixels: imageHeight / (temperatureYGridCount - 1)  // Major Step - How much each Temperature grid element rises by in Pixels

    property int pressureSizeY: 101     // Number of virtual grid Pressure Elements
    property int pressureMultiplier: Math.round((pressureSizeY - 1) / (temperatureYGridCount - 1)) // Major Step - How much each Pressure grid element rises by in HPa

    property int pressureOffsetY: -950 // Move Pressure Graph down by 950
    property double pressureMultiplierY: imageHeight / (pressureSizeY - 1)// Major Step - How much each Pressure grid element rises by in Pixels
    // property double topBottomCanvasMargin: (imageHeight / temperatureYGridCount) * 0.5

    property int dataArraySize: 2

    property bool textColorLight: ((Kirigami.Theme.textColor.r + Kirigami.Theme.textColor.g + Kirigami.Theme.textColor.b) / 3) > 0.5
    // colour scheme: "colourful" (default) - colours that carry meaning: temperature from icy blue to
    // red, humidity from dry to damp, rain by intensity, wind by strength, icons by the weather, night
    // hours tinted - or "theme" (the Plasma theme's colours). Any colour picked in the settings wins.
    property bool colourful: (plasmoid.configuration.mgScheme || "colourful") === "colourful"
    property color nightTint: Qt.rgba(0.30, 0.42, 1.0, 0.07)
    // colours: each can be set in the settings (Meteogram); empty = the scheme's colour
    property color gridColor: plasmoid.configuration.mgGridColour ? plasmoid.configuration.mgGridColour
                              : colourful ? Qt.rgba(0.55, 0.66, 0.90, 0.32)
                              : (textColorLight ? Qt.tint(Kirigami.Theme.textColor, '#80000000') : Qt.tint(Kirigami.Theme.textColor, '#80FFFFFF'))
    property color gridColorHighlight: plasmoid.configuration.mgDayLineColour ? plasmoid.configuration.mgDayLineColour
                              : colourful ? Qt.rgba(0.50, 0.82, 1.0, 0.75)
                              : (textColorLight ? Qt.tint(Kirigami.Theme.textColor, '#50000000') : Qt.tint(Kirigami.Theme.textColor, '#50FFFFFF'))
    property color gridColorBrightHighlight: textColorLight ? Qt.tint(Kirigami.Theme.textColor, '#25000000') : Qt.tint(Kirigami.Theme.textColor, '#25FFFFFF')
    property color pressureColor: plasmoid.configuration.mgPressureColour || (colourful ? "#c8a2ff" : Kirigami.Theme.positiveTextColor)   // lavender: clear of the temperature greens
    property color temperatureWarmColor: plasmoid.configuration.mgTempWarmColour || Kirigami.Theme.negativeTextColor
    property color temperatureColdColor: plasmoid.configuration.mgTempColdColour || Kirigami.Theme.activeTextColor
    property color dewColor: plasmoid.configuration.mgDewColour || "#3cb8c8"
    property color dampColor: plasmoid.configuration.mgDampColour || "#6aa8ff"
    property color humidityColor: plasmoid.configuration.mgHumidityColour || dewColor
    property color axisColor: plasmoid.configuration.mgAxisColour || Kirigami.Theme.textColor
    property color hourColor: plasmoid.configuration.mgHourColour || Kirigami.Theme.textColor
    property color iconColor: plasmoid.configuration.mgIconColour || Kirigami.Theme.textColor
    property color precTextColor: plasmoid.configuration.mgPrecTextColour || (colourful ? "#9fd0ff" : Kirigami.Theme.textColor)
    property color dayNameColor: plasmoid.configuration.mgHourColour || (colourful ? "#7fd3ff" : Kirigami.Theme.textColor)

    // ---- colours from values (colourful scheme) ----
    // a smooth blend along a list of [value, "#rrggbb"] stops
    function ramp(stops, v) {
        if (!isFinite(v)) return Qt.color(stops[0][1])
        if (v <= stops[0][0]) return Qt.color(stops[0][1])
        for (var i = 1; i < stops.length; i++) {
            if (v <= stops[i][0]) {
                var a = Qt.color(stops[i - 1][1]), b = Qt.color(stops[i][1])
                var t = (v - stops[i - 1][0]) / (stops[i][0] - stops[i - 1][0])
                return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
            }
        }
        return Qt.color(stops[stops.length - 1][1])
    }
    // blue (freezing) - green (mild) - yellow (warm) - orange - red (hot)
    readonly property var tempStops: [[-10, "#2f5bff"], [0, "#3ea0ff"], [7, "#3fcf8e"], [12, "#7fd855"], [17, "#f2e14a"],
                                      [23, "#ff9a3c"], [30, "#ff3f4f"]]
    // temperature (degrees C, as the model holds it)
    function tempColour(t) { return ramp(tempStops, t) }
    function humidityColour(h) {
        if (plasmoid.configuration.mgHumidityColour || !colourful) return humidityColor
        return ramp([[40, "#e8b65a"], [60, "#b7d36b"], [75, "#5fd0b8"], [88, "#4fb6e8"], [97, "#7a8dff"]], h)
    }
    // rain in mm per hour
    function rainColourFor(mm) {
        if (plasmoid.configuration.mgRainColour || !colourful) return rainColor
        return ramp([[0.1, "#7cc4ff"], [1, "#3d8bff"], [3, "#6b5cff"], [6, "#c04dff"]], mm)
    }
    // wind in m/s
    function windColour(ms) {
        if (plasmoid.configuration.mgWindColour) return plasmoid.configuration.mgWindColour
        return ramp([[2, "#7fdc8a"], [5, "#c7dc5a"], [8, "#ffc247"], [12, "#ff8a3d"], [17, "#ff4d5a"]], ms)
    }
    readonly property bool windTinted: colourful || !!plasmoid.configuration.mgWindColour
    // weather icons by what the weather is
    function iconColourFor(code, night) {
        if (plasmoid.configuration.mgIconColour || !colourful) return iconColor
        var e = WeatherMap.effectInfo(code, currentPlace.providerId)
        if (e.thunder) return "#c59bff"
        if (e.kind === "snow" || e.sleet || e.hail) return "#d9f4ff"
        if (e.kind === "rain") return "#62b6ff"
        if (e.fog) return "#b9c2cc"
        if (e.clear) return night ? "#d4dcff" : "#ffd34d"
        return night ? "#aab6d8" : "#e3ebf5"
    }
    function hourColourFor(day) {
        if (plasmoid.configuration.mgHourColour || !colourful) return hourColor
        return day ? "#ffd98a" : "#9fb4ff"
    }
    function axisColourFor(t) {
        if (plasmoid.configuration.mgAxisColour || !colourful) return axisColor
        return tempColour(t)
    }
    // the temperature line: a gradient by temperature (colourful, unless a line colour was picked)
    readonly property bool tempGradient: colourful && !plasmoid.configuration.mgTempWarmColour && !plasmoid.configuration.mgTempColdColour
    function tempY(t) { return (temperatureYGridCount - (t + temperatureIncrementDegrees)) * temperatureIncrementPixels }
    function tempStroke(ctx, flat) {
        if (!tempGradient) return flat
        var top = tempY(40), bottom = tempY(-20)
        var g = ctx.createLinearGradient(0, top, 0, bottom)
        for (var i = 0; i < tempStops.length; i++) {
            var p = (tempY(tempStops[i][0]) - top) / (bottom - top)
            if (p >= 0 && p <= 1) g.addColorStop(p, tempStops[i][1])
        }
        return g
    }
    // line widths, and whether the dew point, humidity numbers and damp-air shading are shown
    property int tempLineWidth: plasmoid.configuration.mgTempWidth || 2
    property int pressureLineWidth: plasmoid.configuration.mgPressureWidth || 1
    property int dewLineWidth: plasmoid.configuration.mgDewWidth || 2
    property bool showDewPoint: plasmoid.configuration.mgShowDewPoint !== false
    property bool showHumidity: plasmoid.configuration.mgShowHumidity !== false
    property bool showDamp: plasmoid.configuration.mgShowDamp !== false
    property bool showTempBar: plasmoid.configuration.mgShowTempBar !== false
    // dew point and damp air are worked out per sample in buildCurves() and drawn by dewCanvas
    property var dewXs: []
    property var dewYs: []
    property var tempYs: []
    property var spreads: []
    // a change of colour, width or what's shown repaints the curves
    readonly property string paintKey: [gridColor, pressureColor, temperatureWarmColor, temperatureColdColor, dewColor, dampColor,
                                        tempLineWidth, pressureLineWidth, dewLineWidth, showDewPoint, showDamp, tempGradient,
                                        temperatureIncrementDegrees].join()
    onPaintKeyChanged: repaintCanvas()
    property color rainColor: plasmoid.configuration.mgRainColour || Kirigami.Theme.linkColor // textColorLight ? Qt.tint(Kirigami.Theme.linkColor, '#25FFFFFF') : Qt.tint(Kirigami.Theme.linkColor, '#50000000')


    property int precipitationFontPixelSize: 8
    property int precipitationHeightMultiplier: 15
    property int precipitationLabelMargin: 8
    // property bool precLabelVisible: counter > 0

    property double sampleWidth: imageWidth / (meteogramModel.count - 1)

    property int temperatureType: main.temperatureType
    property int timezoneType: main.timezoneType
    property int pressureType: main.pressureType
    property int windSpeedType: main.windSpeedType
    property int precType: main.precType

    onMeteogramModelChangedChanged: {
        dbgprint2('METEOGRAM changed')
        buildMetogramData()
        processMeteogramData()
        buildCurves()
    }

    onWidgetWidthChanged: {
        dbgprint2('WIDTH changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }

    onWidgetHeightChanged: {
        dbgprint2('WIDTH changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }

    onHourSpanOmChanged: {
        dbgprint2('Hour Span changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }

    onTemperatureTypeChanged: {
        dbgprint2('TemperatureType changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }

    onTimezoneTypeChanged: {
        dbgprint2('TimezoneType changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }

    onPressureTypeChanged: {
        dbgprint2('PressureType changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }

    onPrecTypeChanged: {
        dbgprint2('PrecType changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }

    onWindSpeedTypeChanged: {
        dbgprint2('WindSpeedType changed')
        loadingData.failedAttemptCount = 0
        main.loadDataFromInternet()
    }


    ListModel {
        id: verticalGridModel
    }
    ListModel {
        id: hourGridModel
    }
    ListModel {
        id: bufferGridModel
    }
    ListModel {
        id: actualWeatherModel
    }
    ListModel {
        id: nextDaysModel
    }

    TextMetrics {
        id: textMetrics
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: 11
        text: "999999"
    }

    Item {
        id: meteogram
        width: imageWidth + (labelWidth * 2)
        height: imageHeight + (labelHeight) + cloudarea + windarea
    }

    Rectangle {
        id: bufferArea
        width: imageWidth
        height: imageHeight + 54 //54
        anchors.top: meteogram.top
        anchors.left: meteogram.left
        anchors.leftMargin: labelWidth
        anchors.rightMargin: labelWidth
        anchors.topMargin: labelHeight  + cloudarea
        border.color:gridColor
        color: "transparent"
    }

    Rectangle {
        id: graphArea
        width: imageWidth
        height: imageHeight
        anchors.top: meteogram.top
        anchors.left: meteogram.left
        anchors.leftMargin: labelWidth
        anchors.rightMargin: labelWidth
        anchors.topMargin: labelHeight  + cloudarea + 27
        border.color:gridColor
        color: "transparent"
    }

    ListView {
        id: horizontalLines1
        model: verticalGridModel
        anchors.fill: graphArea
        interactive: false
        delegate: Item {
            height: graphArea.height / (temperatureYGridCount - 1)
            width: imageWidth
            visible:  num % 2 === 0

            Rectangle {
                id: gridLine
                width: parent.width
                height: 1
                color: gridColor
            }
            PlasmaComponents.Label {
                text: UnitUtils.getTemperatureNumberExt(-temperatureIncrementDegrees + (temperatureYGridCount - num), temperatureType)
                color: axisColourFor(-temperatureIncrementDegrees + (temperatureYGridCount - num))
                height: labelHeight
                width: labelWidth
                horizontalAlignment: Text.AlignRight
                anchors.left: gridLine.left
                anchors.top: gridLine.top
                anchors.leftMargin: -labelWidth - 6
                anchors.topMargin: -labelHeight / 2
                font.pixelSize: mgAxisFontSize
                font.pointSize: -1
            }
            PlasmaComponents.Label {
                text: String(UnitUtils.getPressureNumber((pressureSizeY - 1 - num * pressureMultiplier) -pressureOffsetY, pressureType))
                height: labelHeight
                width: labelWidth
                anchors.top: gridLine.top
                anchors.topMargin: -labelHeight / 2
                anchors.left: gridLine.right
                anchors.leftMargin: 6
                horizontalAlignment: Text.AlignLeft
                font.pixelSize: mgAxisFontSize
                font.pointSize: -1
                color: pressureColor
            }
        }
    }

    PlasmaComponents.Label {
        text: UnitUtils.getPressureEnding(pressureType)
        height: labelHeight
        width: labelWidth
        horizontalAlignment: Text.AlignLeft //(UnitUtils.getPressureEnding(pressureType).length > 4) ? Text.AlignRight : Text.AlignLeft
        anchors.right: (graphArea.right)
        anchors.rightMargin: pressureType === 2 ? -labelWidth * 1.1 : -labelWidth * 1.15 //textMetrics.width
        visible: pressureLabelPosition === 2 ? false : true
        font.pixelSize: mgAxisFontSize
        font.pointSize: -1
        color: pressureColor
        anchors.bottom: pressureLabelPosition === 0 ? bufferArea.top : bufferArea.bottom //graphArea.top
        anchors.bottomMargin: pressureLabelPosition === 0 ? -labelHeight : 0 //6
    }

    PlasmaComponents.Label {
        text: temperatureType === 0 ? "°C" : temperatureType === 1 ? "°F" : "K"
        height: labelHeight
        width: labelWidth
        horizontalAlignment: Text.AlignRight //(UnitUtils.getPressureEnding(pressureType).length > 4) ? Text.AlignRight : Text.AlignLeft
        anchors.left: graphArea.left
        anchors.leftMargin: -labelWidth * 1.15 //textMetrics.width
        visible: tempLabelPosition === 2 ? false : true
        font.pixelSize: mgAxisFontSize
        font.pointSize: -1
        color: axisColor
        anchors.top: tempLabelPosition === 1 ? bufferArea.bottom : bufferArea.top //graphArea.top
        anchors.topMargin: tempLabelPosition === 1 ? -labelHeight : 0 //6
        // anchors.bottom: bufferArea.top //graphArea.top
        // anchors.bottomMargin: -labelHeight //6
    }

    // the temperature colour bar: down the left edge of the graph, each height the colour the
    // temperature line takes there (blue, green, yellow, orange, red)
    Canvas {
        id: tempBar
        z: 2
        visible: tempGradient && showTempBar
        anchors.top: graphArea.top
        anchors.bottom: graphArea.bottom
        anchors.right: graphArea.left
        anchors.rightMargin: 1
        width: 4
        readonly property string key: [temperatureIncrementDegrees, height, tempGradient].join()
        onKeyChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            var g = ctx.createLinearGradient(0, 0, 0, height)
            // colour at each pixel row = the colour of the temperature at that height
            for (var k = 0; k <= 16; k++) {
                var y = height * k / 16
                var t = temperatureYGridCount - y / temperatureIncrementPixels - temperatureIncrementDegrees
                g.addColorStop(k / 16, tempColour(t))
            }
            ctx.fillStyle = g
            ctx.fillRect(0, 0, width, height)
        }
    }

    // "RH%" beside the humidity numbers, under the temperature unit
    PlasmaComponents.Label {
        text: "RH%"
        anchors.top: bufferArea.top
        anchors.topMargin: 13
        anchors.right: graphArea.left
        anchors.rightMargin: 6
        font.pixelSize: Math.max(8, mgAxisFontSize - 2)
        font.pointSize: -1
        color: humidityColor
        visible: showHumidity
    }

    // a small key for the dew point line and damp-air shading, top right inside the graph
    Rectangle {
        z: 2
        anchors.top: graphArea.top
        anchors.right: graphArea.right
        anchors.margins: 3
        visible: showDewPoint || showDamp
        width: keyRow.implicitWidth + 8
        height: keyRow.implicitHeight + 4
        radius: 3
        color: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 0.6)
        Row {
            id: keyRow
            anchors.centerIn: parent
            spacing: 4
            Rectangle { visible: showDewPoint; width: 12; height: dewLineWidth; color: dewColor; anchors.verticalCenter: parent.verticalCenter }
            PlasmaComponents.Label { visible: showDewPoint; text: i18n("dew point"); color: dewColor; font.pixelSize: 9; font.pointSize: -1 }
            Item { visible: showDewPoint && showDamp; width: 4; height: 1 }
            Rectangle { visible: showDamp; width: 10; height: 8; color: Qt.rgba(dampColor.r, dampColor.g, dampColor.b, 0.45); anchors.verticalCenter: parent.verticalCenter }
            PlasmaComponents.Label { visible: showDamp; text: i18n("damp air"); color: dampColor; font.pixelSize: 9; font.pointSize: -1 }
        }
    }

    ListView {
        id: hourGrid
        model: hourGridModel
        property double hourItemWidth: hourGridModel.count === 0 ? 0 : imageWidth / (hourGridModel.count - 1)
        anchors.fill: bufferArea
        anchors.leftMargin: 1
        anchors.rightMargin : 1
        interactive: false
        orientation: ListView.Horizontal
        delegate: Item {
            height: labelHeight
            width: hourGrid.hourItemWidth

            property int hourFrom: dateFrom.getHours()
            property string hourFromStr: UnitUtils.getHourText(hourFrom, twelveHourClockEnabled)
            property string hourFromEnding: twelveHourClockEnabled ? UnitUtils.getAmOrPm(hourFrom) : '00'
            property bool dayBegins: hourFrom === 0
            property bool hourVisible: hourFrom % 2 === 0
            property bool textVisible: hourVisible && index < hourGridModel.count-1
            property int timePeriod: isDaytime ? 0 : 1

            property double precAvg: parseFloat(precipitationAvg) || 0

            property string precAvgStr: precipitationFormat(precAvg)

            // night hours: a faint blue wash behind the graph (colourful scheme)
            Rectangle {
                x: 0
                anchors.top: parent.top
                anchors.topMargin: 27
                width: parent.width
                height: imageHeight
                color: nightTint
                visible: colourful && !isDaytime && index < hourGridModel.count - 1
                z: -1
            }

            Rectangle {
                id: verticalLine
                width: dayBegins ? 2 : 1
                height: bufferArea.height //imageHeight
                color: dayBegins ? gridColorHighlight : gridColor
                visible: hourVisible
                anchors.leftMargin: labelWidth
                anchors.top: parent.top
            }
            anchors.leftMargin: labelWidth

            PlasmaComponents.Label {
                id: hourText
                text: hourFromStr
                color: hourColourFor(isDaytime)
                verticalAlignment: Text.AlignBottom
                horizontalAlignment: Text.AlignHCenter
                height: labelHeight
                width: hourGrid.hourItemWidth
                anchors.top: verticalLine.bottom
                anchors.topMargin: 2
//                anchors.horizontalCenter: verticalLine.left
                anchors.horizontalCenter: verticalLine.horizontalCenter
                font.pixelSize: mgHoursFontSize //10 11
                font.pointSize: -1
                // font.family: "Neuropol X Cd Sb"
                visible: textVisible
            }

            PlasmaComponents.Label {
                text: hourFromEnding
                color: hourColourFor(isDaytime)
                verticalAlignment: Text.AlignTop
                horizontalAlignment: Text.AlignLeft
                anchors.top: hourText.top
                anchors.left: hourText.right
                font.pixelSize: mgTrailingZeroesFontSize //5 6
                font.pointSize: -1
                visible: textVisible
            }
            function windFrom(rotation) {
                rotation = (Math.round( rotation / 22.5 ) * 22.5)
                rotation = (rotation >= 180) ? rotation - 180 : rotation + 180
                return rotation
            }
            function windStrength(windspeed,themecolor) {
                var img = "../images/"
                img += (themecolor) ? "light" : "dark"
                img += Math.min(5,Math.trunc(windspeed / 5) + 1)
                return img
            }
            function precipitationFormat(precFloat) {
                if (precFloat >= 0.1) {
                    var result = Math.round(precFloat * 10) / 10
                    return String(result)
                }
                return ''
            }

            Item {
                id: windspeedAnchor
                width: parent.width
                height: 32
                anchors.top: hourText.bottom
                anchors.left: hourText.left

                ToolTip{
                    id: windspeedhover
                    text: (index % 2 == 1) ? UnitUtils.getWindSpeedText(windSpeedMps, windSpeedType) : ""
                    padding: 4
                    x: windspeedAnchor.width + 6
                    y: (windspeedAnchor.height / 2)
                    opacity: 1
                    visible: false
                }

                Image {
                    id: wind
                    source: windStrength(windSpeedMps,textColorLight)
                    anchors.horizontalCenter: parent.horizontalCenter
                    rotation: windFrom(windDirection)
                    anchors.top: windspeedAnchor.top
                    width: 16
                    height: 16
                    fillMode: Image.PreserveAspectFit
                    // coloured by strength (colourful scheme, or a colour picked in the settings)
                    layer.enabled: windTinted
                    layer.effect: MultiEffect {
                        colorization: 1.0
                        colorizationColor: windColour(windSpeedMps)
                        brightness: 0.25
                    }
                    visible: (index % 2 == 1) && (index < hourGridModel.count-1)
                    anchors.leftMargin: -9 //-8
                    anchors.topMargin: 1
                    anchors.left: parent.left
                    //                    visible: ((windDirection > 0) || (windSpeedMps > 0)) && (! textVisible) && (index > 0) && (index < hourGridModel.count-1)
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true

                    onEntered: {
                        windspeedhover.visible = (windspeedhover.text.length > 0)
                    }

                    onExited: {
                        windspeedhover.visible = false
                    }
                }
            }
            // relative humidity (%) every two hours, in the band above the grid; a droplet when the air is
            // damp (90% or more, or within 2 degrees of its dew point)
            Row {
                anchors.top: parent.top
                anchors.topMargin: 13
                anchors.horizontalCenter: verticalLine.horizontalCenter
                spacing: 1
                visible: showHumidity && textVisible && index > 0 && isFinite(humidity)
                readonly property bool damp: humidity >= 90 || (isFinite(dewPoint) && temperature - dewPoint <= 2)
                PlasmaComponents.Label {
                    text: ""
                    font.family: 'weathericons'
                    font.pixelSize: 9
                    font.pointSize: -1
                    color: dampColor
                    visible: parent.damp
                }
                PlasmaComponents.Label {
                    text: Math.round(humidity)
                    color: humidityColour(humidity)
                    font.pixelSize: Math.max(8, mgHoursFontSize - 1)
                    font.pointSize: -1
                }
            }

            PlasmaComponents.Label {
                id: dayTest
                text: Qt.locale().dayName(dateFrom.getDay(), Locale.LongFormat)
                color: dayNameColor
                height: labelHeight
                anchors.top: parent.top
                anchors.topMargin: -labelHeight
                anchors.left: parent.left
                anchors.leftMargin: parent.width / 2
                font.pixelSize: 11
                font.pointSize: -1
                visible: dayBegins && canShowDay
            }

            Rectangle {
                id: precipitationMaxRect
                width: parent.width
                height: Math.min((precAvg * precipitationHeightMultiplier) + (precAvg > 0 && index < 2 ? (precipitationLabelLeft.height - 4) : 0), 90)
                // height: ((precMax < precAvg ? precAvg : precMax) * precipitationHeightMultiplier) + (precAvg > 0 || precMax > 0 ? (precipitationLabelLeft.height - 4) : 0)
                color: rainColourFor(precAvg)
                anchors.left: verticalLine.left
                anchors.bottom: verticalLine.bottom
                anchors.bottomMargin: 1 // precipitationLabelMargin
                visible: index < (hourGridModel.count - 1)
            }

            PlasmaComponents.Label {
                id: precipitationUnits
                width: parent.width
                color: precTextColor
                text: precAvgStr // precType === 1 ? (precMaxInchStr || precAvgInchStr) : (precMaxStr || precAvgStr)
                verticalAlignment: Text.AlignBottom
                horizontalAlignment: Text.AlignHCenter
                anchors.bottom: precipitationMaxRect.top
                anchors.horizontalCenter: precipitationMaxRect.horizontalCenter
                font.pixelSize: precipitationFontPixelSize
                font.pointSize: -1
                //visible: true // precType === 1 ? precVisibleInch : precLabelVisible
            }

            PlasmaComponents.Label {
                font.pixelSize: 14
                font.pointSize: -1
                width: parent.width
                anchors.top: parent.top
                anchors.topMargin: (temperatureYGridCount - (temperature + temperatureIncrementDegrees)) * temperatureIncrementPixels - font.pixelSize * 2.5 + 32
                anchors.left: verticalLine.left
                // anchors.leftMargin: currentPlace.providerId === 'om' ? (-8 + (Math.abs(currentPlace.timezoneOffset / 3600) * 0.5)) : -8
                anchors.leftMargin: currentPlace.providerId === 'om' ? -4 : -8
                z: 999
                font.family: 'weathericons'
                color: iconColourFor(iconName, timePeriod === 1)
                text: (differenceHours === 1 && textVisible) || index === hourGridModel.count-1 || index === 0 || iconName === '' ? '' : IconTools.getIconCode(iconName, currentPlace.providerId, timePeriod)
                visible: iconName != "\uf07b" && (hourIcon.name === "" || hourIcon.status === Image.Error)
                id: iconGlyph
            }
            // the same, as a colour picture (Settings > Appearance > Icon style)
            Image {
                id: hourIcon
                readonly property string name: iconGlyph.text === "" ? ""
                                               : IconTools.getStyledIcon(plasmoid.configuration.iconStyle, iconName, currentPlace.providerId, timePeriod)
                source: name
                visible: name !== ""
                width: 24; height: 24
                sourceSize: Qt.size(48, 48)
                smooth: true
                z: 999
                anchors.horizontalCenter: verticalLine.horizontalCenter
                // stays inside the graph when the temperature is near the top
                y: Math.max(28, (temperatureYGridCount - (temperature + temperatureIncrementDegrees)) * temperatureIncrementPixels - 3)
            }
        }

        Item {
            id: precipitationLabelContainer
            anchors.left: hourGrid.left //graphArea.left
            anchors.bottom: hourGrid.bottom //bufferArea.bottom
            anchors.bottomMargin: precType === 1 ? precipitationLabelLeft.height - 1 :  precipitationLabelLeft.height - 2
            // anchors.leftMargin: -1
            visible: false //precLabelVisChoice //&& precLabelVisible


            Rectangle {
                id: precipitationLabelRect
                width: precipitationLabelLeft.width + 4
                height: precType === 1 ? precipitationLabelLeft.height - 1 : precipitationLabelLeft.height - 2 // labelHeight / 1.8
                color: rainColor
                // z: -1
                // anchors.leftMargin: -2
                // anchors.bottomMargin: -2
                // anchors.bottomMargin: -2
            }

            PlasmaComponents.Label {
                id: precipitationLabelLeft
                text: precType === 1 ? "in" : "mm" // precipitationPresent() //"mm"
                anchors.horizontalCenter: precipitationLabelRect.horizontalCenter
                anchors.verticalCenter: precipitationLabelRect.verticalCenter
                // anchors.bottomMargin: 2
                font.pixelSize: precipitationFontPixelSize
                font.pointSize: -1
                // font.bold: true
            }

            DropShadow {
                anchors.fill: precipitationLabelLeft
                radius: 3
                samples: 16
                spread: 0.8
                fast: true
                color: Kirigami.Theme.backgroundColor
                source: precipitationLabelLeft
                visible: precipitationLabelLeft.visible
            }
        }
    }

    Item {
        z: 1
        id: canvases
        anchors.fill: graphArea // graphArea
        anchors.top: graphArea.top
        anchors.bottom: graphArea.bottom
        clip: true
        Canvas {
            id: meteogramCanvasPressure
            anchors.fill: parent
            contextType: '2d'

            Path {
                id: pressurePath
                startX: 0
            }

            onPaint: {
                var ctx=getContext("2d")
                if (ctx !== null) {
                    ctx.clearRect(0, 0, width, height)
                    ctx.clearRect(0, 0, width, height)

                    ctx.strokeStyle = pressureColor
                    ctx.lineWidth = pressureLineWidth
                    ctx.path = pressurePath
                    ctx.stroke()
                }
            }
        }

        // dew point (a line) and damp air: where the air is within ~2.5 degrees of its dew point (near
        // saturation: mist, dew, fog, condensation), the gap between temperature and dew point is shaded
        Canvas {
            id: dewCanvas
            anchors.fill: parent
            contextType: '2d'
            onPaint: {
                var ctx = getContext("2d")
                if (ctx === null) return
                ctx.clearRect(0, 0, width, height)
                var xs = dewXs, ds = dewYs, ts = tempYs, sp = spreads
                if (!xs || xs.length < 2) return
                if (showDamp) {
                    for (var i = 0; i < xs.length - 1; i++) {
                        if (!isFinite(ds[i]) || !isFinite(ds[i + 1])) continue
                        var s = (sp[i] + sp[i + 1]) / 2
                        if (!(s < 2.5)) continue
                        var a = Math.min(0.45, (2.5 - Math.max(0, s)) / 2.5 * 0.45 + 0.08)
                        ctx.fillStyle = Qt.rgba(dampColor.r, dampColor.g, dampColor.b, a)
                        ctx.beginPath()
                        ctx.moveTo(xs[i], ts[i]); ctx.lineTo(xs[i + 1], ts[i + 1])
                        // at least a few pixels tall, so damp air shows even when the lines touch
                        ctx.lineTo(xs[i + 1], Math.max(ds[i + 1], ts[i + 1] + 4)); ctx.lineTo(xs[i], Math.max(ds[i], ts[i] + 4))
                        ctx.closePath()
                        ctx.fill()
                    }
                }
                if (showDewPoint) {
                    ctx.strokeStyle = dewColor
                    ctx.lineWidth = dewLineWidth
                    ctx.beginPath()
                    var started = false
                    for (var j = 0; j < xs.length; j++) {
                        if (!isFinite(ds[j])) { started = false; continue }
                        if (!started) { ctx.moveTo(xs[j], ds[j]); started = true; continue }
                        // smooth: a curve through the midpoints
                        var mx = (xs[j - 1] + xs[j]) / 2, my = (ds[j - 1] + ds[j]) / 2
                        ctx.quadraticCurveTo(xs[j - 1], ds[j - 1], mx, my)
                        if (j === xs.length - 1) ctx.lineTo(xs[j], ds[j])
                    }
                    ctx.stroke()
                }
            }
        }

        Canvas {
            id: meteogramCanvasWarmTemp
            anchors.top: parent.top
            anchors.topMargin: -parent.anchors.topMargin
            // clip: false
            width: parent.width
            height: bufferArea.height - temperatureIncrementPixels * (temperatureIncrementDegrees - 1) + 0

            onWidthChanged: {

                meteogramCanvasWarmTemp.requestPaint()
            }

            contextType: '2d'

            Path {
                id: temperaturePathWarm
                startX: 0
            }

            onPaint: {
                var ctx=getContext("2d")
                if (ctx !== null) {
                    ctx.clearRect(0, 0, width, height)
                    ctx.strokeStyle = tempStroke(ctx, temperatureWarmColor)
                    ctx.lineWidth = tempLineWidth
                    ctx.path = temperaturePathWarm
                    ctx.stroke()
                }
            }
        }

        Item {

            anchors.fill: parent
            anchors.topMargin: meteogramCanvasWarmTemp.height
            clip: true

            Canvas {
                id: meteogramCanvasColdTemp
                anchors.top: parent.top
                width: imageWidth
                height: imageHeight
                anchors.topMargin: -parent.anchors.topMargin
                contextType: '2d'

                Path {
                    id: temperaturePathCold
                    startX: 0
                }

                onPaint: {
                    var ctx=getContext("2d")
                    if (ctx !== null) {
                        ctx.clearRect(0, 0, width, height)

                        ctx.strokeStyle = tempStroke(ctx, temperatureColdColor)
                        ctx.lineWidth = tempLineWidth
                        ctx.path = temperaturePathCold
                        ctx.stroke()
                    }
                }
            }
        }
    }

    function repaintCanvas() {
        dewCanvas.requestPaint()
        meteogramCanvasWarmTemp.requestPaint()
        meteogramCanvasColdTemp.requestPaint()
        meteogramCanvasPressure.requestPaint()
    }

    function parseISOString(s) {
        var b = s.split(/\D+/)
        return new Date(Date.UTC(b[0], --b[1], b[2], b[3], b[4], b[5], b[6]))
    }

    function buildMetogramData() {
        dbgprint2("buildMetogramData (meteogram)")
        // var counter = 0
        var i = 0
        var precChecker = 0
        var precSum = 0
        const oneHourMs = 3600000
        hourGridModel.clear()

        let offset = 0
        switch (main.timezoneType) {
            case (0):
                offset = dataSource.data["Local"]["timezoneOffset"]
                break;
            case (1):
                offset = 0
                break;
            case (2):
                offset = currentPlace.timezoneOffset
                break;
        }

        while (i < meteogramModel.count) {
            var obj = meteogramModel.get(i)
            var dateFrom = obj.from
            var dateTo = obj.to
            dateFrom.setMinutes(0)
            dateFrom.setSeconds(0)
            dateFrom.setMilliseconds(0)
            var differenceHours = Math.floor((dateTo.getTime() - dateFrom.getTime()) / oneHourMs)
            // dbgprint(dateFrom + "\t" + dateTo + "\t" + differenceHours)
            var differenceHoursMid = Math.ceil(differenceHours / 2) - 1
            var wd = obj.windDirection
            var ws = obj.windSpeedMps
            var ap = obj.pressureHpa
            var airtmp = parseFloat(obj.temperature)
            var icon = obj.iconName
            var prec = precType === 1 ? (obj.precipitationAvg / 25.4) : obj.precipitationAvg

            for (var j = 0; j < differenceHours; j++) {
                // counter = (prec > 0) ? counter + 1 : 0
                var preparedDate = new Date(dateFrom.getTime() + (j * oneHourMs))
                hourGridModel.append({
                                         dateFrom: UnitUtils.convertDate(preparedDate, timezoneType, offset),
                                         iconName: j === differenceHoursMid ? icon : '',
                                         isDaytime: obj.isDaytime,
                                         temperature: airtmp,
                                         precipitationAvg: parseFloat(prec / differenceHours).toFixed(1),
                                         // precipitationLabel: precType === 1 ? "in" : "mm",
                                         // precipitationLabel: (counter === 1) ? precType === 1 ? "in" : "mm" : "",
                                         // precipitationMax: precType === 1 ? parseFloat((prec / differenceHours) / 25.4).toFixed(1) : parseFloat(prec / differenceHours).toFixed(1),
                                         precipitationPresent: true,
                                         canShowDay: true,
                                         canShowPrec: true,
                                         windDirection: parseFloat(wd),
                                         windSpeedMps: parseFloat(ws),
                                         pressureHpa: parseFloat(ap),
                                         humidity: obj.humidity !== undefined ? Number(obj.humidity) : NaN,
                                         dewPoint: obj.dewPoint !== undefined ? Number(obj.dewPoint) : NaN,
                                         differenceHours: differenceHours
                                     })
                // dbgprint(prec)
                precChecker = prec.toFixed(1) > 0 ? precChecker + 1 : precChecker
                // dbgprint(precChecker)
                if (precChecker > 0) {
                    precipitationLabelContainer.visible = true
                } else if (precChecker === 0) {
                    precipitationLabelContainer.visible = false
                }
            }
            i++
            
        }
        // for (i = hourGridModel.count - 5; i < hourGridModel.count; i++) {
        //     hourGridModel.setProperty(i, 'canShowDay', false)
        // }
        // hourGridModel.setProperty(hourGridModel.count - 1, 'canShowPrec', false)

    }

    function buildCurves() {
        dbgprint2("buildCurves")
        var newPathElements = []
        var newPressureElements = []
        var dxs = [], dys = [], tys = [], sps = []

        if (meteogramModel.count === 0) {
            return
        }
        for (var i = 0; i < meteogramModel.count; i++) {
            var dataObj = meteogramModel.get(i)

            var rawTempY = temperatureYGridCount - (dataObj.temperature + temperatureIncrementDegrees)
            var temperatureY = rawTempY * temperatureIncrementPixels
            var rawPressY = pressureSizeY - (dataObj.pressureHpa + pressureOffsetY)
            var pressureY = rawPressY * pressureMultiplierY
            if (i === 0) {
                temperaturePathWarm.startY = temperatureY
                temperaturePathCold.startY = temperatureY
                pressurePath.startY = pressureY
            }
            newPathElements.push(Qt.createQmlObject('import QtQuick 2.0; PathCurve { x: ' + (i * sampleWidth) + '; y: ' + temperatureY + ' }', graphArea, "dynamicTemperature" + i))
            var dew = dataObj.dewPoint !== undefined ? Number(dataObj.dewPoint) : NaN
            dxs.push(i * sampleWidth)
            tys.push(temperatureY)
            dys.push(isFinite(dew) ? (temperatureYGridCount - (dew + temperatureIncrementDegrees)) * temperatureIncrementPixels : NaN)
            sps.push(isFinite(dew) ? dataObj.temperature - dew : NaN)
            newPressureElements.push(Qt.createQmlObject('import QtQuick 2.0; PathCurve { x: ' + (i * sampleWidth) + '; y: ' + pressureY + ' }', graphArea, "dynamicPressure" + i))
        }
        temperaturePathWarm.pathElements = newPathElements
        temperaturePathCold.pathElements = newPathElements
        pressurePath.pathElements = newPressureElements
        dewXs = dxs; dewYs = dys; tempYs = tys; spreads = sps
        repaintCanvas()
    }

    function processMeteogramData() {
        for (var i = 0; i <= temperatureYGridCount; i++) {
            verticalGridModel.append({ num: i })
        }

        dataArraySize = meteogramModel.count

        if (dataArraySize === 0) {
            dbgprint('model is empty -> clearing canvas and exiting')
            clearCanvas()
            return
        }

        var minValue = null
        var maxValue = null

        for (i = 0; i < dataArraySize; i++) {
            var obj = meteogramModel.get(i)
            var value = obj.temperature
            // the dew point is drawn on the same scale: keep it in view too
            var low = showDewPoint && obj.dewPoint !== undefined && isFinite(obj.dewPoint) ? Math.min(value, obj.dewPoint) : value
            if (minValue === null) {
                minValue = low
                maxValue = value
                continue
            }
            if (low < minValue) {
                minValue = low
            }
            if (value > maxValue) {
                maxValue = value
            }
        }

        var mid = (maxValue - minValue) / 2 + minValue
        var halfSize = temperatureYGridCount / 2

        temperatureIncrementDegrees = Math.round(- (mid - halfSize))
    }
}
