/*
 * X-Seti - Dec 2026 - Atmosphere: settings for the hover details (the drop-down under the panel icon)
 */
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "../gui"

KCM.SimpleKCM {
    id: page
    property string cfg_tipHidden: ""
    property int cfg_tipFontSize: 0
    property string cfg_tipEffects: "on"
    property alias cfg_tipEffectStrength: strength.value
    property string cfg_middleClick: "reload"

    readonly property var lines: [
        { id: "wind", name: i18n("Wind direction and speed") }, { id: "pressure", name: i18n("Air pressure") },
        { id: "feels", name: i18n("Feels like") }, { id: "humidity", name: i18n("Humidity and cloud cover") },
        { id: "dew", name: i18n("Dew point") }, { id: "air", name: i18n("How the air feels") },
        { id: "room", name: i18n("Indoors (room sensor)") }, { id: "sunrise", name: i18n("Sunrise") },
        { id: "sunset", name: i18n("Sunset") }, { id: "daylight", name: i18n("Length of daylight") },
        { id: "moon", name: i18n("Moon phase") }, { id: "events", name: i18n("Meteor showers and aurora") },
        { id: "future", name: i18n("Near future") }
    ]
    function hidden(id) { return cfg_tipHidden.split(",").indexOf(id) >= 0 }
    function setShown(id, on) {
        var a = cfg_tipHidden.split(",").filter(function(x) { return x !== "" && x !== id })
        if (!on) a.push(id)
        cfg_tipHidden = a.join(",")
    }

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Lines to show") }
        Repeater {
            model: page.lines
            CheckBox {
                required property var modelData
                text: modelData.name
                checked: !page.hidden(modelData.id)
                onToggled: page.setShown(modelData.id, checked)
            }
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Look") }
        CheckBox {
            id: ownSize
            Kirigami.FormData.label: i18n("Text size:")
            text: i18n("Use my own text size")
            checked: page.cfg_tipFontSize > 0
            onToggled: page.cfg_tipFontSize = checked ? sizeBox.value : 0
        }
        SpinBox {
            id: sizeBox
            from: 7; to: 32
            enabled: ownSize.checked
            value: page.cfg_tipFontSize > 0 ? page.cfg_tipFontSize : Math.round(Kirigami.Theme.defaultFont.pointSize * 1.35)
            textFromValue: function(v) { return v + " pt" }
            valueFromText: function(t) { return parseInt(t) }
            onValueModified: page.cfg_tipFontSize = value
        }
        Label { text: i18n("The pictures follow Appearance > Icon style."); opacity: 0.7; font.pointSize: Kirigami.Theme.smallFont.pointSize }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Weather behind the text") }
        CheckBox {
            Kirigami.FormData.label: i18n("Effects:")
            text: i18n("Let it rain, snow, hail or cloud over in the details")
            checked: page.cfg_tipEffects === "on"
            onToggled: page.cfg_tipEffects = checked ? "on" : "off"
        }
        Slider {
            id: strength
            Kirigami.FormData.label: i18n("Strength:")
            from: 20; to: 100; stepSize: 5
            enabled: page.cfg_tipEffects === "on"
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Try one:")
            ComboBox {
                id: tryBox
                textRole: "t"; valueRole: "v"
                model: [{ t: i18n("Snow"), v: "snow" }, { t: i18n("Rain"), v: "rain" }, { t: i18n("Hail"), v: "hail" }, { t: i18n("Storm"), v: "storm" },
                        { t: i18n("Fog"), v: "fog" }, { t: i18n("Clouds"), v: "clouds" }, { t: i18n("Sleet"), v: "sleet" }, { t: i18n("Stars"), v: "stars" }]
            }
            Rectangle {
                Layout.preferredWidth: 220; Layout.preferredHeight: 110
                radius: 6; clip: true
                color: Kirigami.Theme.backgroundColor
                border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)
                TipEffects {
                    anchors.fill: parent; anchors.margins: 1
                    kind: tryBox.currentValue || "snow"
                    strength: strength.value / 100
                    wind: 0.4
                    ink: Kirigami.Theme.textColor
                }
                Label { anchors.centerIn: parent; text: "9°   " + tryBox.currentText; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.35 }
            }
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Panel icon") }
        ComboBox {
            Kirigami.FormData.label: i18n("Middle click:")
            textRole: "t"; valueRole: "v"
            model: [{ t: i18n("Reload the weather"), v: "reload" }, { t: i18n("Turn the effects in the details on or off"), v: "effects" },
                    { t: i18n("Open these details and keep them open"), v: "details" }]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_middleClick))
            onActivated: page.cfg_middleClick = currentValue
        }
    }
}
