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
import QtQuick 2.15
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support
import QtQuick.Layouts
import QtQuick.Controls as Controls
import "gui"

Item {
    id: fullRepresentation

    property int imageWidth: widgetWidth // 800 950
    property int imageHeight: widgetHeight // + defaultFontPixelSize // 320

    property double defaultFontPixelSize: Kirigami.Theme.defaultFont.pixelSize
    property double footerHeight: defaultFontPixelSize

    property int nextDayItemSpacing: defaultFontPixelSize * 0.5
    property int nextDaysHeight: defaultFontPixelSize * 9
    property int nextDaysVerticalMargin: defaultFontPixelSize
    property int hourLegendMargin: defaultFontPixelSize * 2 + 2
    property double nextDayItemWidth: (imageWidth / nextDaysCount) - nextDayItemSpacing - hourLegendMargin / nextDaysCount
    property int headingHeight: defaultFontPixelSize * 2
    property double hourLegendBottomMargin: defaultFontPixelSize * 0.2
    property string fullRepresentationAlias: main.fullRepresentationAlias

    implicitWidth: imageWidth
    implicitHeight: headingHeight + imageHeight + footerHeight + nextDaysHeight + 14

    Layout.minimumWidth: imageWidth
    Layout.minimumHeight: headingHeight + imageHeight + footerHeight + nextDaysHeight + 14 + 69 //36
    Layout.preferredWidth: imageWidth
    Layout.preferredHeight: headingHeight + imageHeight + footerHeight + nextDaysHeight + 14 + 69 //36

    onFullRepresentationAliasChanged: {

        // for(const [key,value] of Object.entries(currentPlace)) { console.log(`  ${key}: ${value}`) }
        var t = main.fullRepresentationAlias

        switch (main.timezoneType) {
            case 0:
                t += " (" + getLocalTimeZone()+ ")"
                break
            case 1:
                t += " (" + i18n("UTC") + ")"
                break
            case 2:
                if (main.currentPlace.timezoneShortName === "") {
                    main.currentPlace.timezoneShortName = "unknown"
                }
                t += " (" +  main.currentPlace.timezoneShortName + ")"
                break
            default:
                t += " (" + "TBA" + ")"
                break
        }
        currentLocationText.text = t
    }

    PlasmaComponents.Label {
        id: currentLocationText

        anchors.left: parent.left
        anchors.top: parent.top
        verticalAlignment: Text.AlignTop

        text: ""
        Component.onCompleted: {
            dbgprint2("FullRepresentation")
            dbgprint((main.currentPlace.alias))
            dbgprint2(currentLocationText.text)
            nextDaysCount = nextDaysModel.count
        }
    }

    // indoors, from the room sensor
    Row {
        id: roomRow
        visible: main.roomText !== ""
        anchors.left: currentLocationText.right
        anchors.leftMargin: defaultFontPixelSize
        anchors.verticalCenter: currentLocationText.verticalCenter
        spacing: 4
        Kirigami.Icon {
            source: "go-home"
            width: defaultFontPixelSize * 1.1; height: width
            anchors.verticalCenter: parent.verticalCenter
        }
        PlasmaComponents.Label {
            text: main.roomText
            HoverHandler { id: roomHover }
            PlasmaComponents.ToolTip {
                visible: roomHover.hovered && main.roomReading !== null
                text: main.roomReading ? i18n("%1 at %2", main.roomReading.name || i18n("Room"), Qt.formatTime(new Date(main.roomReading.t * 1000), Qt.locale().timeFormat(Locale.ShortFormat))) : ""
            }
        }
    }

    PlasmaComponents.Label {
        id: nextLocationText

        anchors.right: parent.right
        anchors.top: parent.top
        verticalAlignment: Text.AlignTop
        visible: (placesCount > 1)
        color: Kirigami.Theme.textColor
        text: i18n("Next Location") + " >>"
    }

    MouseArea {
        cursorShape: (nextLocationText.visible) ? Qt.PointingHandCursor : Qt.ArrowCursor
        anchors.fill: nextLocationText

        hoverEnabled: nextLocationText.visible
        enabled: nextLocationText.visible

        onClicked: {
            dbgprint('clicked next location')
            main.setNextPlace(false,"+")
        }

        onEntered: {
            nextLocationText.font.underline = true
        }

        onExited: {
            nextLocationText.font.underline = false
        }
    }

    PlasmaComponents.Label {
        id: prevLocationText

        anchors.right: nextLocationText.left
        anchors.top: nextLocationText.top
        anchors.rightMargin: 15
        verticalAlignment: Text.AlignTop
        visible: (placesCount > 1)
        color: Kirigami.Theme.textColor
        text: "<< " + i18n("Previous Location")
    }

    MouseArea {
        cursorShape: (prevLocationText.visible) ? Qt.PointingHandCursor : Qt.ArrowCursor
        anchors.fill: prevLocationText

        hoverEnabled: prevLocationText.visible
        enabled: prevLocationText.visible

        onClicked: {
            dbgprint('clicked previous location')
            main.setNextPlace(false,"-")
        }

        onEntered: {
            prevLocationText.font.underline = true
        }

        onExited: {
            prevLocationText.font.underline = false
        }
    }

    // ---- chart, radar or now ----
    readonly property bool nowOn: plasmoid.configuration.nowShown === true
    readonly property bool radarOn: !nowOn && plasmoid.configuration.radarShown === true
    Row {
        id: viewSwitch
        z: 5
        // in the middle, but never over the place / room reading or the previous / next links;
        // icons only when the names don't fit between them
        readonly property real leftEnd: (roomRow.visible ? roomRow.x + roomRow.width : currentLocationText.width) + defaultFontPixelSize
        readonly property real rightEnd: (placesCount > 1 ? prevLocationText.x : fullRepresentation.width) - defaultFontPixelSize
        readonly property real namesWidth: switchFont.advanceWidth(i18n("Chart") + i18n("Radar") + i18n("Now"))
                                           + 3 * (Kirigami.Units.iconSizes.small + Kirigami.Units.gridUnit * 1.2)
        readonly property bool compact: namesWidth > rightEnd - leftEnd
        x: Math.max(leftEnd, Math.min((fullRepresentation.width - width) / 2, rightEnd - width))
        anchors.verticalCenter: currentLocationText.verticalCenter
        spacing: 0
        FontMetrics { id: switchFont; font: currentLocationText.font }
        Repeater {
            model: [ { t: i18n("Chart"), radar: false, now: false, icon: "office-chart-line" },
                     { t: i18n("Radar"), radar: true, now: false, icon: "weather-showers" },
                     { t: i18n("Now"), radar: false, now: true, icon: "clock" } ]
            PlasmaComponents.ToolButton {
                required property var modelData
                text: modelData.t
                icon.name: modelData.icon
                display: viewSwitch.compact ? Controls.AbstractButton.IconOnly : Controls.AbstractButton.TextBesideIcon
                checkable: true
                autoExclusive: true
                checked: fullRepresentation.radarOn === modelData.radar && fullRepresentation.nowOn === modelData.now
                onClicked: {
                    plasmoid.configuration.nowShown = modelData.now
                    if (!modelData.now) plasmoid.configuration.radarShown = modelData.radar
                }
            }
        }
    }
    Loader {
        // made only while it's being looked at, so nothing is fetched or drawn behind your back
        active: fullRepresentation.radarOn && (main.expanded || main.onDesktop)
        anchors.top: parent.top
        anchors.topMargin: headingHeight
        anchors.left: parent.left
        width: imageWidth
        height: nextDaysView.y - headingHeight - defaultFontPixelSize * 0.5
        sourceComponent: RadarView {
            active: true
            located: main.placeLocated
            lat: main.placeLatitude()
            lon: main.placeLongitude()
            placeName: main.currentPlace.alias.split(",")[0]
            temperatureType: main.temperatureType
            clock12: main.twelveHourClockEnabled
            // rain keeps its own zoom; the other layers share a wider one
            mapLayer: plasmoid.configuration.mapLayer || "rain"
            onLayerPicked: function(key) { plasmoid.configuration.mapLayer = key }
            model: plasmoid.configuration.mapModel || ""
            onModelPicked: function(key) { plasmoid.configuration.mapModel = key }
            zoom: rain ? Math.max(6, Math.min(9, plasmoid.configuration.radarZoom || 8)) : Math.max(minZoom, Math.min(9, plasmoid.configuration.mapZoom || 4))
            onZoomPicked: function(z) { if (rain) plasmoid.configuration.radarZoom = z; else plasmoid.configuration.mapZoom = z }
            mapHours: [24, 48, 72].includes(plasmoid.configuration.mapAhead) ? plasmoid.configuration.mapAhead : 24
            hoursAhead: [2, 6, 12, 24].includes(plasmoid.configuration.radarAhead) ? plasmoid.configuration.radarAhead : 6
            onHoursPicked: function(h) { if (rain) plasmoid.configuration.radarAhead = h; else plasmoid.configuration.mapAhead = h }
        }
    }

    Loader {
        active: fullRepresentation.nowOn && (main.expanded || main.onDesktop)
        anchors.top: parent.top
        anchors.topMargin: headingHeight + 4
        anchors.left: parent.left
        width: imageWidth
        height: nextDaysView.y - headingHeight - defaultFontPixelSize * 0.5 - 4
        sourceComponent: NowView {
            active: true
            located: main.placeLocated
            lat: main.placeLatitude()
            lon: main.placeLongitude()
            temperatureType: main.temperatureType
            windSpeedType: main.windSpeedType
            clock12: main.twelveHourClockEnabled
            onMyForecast: main.openMyForecast()
            stripKind: plasmoid.configuration.nowStrip || "pressure"
            tidePlace: plasmoid.configuration.tidePlace || ""
            onStripPicked: function(key) { plasmoid.configuration.nowStrip = key }
            onTidePlacePicked: function(place) { plasmoid.configuration.tidePlace = place }
        }
    }

    Meteogram {
        id: meteogram2
        visible: !fullRepresentation.radarOn && !fullRepresentation.nowOn
        anchors.top: parent.top
        anchors.topMargin: headingHeight
        anchors.left: parent.left
        anchors.leftMargin: -2
        width: imageWidth
        height: imageHeight
    }

    ListView {
        id: nextDaysView
        anchors.bottom: parent.bottom
        anchors.bottomMargin: footerHeight + nextDaysVerticalMargin
        anchors.left: parent.left
        anchors.leftMargin: hourLegendMargin - 2
        anchors.right: parent.right
        height: nextDaysHeight

        model: nextDaysModel
        orientation: Qt.Horizontal
        spacing: nextDayItemSpacing
        interactive: false

        delegate: NextDayItem {
            width: nextDayItemWidth
            height: nextDaysHeight
        }
    }

    Column {
        id: hourLegend
        anchors.bottom: parent.bottom
        anchors.bottomMargin: footerHeight + nextDaysVerticalMargin - 4
        // anchors.rightMargin: -2
        spacing: 1

        width: hourLegendMargin
        height: nextDaysHeight - defaultFontPixelSize

        PlasmaComponents.Label {
            text: twelveHourClockEnabled ? '3AM' : '3:00'
            width: parent.width
            height: parent.height / 4
            font.pixelSize: defaultFontPixelSize * 0.75
            font.pointSize: -1
            horizontalAlignment: Text.AlignRight
            opacity: 0.6
        }
        PlasmaComponents.Label {
            text: twelveHourClockEnabled ? '9AM' : '9:00'
            width: parent.width
            height: parent.height / 4
            font.pixelSize: defaultFontPixelSize * 0.75
            font.pointSize: -1
            horizontalAlignment: Text.AlignRight
            opacity: 0.6
        }
        PlasmaComponents.Label {
            text: twelveHourClockEnabled ? '3PM' : '15:00'
            width: parent.width
            height: parent.height / 4
            font.pixelSize: defaultFontPixelSize * 0.75
            font.pointSize: -1
            horizontalAlignment: Text.AlignRight
            opacity: 0.6
        }
        PlasmaComponents.Label {
            text: twelveHourClockEnabled ? '9PM' : '21:00'
            width: parent.width
            height: parent.height / 4
            font.pixelSize: defaultFontPixelSize * 0.75
            font.pointSize: -1
            horizontalAlignment: Text.AlignRight
            opacity: 0.6
        }
    }


    /*
     *
     * FOOTER
     *
     */

    MouseArea {
        anchors.left: parent.left
        anchors.bottom: parent.bottom

        width: lastReloadedTextComponent.contentWidth
        height: lastReloadedTextComponent.contentHeight

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        PlasmaComponents.Label {
            id: lastReloadedTextComponent
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            verticalAlignment: Text.AlignBottom

            text: lastReloadedText
        }

        PlasmaComponents.Label {
            id: reloadTextComponent
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            verticalAlignment: Text.AlignBottom

            text: '\u21bb '+ i18n("Reload")
            visible: false
        }

        onEntered: {
            lastReloadedTextComponent.visible = false
            reloadTextComponent.visible = true
        }

        onExited: {
            lastReloadedTextComponent.visible = true
            reloadTextComponent.visible = false
        }

        onClicked: {
            main.loadDataFromInternet()
        }
    }

    WarningBar {
        // between the time of the last reload and the credit
        x: lastReloadedTextComponent.contentWidth + 14
        most: creditText.x - x - 12
        anchors.bottom: parent.bottom
        list: main.warnings
        clock12: main.twelveHourClockEnabled
        room: fullRepresentation
    }

    PlasmaComponents.Label {
        id: creditText

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        verticalAlignment: Text.AlignBottom

        text: currentPlace.creditLabel
    }

    MouseArea {
        cursorShape: Qt.PointingHandCursor
        anchors.fill: creditText

        hoverEnabled: true

        onClicked: {
            dbgprint('opening: ', currentPlace.creditLink)
            Qt.openUrlExternally(currentPlace.creditLink)
        }

        onEntered: {
            creditText.font.underline = true
        }

        onExited: {
            creditText.font.underline = false
        }
    }
}
