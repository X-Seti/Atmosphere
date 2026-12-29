/*
 * X-Seti - Dec 2026 - Atmosphere settings: Seasonal Holidays
 *
 * Which holidays to put decorations up for, your own dates, the shapes that hang from the top of the screen
 * and the lights. Dates and shapes come from code/holidays.js.
 */
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import "../../code/holidays.js" as Holidays
import "../gui/holidayShapes.js" as Shapes

KCM.SimpleKCM {
    id: page
    property alias cfg_holidayEnabled: holidayEnabledBox.checked
    property alias cfg_fireworksEnabled: fireworksEnabledBox.checked
    property string cfg_holidaysPicked: "christmas,halloween"
    property alias cfg_holidayString: stringBox.checked
    property alias cfg_holidayHanging: hangingBox.checked
    property alias cfg_holidayOutline: outlineBox.checked
    property alias cfg_holidayFalling: fallingBox.checked
    property string cfg_holidayStyle: "colour"
    property string cfg_holidayColours: "holiday"
    property int cfg_holidaySize
    property int cfg_holidayCount
    property int cfg_holidayEidShift
    property string cfg_holidayOwn: "[]"
    property string cfg_testEffectMode: "none"
    property string cfg_lightsPattern: "twinkle"
    property string cfg_lightsStyle: "small"
    property string cfg_lightsColours: "multi"
    property int cfg_lightsSize
    property int cfg_lightsCount
    property int cfg_lightsEvery
    property alias cfg_lightsPanelWidth: lightsPanelWidthBox.checked

    readonly property bool on: holidayEnabledBox.checked
    function picked(id) { return cfg_holidaysPicked.split(",").indexOf(id) >= 0 }
    function pick(id, yes) {
        var a = cfg_holidaysPicked.split(",").filter(function (x) { return x !== "" && x !== id })
        if (yes) a.push(id)
        cfg_holidaysPicked = a.join(",")
    }

    // ---- your own dates, kept as text in the settings ----
    ListModel { id: own }
    function readOwn() {
        own.clear()
        Holidays.ownDates(cfg_holidayOwn).forEach(function (o) {
            own.append({ name: String(o.name || ""), day: Number(o.day) || 1, month: Number(o.month) || 1, shape: String(o.shape || "balloon") })
        })
    }
    function saveOwn() {
        var a = []
        for (var i = 0; i < own.count; i++) { var o = own.get(i); a.push({ name: o.name, day: o.day, month: o.month, shape: o.shape }) }
        cfg_holidayOwn = JSON.stringify(a)
    }
    Component.onCompleted: readOwn()

    Plasma5Support.DataSource {
        id: folderIO
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            var dir = (data["stdout"] || "").trim()
            if (dir) Qt.openUrlExternally("file://" + dir)
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: plasmoid.configuration.weatherEffectsEnabled !== true
            type: Kirigami.MessageType.Information
            text: "Decorations need \"Enable all weather effects\", on the Desktop Effects page."
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            CheckBox {
                id: holidayEnabledBox
                text: "Put decorations up for the holidays picked below"
                Kirigami.FormData.label: "Decorations:"
            }
            CheckBox {
                id: fireworksEnabledBox
                text: "New Year, Bonfire Night, 4th of July (US), Canada Day (CA), and with the holidays that have them"
                Kirigami.FormData.label: "Fireworks:"
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Pick your holidays" }
        }

        GridLayout {
            columns: 3
            columnSpacing: Kirigami.Units.largeSpacing * 2
            rowSpacing: Kirigami.Units.smallSpacing
            Layout.alignment: Qt.AlignHCenter
            enabled: page.on
            Repeater {
                model: Holidays.list()
                CheckBox {
                    required property var modelData
                    required property int index
                    Layout.row: index; Layout.column: 0
                    text: modelData.name
                    checked: page.picked(modelData.id)
                    onToggled: page.pick(modelData.id, checked)
                }
            }
            Repeater {
                model: Holidays.list()
                Label {
                    required property var modelData
                    required property int index
                    Layout.row: index; Layout.column: 1
                    text: modelData.when
                    opacity: 0.6
                }
            }
            Repeater {
                model: Holidays.list()
                Button {
                    required property var modelData
                    required property int index
                    readonly property bool showing: page.cfg_testEffectMode === "holiday:" + modelData.id
                    Layout.row: index; Layout.column: 2
                    text: showing ? "Stop preview" : "Preview"
                    icon.name: showing ? "media-playback-stop" : "view-preview"
                    onClicked: page.cfg_testEffectMode = showing ? "none" : "holiday:" + modelData.id
                }
            }
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "Preview, then Apply: it shows on the desktop, whatever the date, until you stop it and Apply again."
            opacity: 0.7
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            enabled: page.on

            ComboBox {
                Kirigami.FormData.label: "Eid here is:"
                enabled: page.picked("eid")
                textRole: "text"; valueRole: "value"
                model: [{ text: "A day earlier than the table", value: -1 }, { text: "As in the table", value: 0 }, { text: "A day later than the table", value: 1 }]
                Component.onCompleted: currentIndex = page.cfg_holidayEidShift + 1
                onActivated: page.cfg_holidayEidShift = currentValue
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Your own dates" }
            ColumnLayout {
                Repeater {
                    model: own
                    RowLayout {
                        id: row
                        required property var model
                        required property int index
                        TextField {
                            text: row.model.name; placeholderText: "Whose birthday?"
                            Layout.preferredWidth: Kirigami.Units.gridUnit * 9
                            onTextEdited: { own.setProperty(row.index, "name", text); page.saveOwn() }
                        }
                        SpinBox {
                            from: 1; to: [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][row.model.month - 1]; value: row.model.day
                            onValueModified: { own.setProperty(row.index, "day", value); page.saveOwn() }
                        }
                        ComboBox {
                            model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(m => Qt.locale().standaloneMonthName(m - 1))
                            currentIndex: row.model.month - 1
                            onActivated: function (i) {
                                own.setProperty(row.index, "month", i + 1)
                                own.setProperty(row.index, "day", Math.min(row.model.day, [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][i]))
                                page.saveOwn()
                            }
                        }
                        ComboBox {
                            textRole: "text"; valueRole: "value"
                            model: Holidays.ownShapes()
                            Component.onCompleted: currentIndex = Math.max(0, model.findIndex(m => m.value === row.model.shape))
                            onActivated: { own.setProperty(row.index, "shape", currentValue); page.saveOwn() }
                        }
                        ToolButton {
                            icon.name: "edit-delete-remove"
                            onClicked: { own.remove(row.index); page.saveOwn() }
                            ToolTip.text: "Remove"; ToolTip.visible: hovered
                        }
                    }
                }
                Button {
                    text: "Add a date"
                    icon.name: "list-add"
                    onClicked: { var d = new Date(); own.append({ name: "", day: d.getDate(), month: d.getMonth() + 1, shape: "balloon" }); page.saveOwn() }
                }
            }

            Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Shapes" }
            ComboBox {
                Kirigami.FormData.label: "Style:"
                textRole: "text"; valueRole: "value"
                model: Shapes.styles.map(s => ({ value: s[0], text: s[1] })).concat([{ value: "own", text: "My own pictures" }])
                Component.onCompleted: currentIndex = Math.max(0, model.findIndex(m => m.value === page.cfg_holidayStyle))
                onActivated: page.cfg_holidayStyle = currentValue
            }
            Button {
                text: "Open my pictures folder"
                icon.name: "folder-pictures"
                onClicked: folderIO.connectSource("sh '" + Qt.resolvedUrl("../../code/holiday-folder.sh").toString().replace(/^file:\/\//, "") + "' make # " + Date.now())
            }
            Label {
                text: "One folder for each holiday, for your own PNG, SVG or WebP pictures. There are examples to start from, and a note on how to draw them."
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 26
                opacity: 0.7
            }
            CheckBox { id: hangingBox; text: "Hang them from the top of the screen"; Kirigami.FormData.label: "Hanging:" }
            CheckBox { id: outlineBox; text: "Little lights round the edges"; enabled: hangingBox.checked }
            ComboBox {
                Kirigami.FormData.label: "Light colours:"
                enabled: hangingBox.checked
                textRole: "text"; valueRole: "value"
                model: [{ text: "The holiday's own colours", value: "holiday" }, { text: "Rainbow, running round the edges", value: "rainbow" },
                        { text: "Changing together, through every colour", value: "cycle" }, { text: "Changing, each shape on its own", value: "each" },
                        { text: "Retro: blue, red, orange, yellow, green, purple", value: "retro" }, { text: "RGB: red, green, blue", value: "rgb" },
                        { text: "Plain warm white", value: "warm" }, { text: "Cool white", value: "cool" }]
                Component.onCompleted: currentIndex = Math.max(0, model.findIndex(m => m.value === page.cfg_holidayColours))
                onActivated: page.cfg_holidayColours = currentValue
            }
            CheckBox { id: fallingBox; text: "A few drift down every few minutes"; Kirigami.FormData.label: "Falling:" }
            RowLayout {
                Kirigami.FormData.label: "Size:"
                enabled: hangingBox.checked
                Slider { id: sizeSlider; from: 40; to: 250; stepSize: 10; value: page.cfg_holidaySize; onMoved: page.cfg_holidaySize = value; Layout.minimumWidth: Kirigami.Units.gridUnit * 12 }
                Label { text: sizeSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 5 }
            }
            RowLayout {
                Kirigami.FormData.label: "How many:"
                enabled: hangingBox.checked
                Slider { id: countSlider; from: 1; to: 20; stepSize: 1; value: page.cfg_holidayCount; onMoved: page.cfg_holidayCount = value; Layout.minimumWidth: Kirigami.Units.gridUnit * 12 }
                Label { text: countSlider.value; Layout.minimumWidth: Kirigami.Units.gridUnit * 5 }
            }

            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Lights"
            }
            CheckBox {
                id: stringBox
                text: "A string of lights along the top: red lanterns for Chinese New Year, marigolds for Diwali ..."
                Kirigami.FormData.label: "String:"
            }

            ComboBox {
                id: lightsPatternCombo
                Kirigami.FormData.label: "Pattern:"
                enabled: page.on
                textRole: "text"
                valueRole: "value"
                model: [
                    { text: "Twinkle", value: "twinkle" },
                    { text: "Chase: one in three lit, moving along", value: "chase" },
                    { text: "Colour chase: the colours move along", value: "colourchase" },
                    { text: "Alternate: every other one", value: "alternate" },
                    { text: "Wave of brightness", value: "wave" },
                    { text: "Sparkle: a few at random", value: "sparkle" },
                    { text: "All together, changing colour", value: "together" },
                    { text: "Steady", value: "steady" }
                ]
                Component.onCompleted: currentIndex = Math.max(0, model.findIndex(m => m.value === cfg_lightsPattern))
                onActivated: cfg_lightsPattern = currentValue
            }

            ComboBox {
                id: lightsStyleCombo
                Kirigami.FormData.label: "Christmas bulbs:"
                enabled: page.on
                textRole: "text"
                valueRole: "value"
                model: [
                    { text: "Small bulbs", value: "small" },
                    { text: "Classic pointed bulbs", value: "classic" },
                    { text: "Round globes", value: "globe" },
                    { text: "Stars", value: "star" },
                    { text: "Icicles", value: "icicle" },
                    { text: "Tiny fairy lights", value: "mini" }
                ]
                Component.onCompleted: currentIndex = Math.max(0, model.findIndex(m => m.value === cfg_lightsStyle))
                onActivated: cfg_lightsStyle = currentValue
            }

            ComboBox {
                id: lightsColoursCombo
                Kirigami.FormData.label: "Christmas colours:"
                enabled: page.on
                textRole: "text"
                valueRole: "value"
                model: [
                    { text: "Mixed", value: "multi" },
                    { text: "Rainbow, running along", value: "rainbow" },
                    { text: "Changing together, through every colour", value: "cycle" },
                    { text: "Changing, each bulb on its own", value: "each" },
                    { text: "Retro: blue, red, orange, yellow, green, purple", value: "retro" },
                    { text: "RGB: red, green, blue", value: "rgb" },
                    { text: "Plain warm white", value: "warm" },
                    { text: "Cool white and pale blue", value: "cool" },
                    { text: "Red and green", value: "redgreen" },
                    { text: "Red and white", value: "candy" },
                    { text: "Ice: blue and white", value: "ice" }
                ]
                Component.onCompleted: currentIndex = Math.max(0, model.findIndex(m => m.value === cfg_lightsColours))
                onActivated: cfg_lightsColours = currentValue
            }

            RowLayout {
                Kirigami.FormData.label: "Bulb size:"
                enabled: page.on
                Slider {
                    id: lightsSizeSlider
                    from: 50; to: 300; stepSize: 10
                    value: cfg_lightsSize
                    onMoved: cfg_lightsSize = value
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 12
                }
                Label { text: lightsSizeSlider.value + "%"; Layout.minimumWidth: Kirigami.Units.gridUnit * 5 }
                Label { text: ""; opacity: 0.6 }
            }

            RowLayout {
                Kirigami.FormData.label: "How many:"
                enabled: page.on
                Slider {
                    id: lightsCountSlider
                    from: 10; to: 150; stepSize: 5
                    value: cfg_lightsCount
                    onMoved: cfg_lightsCount = value
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 12
                }
                Label { text: lightsCountSlider.value + " bulbs"; Layout.minimumWidth: Kirigami.Units.gridUnit * 5 }
                Label { text: ""; opacity: 0.6 }
            }

            RowLayout {
                Kirigami.FormData.label: "Change:"
                enabled: page.on
                Slider {
                    id: lightsEverySlider
                    from: 250; to: 4000; stepSize: 250
                    value: cfg_lightsEvery
                    onMoved: cfg_lightsEvery = value
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 12
                }
                Label { text: "every " + (lightsEverySlider.value / 1000) + " s"; Layout.minimumWidth: Kirigami.Units.gridUnit * 5 }
                Label { text: "slower is lighter on the computer"; opacity: 0.6 }
            }

            CheckBox {
                id: lightsPanelWidthBox
                text: "Only as wide as the panel (shapes too)"
                Kirigami.FormData.label: "Width:"
                enabled: page.on
            }

            Label {
                text: "The pattern and speed are for the lights round the shapes as well. When \"Light colours\" above is a changing one, the other holidays' strings change with it."
                opacity: 0.7
            }
        }
    }
}
