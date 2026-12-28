/*
 * X-Seti - Dec 2026 - Atmosphere: official weather warnings for the place, at the foot of the popup
 *
 * A coloured button with the worst one; click for all of them in full, in the issuer's own words, with who
 * issued them and when (MeteoAlarm's terms ask for that, and for the notice at the bottom).
 * The list comes from main.qml (code/warnings.js). Nothing is shown when there are none.
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Rectangle {
    id: wb
    property var list: []
    property bool clock12: false
    property real most: 400                   // no wider than this
    property Item room: parent                // the popup opens over this
    readonly property var worst: list.length ? list[0] : null
    function colour(l) { return l === 3 ? "#d32f2f" : l === 2 ? "#ef8a17" : "#f2c81e" }
    function when(ms) {
        var d = new Date(ms)
        return (d.toDateString() !== new Date().toDateString() ? Qt.formatDate(d, "ddd d MMM") + " " : "") + Qt.formatTime(d, clock12 ? "h:mm AP" : "HH:mm")
    }
    function lasts(w) { return w.from > Date.now() ? i18n("%1 until %2", when(w.from), when(w.until)) : i18n("until %1", when(w.until)) }

    function openIt() { if (page.opened) page.close(); else page.open() }

    visible: worst !== null
    width: Math.min(wide.implicitWidth + 20, most); height: wide.implicitHeight + 4
    radius: 3
    color: worst ? colour(worst.level) : "transparent"
    PlasmaComponents.Label {
        id: wide
        anchors.centerIn: parent
        width: Math.min(implicitWidth, wb.most - 20)
        elide: Text.ElideRight
        font.bold: true
        color: wb.worst && wb.worst.level === 3 ? "#ffffff" : "#1a1a1a"
        text: wb.worst ? "⚠ " + wb.worst.title + ", " + wb.lasts(wb.worst) + (wb.list.length > 1 ? "  +" + (wb.list.length - 1) : "") : ""
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wb.openIt() }

    PlasmaComponents.Popup {
        id: page
        parent: wb.room
        x: 10; y: 10
        width: wb.room ? wb.room.width - 20 : 400
        height: wb.room ? Math.min(wb.room.height - 60, all.implicitHeight + 24) : 300
        contentItem: PlasmaComponents.ScrollView {
            id: scroll
            contentWidth: availableWidth
            ColumnLayout {
                id: all
                width: scroll.availableWidth
                spacing: 10
                Repeater {
                    model: page.opened ? wb.list : []
                    ColumnLayout {
                        id: one
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 3
                        RowLayout {
                            Rectangle { width: 14; height: 14; radius: 3; color: wb.colour(one.modelData.level) }
                            PlasmaComponents.Label { Layout.fillWidth: true; font.bold: true; wrapMode: Text.WordWrap; textFormat: Text.PlainText; text: one.modelData.title }
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.75; textFormat: Text.PlainText
                            text: i18n("%1. Issued by %2 at %3.", wb.lasts(one.modelData), one.modelData.by || i18n("the national weather service"), wb.when(one.modelData.sent))
                        }
                        PlasmaComponents.Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; textFormat: Text.PlainText; visible: text !== ""; text: one.modelData.text }
                        PlasmaComponents.Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; textFormat: Text.PlainText; visible: text !== ""; text: one.modelData.advice }
                        PlasmaComponents.ToolButton { text: i18n("Open the official page"); icon.name: "internet-web-browser"; onClicked: Qt.openUrlExternally(one.modelData.web) }
                        PlasmaComponents.Label {
                            visible: one.modelData.source === "meteoalarm"
                            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.6; font.pixelSize: 11
                            text: "Via MeteoAlarm. Time delays between this website and the www.meteoalarm.org website are possible. For the most up-to-date awareness information as published by the participating National Meteorological and Hydrological Services, please refer to www.meteoalarm.org."
                        }
                    }
                }
                PlasmaComponents.Button { Layout.alignment: Qt.AlignRight; text: i18n("Close"); onClicked: page.close() }
            }
        }
    }
}
