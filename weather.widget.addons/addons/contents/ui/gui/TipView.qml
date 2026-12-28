/*
 * X-Seti - Dec 2026 - Atmosphere: the hover details (the drop-down under the panel icon)
 * main.qml makes the lines (tipRows); which ones show, the text size and the weather behind them are set in
 * Settings > Hover Details, and the pictures follow the icon style.
 *   row: { id, text, pic (picture name), glyph (weathericons, for the basic style), more: { pic, glyph, text } }
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: tip
    property string title: ""
    property string subtitle: ""
    property var rows: []
    property var future: null            // { text, icon (address), glyph }
    property string style: "colorful"
    property int size: 0                 // pt; 0 = from the system
    property string effect: ""
    property real effectIntensity: 0.5
    property real effectWind: 0
    property real effectStrength: 0.7

    readonly property real pt: size > 0 ? size : Kirigami.Theme.defaultFont.pointSize * 1.35
    readonly property real gap: pt * 0.9
    readonly property bool pictures: style !== "basic"

    implicitWidth: Math.max(col.implicitWidth + 2 * gap, pt * 17)
    implicitHeight: col.implicitHeight + 2 * gap
    Layout.minimumWidth: implicitWidth
    Layout.minimumHeight: implicitHeight
    Layout.maximumWidth: implicitWidth
    Layout.maximumHeight: implicitHeight

    TipEffects {
        anchors.fill: parent
        kind: tip.effect
        intensity: tip.effectIntensity
        wind: tip.effectWind
        strength: tip.effectStrength
        ink: Kirigami.Theme.textColor
    }

    component Pic: Item {
        property string pic: ""
        property string glyph: ""
        property bool always: false       // the glyph in every style (wind direction)
        Layout.preferredWidth: tip.pt * 1.9
        Layout.preferredHeight: tip.pt * 1.75
        PlasmaComponents.Label {
            anchors.centerIn: parent
            visible: parent.always || !tip.pictures || parent.pic === "" || image.status === Image.Error
            text: parent.glyph
            font.family: "weathericons"
            font.pointSize: tip.pt
        }
        Image {
            id: image
            anchors.centerIn: parent
            width: tip.pt * 1.75; height: width
            visible: !parent.always && tip.pictures
            source: visible && parent.pic !== "" ? "../../icons/styles/" + tip.style + "/" + parent.pic : ""
            sourceSize: Qt.size(96, 96)
            smooth: true; mipmap: true
        }
    }

    ColumnLayout {
        id: col
        x: tip.gap; y: tip.gap
        width: Math.max(implicitWidth, tip.width - 2 * tip.gap)
        spacing: tip.pt * 0.15
        PlasmaComponents.Label { text: tip.title; font.pointSize: tip.pt }
        PlasmaComponents.Label { text: tip.subtitle; font.pointSize: tip.pt * 0.75; opacity: 0.8; Layout.bottomMargin: tip.pt * 0.5 }
        Repeater {
            model: tip.rows
            RowLayout {
                required property var modelData
                spacing: tip.pt * 0.35
                Layout.topMargin: modelData.space ? tip.pt * 0.7 : 0
                Pic { pic: modelData.pic || ""; glyph: modelData.glyph || ""; always: modelData.always === true; visible: pic !== "" || glyph !== "" }
                PlasmaComponents.Label { text: modelData.text; font.pointSize: tip.pt }
                Pic { visible: !!modelData.more; pic: modelData.more ? modelData.more.pic : ""; glyph: modelData.more ? modelData.more.glyph : ""; Layout.leftMargin: tip.pt }
                PlasmaComponents.Label { visible: !!modelData.more; text: modelData.more ? modelData.more.text : ""; font.pointSize: tip.pt }
            }
        }
        RowLayout {
            visible: tip.future !== null
            Layout.topMargin: tip.pt * 0.8
            spacing: tip.pt * 0.6
            PlasmaComponents.Label { text: i18n("near future") + ":"; font.pointSize: tip.pt * 0.75 }
            PlasmaComponents.Label { text: tip.future ? tip.future.text : ""; font.pointSize: tip.pt * 1.7; font.bold: true }
            Item {
                Layout.preferredWidth: tip.pt * 3; Layout.preferredHeight: tip.pt * 2.8
                PlasmaComponents.Label {
                    anchors.centerIn: parent
                    visible: futurePic.source.toString() === "" || futurePic.status === Image.Error
                    text: tip.future ? tip.future.glyph : ""
                    font.family: "weathericons"; font.pointSize: tip.pt * 1.7
                }
                Image {
                    id: futurePic
                    anchors.fill: parent
                    source: tip.future && tip.future.icon !== "" ? "../" + tip.future.icon : ""
                    sourceSize: Qt.size(128, 128)
                    fillMode: Image.PreserveAspectFit
                    smooth: true; mipmap: true
                }
            }
        }
    }
}
