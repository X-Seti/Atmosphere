// Belongs in ..contents/ui/gui/DiaryDialog.qml
/*
 * X-Seti - Jan 25 2025 - Addons for Weather Widget Plus (Credit - Martin Kotelnik)
 *
 * Diary entry dialog only. Context-menu actions live in main.qml
 * (Preview rain/snow/sun/night + exclude toggles use testEffectMode there).
 */

import QtQuick 2.15
import QtQuick.Layouts
import QtQuick.Window 2.15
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

        width: 600
        height: 520
        modality: Qt.NonModal
        flags: Qt.Window
        visible: false
        title: i18n("Add to Daily Diary")
        color: Kirigami.Theme.backgroundColor

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            Label {
                text: i18n("Add Weather Notation")
                font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2
                font.bold: true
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
                        Layout.preferredHeight: 100

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 4
                            Image {
                                source: Qt.resolvedUrl("icons/" + modelData.icon)
                                sourceSize.width: 25
                                sourceSize.height: 25
                                Layout.preferredWidth: 25
                                Layout.preferredHeight: 25
                                Layout.alignment: Qt.AlignHCenter
                                smooth: true
                                mipmap: true
                            }
                            Label {
                                text: modelData.value
                                font.pointSize: Math.max(11, Kirigami.Theme.defaultFont.pointSize + 3)
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignHCenter
                                wrapMode: Text.Wrap
                            }
                            Label {
                                text: modelData.label
                                opacity: 0.75
                                font.pointSize: Math.max(8, Kirigami.Theme.defaultFont.pointSize - 1)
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
            }

            RowLayout {
                Layout.fillWidth: true

                Item { Layout.fillWidth: true }

                Button {
                    text: i18n("Show in Editor")
                    icon.name: "document-open"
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
