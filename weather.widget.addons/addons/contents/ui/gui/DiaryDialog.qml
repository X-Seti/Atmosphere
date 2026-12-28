// Belongs in ..contents/ui/gui/DiaryDialog.qml
/*
 * X-Seti - Jan 25 2025 - Addons for Weather Widget Plus (Credit - Martin Kotelnik)
 *
 * Diary entry dialog only. Context-menu actions live in main.qml
 * (Preview rain/snow/sun/night + exclude toggles use testEffectMode there).
 */

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

import "../../code/diary.js" as Diary
import "../../code/weatherMapping.js" as WeatherMap

Item {
    id: diaryRoot
    signal myForecast()

    function showDiaryEntryDialog(weatherData) {
        if (!plasmoid.configuration.diaryLoggingEnabled)
            return

        diaryDialogWindow.weatherData = weatherData
        diaryDialogWindow.visible = true

        if (diaryDialogWindow.raise)
            diaryDialogWindow.raise()
        if (diaryDialogWindow.requestActivate)
            diaryDialogWindow.requestActivate()
    }

    Window {
        id: diaryDialogWindow

        property var weatherData: null

        // text size: Settings > Diary (0 = the system's), or Ctrl + / Ctrl - / Ctrl 0 / Ctrl + wheel here
        readonly property int fs: plasmoid.configuration.diaryFontSize > 0 ? plasmoid.configuration.diaryFontSize
                                       : Math.round(Kirigami.Theme.defaultFont.pointSize * (onTv ? 1.7 : 1.1))
        // a TV: few pixels to the millimetre, and watched from across the room
        readonly property bool onTv: Screen.pixelDensity > 0 && Screen.pixelDensity < 2.9
        function resizeText(step) { plasmoid.configuration.diaryFontSize = Math.max(7, Math.min(28, fs + step)) }
        Shortcut { sequences: ["Ctrl++", "Ctrl+="]; onActivated: diaryDialogWindow.resizeText(1) }
        Shortcut { sequence: "Ctrl+-"; onActivated: diaryDialogWindow.resizeText(-1) }
        Shortcut { sequence: "Ctrl+0"; onActivated: plasmoid.configuration.diaryFontSize = 0 }

        width: Math.min(Screen.width * 0.9, 600 + Math.max(0, fs - 11) * 42)
        height: Math.min(Screen.height * 0.9, 520 + Math.max(0, fs - 11) * 36)
        modality: Qt.NonModal
        flags: Qt.Window
        visible: false
        title: i18n("Add to Daily Diary")
        color: sheet.Kirigami.Theme.backgroundColor

        // every colour in here comes from the Plasma theme (the controls' own palette can be a light one
        // on a dark theme: black on black)
        palette {
            window: sheet.Kirigami.Theme.backgroundColor
            windowText: sheet.Kirigami.Theme.textColor
            base: Qt.tint(sheet.Kirigami.Theme.backgroundColor, Qt.alpha(sheet.Kirigami.Theme.textColor, 0.06))
            text: sheet.Kirigami.Theme.textColor
            placeholderText: Qt.alpha(sheet.Kirigami.Theme.textColor, 0.6)
            button: Qt.tint(sheet.Kirigami.Theme.backgroundColor, Qt.alpha(sheet.Kirigami.Theme.textColor, 0.14))
            buttonText: sheet.Kirigami.Theme.textColor
            highlight: sheet.Kirigami.Theme.highlightColor
            highlightedText: sheet.Kirigami.Theme.highlightedTextColor
        }
        Rectangle {
            id: sheet
            anchors.fill: parent
            Kirigami.Theme.inherit: false
            Kirigami.Theme.colorSet: Kirigami.Theme.Window
            color: Kirigami.Theme.backgroundColor
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            Label {
                color: sheet.Kirigami.Theme.textColor
                text: i18n("Add Weather Notation")
                font.pointSize: diaryDialogWindow.fs + 2
                font.bold: true
            }

            Label {
                readonly property var wd: diaryDialogWindow.weatherData
                visible: !!(wd && wd.roomTemperature !== undefined)
                color: sheet.Kirigami.Theme.textColor
                text: visible ? i18n("Indoors: %1", Number(wd.roomTemperature).toFixed(1) + "°C" + (wd.roomHumidity !== undefined ? ", " + Math.round(wd.roomHumidity) + "%" : "")) : ""
                opacity: 0.8
                font.pointSize: diaryDialogWindow.fs
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 3
                rowSpacing: 5
                columnSpacing: 4

                Repeater {
                    model: [
                        { label: "Temp", value: diaryDialogWindow.weatherData ? diaryDialogWindow.weatherData.temperature + "°C" : "—", icon: "thermometer.svg" },
                        { label: "RH", value: diaryDialogWindow.weatherData ? diaryDialogWindow.weatherData.humidity + "%" : "—", icon: "droplets.svg" },
                        { label: "hPa", value: diaryDialogWindow.weatherData ? String(diaryDialogWindow.weatherData.pressureHpa) : "—", icon: "gauge.svg" },
                        { label: "Condition", value: diaryDialogWindow.weatherData && diaryDialogWindow.weatherData.condition ? diaryDialogWindow.weatherData.condition : "Unavailable", icon: "cloud.svg" },
                        { label: "Dew pt", value: diaryDialogWindow.weatherData && diaryDialogWindow.weatherData.dewPoint !== undefined ? diaryDialogWindow.weatherData.dewPoint + "°C" : "—", icon: "cloud-fog.svg" },
                        { label: "Damp air", value: diaryDialogWindow.weatherData && diaryDialogWindow.weatherData.dampLevel !== undefined ? diaryDialogWindow.weatherData.dampLevel : "—", icon: "cloud-rain.svg" }
                    ]
                    delegate: Item {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 20 + 8 * diaryDialogWindow.fs

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 4
                            Kirigami.Icon {
                                source: Qt.resolvedUrl("icons/" + modelData.icon)
                                isMask: true
                                color: sheet.Kirigami.Theme.textColor
                                Layout.preferredWidth: diaryDialogWindow.fs * 2.4
                                Layout.preferredHeight: Layout.preferredWidth
                                Layout.alignment: Qt.AlignHCenter
                            }
                            Label {
                                color: sheet.Kirigami.Theme.textColor
                                text: modelData.value
                                font.pointSize: diaryDialogWindow.fs + 3
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignHCenter
                                wrapMode: Text.Wrap
                            }
                            Label {
                                color: sheet.Kirigami.Theme.textColor
                                text: modelData.label
                                opacity: 0.75
                                font.pointSize: Math.max(7, diaryDialogWindow.fs - 1)
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignHCenter
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }

            TextArea {
                id: diaryTextInput
                Layout.fillWidth: true
                Layout.fillHeight: true
                placeholderText: i18n("Weather notes, rain/snow, sleep, pain, or anything worth recording...")
                wrapMode: TextEdit.Wrap
                font.pointSize: diaryDialogWindow.fs
                WheelHandler {
                    acceptedModifiers: Qt.ControlModifier
                    onWheel: function(ev) { diaryDialogWindow.resizeText(ev.angleDelta.y > 0 ? 1 : -1) }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Button {
                    text: i18n("My forecast...")
                    icon.name: "games-hint"
                    font.pointSize: diaryDialogWindow.fs
                    onClicked: diaryRoot.myForecast()
                }
                Item { Layout.fillWidth: true }

                Button {
                    text: i18n("Show in Editor")
                    icon.name: "document-open"
                    font.pointSize: diaryDialogWindow.fs
                    onClicked: {
                        Diary.appendWeather(
                            diaryDialogWindow.weatherData,
                            diaryTextInput.text,
                            executable,
                            plasmoid.configuration.logPath,
                            plasmoid.configuration.diaryLayoutType
                        )
                        Diary.openLogFile(
                            plasmoid.configuration.logPath,
                            plasmoid.configuration.diaryEditorType,
                            plasmoid.configuration.diaryCustomEditor,
                            executable
                        )
                        diaryTextInput.text = ""
                        diaryDialogWindow.visible = false
                    }
                }
                Button {
                    text: i18n("Skip")
                    icon.name: "dialog-cancel"
                    font.pointSize: diaryDialogWindow.fs
                    onClicked: {
                        Diary.appendWeather(
                            diaryDialogWindow.weatherData,
                            "",
                            executable,
                            plasmoid.configuration.logPath,
                            plasmoid.configuration.diaryLayoutType
                        )
                        diaryTextInput.text = ""
                        diaryDialogWindow.visible = false
                    }
                }

                Button {
                    text: i18n("Save")
                    icon.name: "dialog-ok"
                    font.pointSize: diaryDialogWindow.fs
                    highlighted: true
                    onClicked: {
                        Diary.appendWeather(
                            diaryDialogWindow.weatherData,
                            diaryTextInput.text,
                            executable,
                            plasmoid.configuration.logPath,
                            plasmoid.configuration.diaryLayoutType
                        )
                        diaryTextInput.text = ""
                        diaryDialogWindow.visible = false
                    }
                }
            }
        }
    }
}
