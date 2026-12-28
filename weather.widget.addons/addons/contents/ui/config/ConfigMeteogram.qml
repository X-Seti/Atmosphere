import QtQuick 2.2
import QtQuick.Controls
import QtQuick.Layouts 1.1
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
// import "../"

KCM.SimpleKCM {

    id: appearancePage
    // property int cfg_layoutType

    // property string cfg_leftOuterMargin: plasmoid.configuration.leftOuterMargin
    // property string cfg_innerMargin: plasmoid.configuration.innerMargin
    // property string cfg_rightOuterMargin: plasmoid.configuration.rightOuterMargin
    // property string cfg_topOuterMargin: plasmoid.configuration.topOuterMargin
    // property string cfg_bottomOuterMargin: plasmoid.configuration.bottomOuterMargin

    // property alias cfg_textVisible: textVisible.checked // moved to Appearance
    // property alias cfg_iconVisible: iconVisible.checked // moved to Appearance

    // property alias cfg_tempLabelVisible: tempLabelVisible.checked
    // property alias cfg_pressureLabelVisible: pressureLabelVisible.checked
    property int cfg_tempLabelPosition
    property int cfg_pressureLabelPosition

    property int cfg_mgAxisFontSize
    property int cfg_mgPressureFontSize
    property int cfg_mgHoursFontSize
    property int cfg_mgTrailingZeroesFontSize
    // property alias cfg_precLabelVisChoice: precLabelVisChoice.checked

    property int cfg_hourSpanOm
    property int cfg_widgetWidth
    property int cfg_widgetHeight
    property int cfg_widgetOrder
    property int cfg_desktopMode
    property int cfg_radarAhead
    property string cfg_mgGridColour: ""
    property string cfg_mgWindColour: ""
    property string cfg_mgScheme: "colourful"
    property string cfg_mgDayLineColour: ""
    property string cfg_mgTempWarmColour: ""
    property string cfg_mgTempColdColour: ""
    property string cfg_mgPressureColour: ""
    property string cfg_mgDewColour: ""
    property string cfg_mgDampColour: ""
    property string cfg_mgHumidityColour: ""
    property string cfg_mgRainColour: ""
    property string cfg_mgPrecTextColour: ""
    property string cfg_mgAxisColour: ""
    property string cfg_mgHourColour: ""
    property string cfg_mgIconColour: ""
    property alias cfg_mgShowDewPoint: showDewBox.checked
    property alias cfg_mgShowTempBar: showTempBarBox.checked
    property alias cfg_mgShowHumidity: showHumidityBox.checked
    property alias cfg_mgShowDamp: showDampBox.checked
    property alias cfg_mgTempWidth: tempWidthBox.value
    property alias cfg_mgPressureWidth: pressureWidthBox.value
    property alias cfg_mgDewWidth: dewWidthBox.value

    // a colour setting: a swatch that opens a colour picker, and a button back to the theme colour
    // (an empty setting means "follow the Plasma theme")
    component ColourRow: RowLayout {
        id: crow
        property string key
        property color fallback
        readonly property string value: appearancePage["cfg_" + key] || ""
        Button {
            implicitWidth: Kirigami.Units.gridUnit * 3
            contentItem: Rectangle {
                color: crow.value || crow.fallback
                radius: 3
                border.width: 1
                border.color: Kirigami.Theme.textColor
            }
            onClicked: picker.open()
        }
        Button {
            icon.name: "edit-undo"
            text: i18n("Theme colour")
            enabled: crow.value !== ""
            onClicked: appearancePage["cfg_" + crow.key] = ""
        }
        ColorDialog {
            id: picker
            selectedColor: crow.value || crow.fallback
            options: ColorDialog.ShowAlphaChannel
            onAccepted: appearancePage["cfg_" + crow.key] = selectedColor.toString()
        }
    }



    onCfg_desktopModeChanged: {
        switch (cfg_desktopMode) {
            case 0:
                desktopModeGroup.checkedButton = desktopModeIcon;
                break;
            case 1:
                desktopModeGroup.checkedButton = desktopModeMeteogram;
                break;
            default:
        }
    }

    ButtonGroup {
        id: desktopModeGroup

        Component.onCompleted: {
            cfg_desktopModeChanged()
        }
    }

    onCfg_tempLabelPositionChanged: {
        switch (cfg_tempLabelPosition) {
            case 0:
                tempLabelPositionGroup.checkedButton = tempLabelPositionTop;
                break;
            case 1:
                tempLabelPositionGroup.checkedButton = tempLabelPositionBottom;
                break;
            case 2:
                tempLabelPositionGroup.checkedButton = tempLabelPositionNone;
                break;
            default:
        }
    }

    ButtonGroup {
        id: tempLabelPositionGroup

        Component.onCompleted: {
            cfg_tempLabelPositionChanged()
        }
    }

    onCfg_pressureLabelPositionChanged: {
        switch (cfg_pressureLabelPosition) {
            case 0:
                pressureLabelPositionGroup.checkedButton = pressureLabelPositionTop;
                break;
            case 1:
                pressureLabelPositionGroup.checkedButton = pressureLabelPositionBottom;
                break;
            case 2:
                pressureLabelPositionGroup.checkedButton = pressureLabelPositionNone;
                break;
            default:
        }
    }

    ButtonGroup {
        id: pressureLabelPositionGroup

        Component.onCompleted: {
            cfg_pressureLabelPositionChanged()
        }
    }

    ColumnLayout {
    GridLayout {
        Layout.fillWidth: true
        columns: 3

        // Label {
        //     text: i18n("Layout type") + ":"
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        // RadioButton {
        //     id: layoutTypeRadioHorizontal
        //     ButtonGroup.group: layoutTypeGroup
        //     text: i18n("Horizontal")
        //     onCheckedChanged: if (checked) cfg_layoutType = 0;
        // }
        // Label {
        //     text: i18n("Layout type is not available in the system tray")
        //     Layout.rowSpan: 3
        //     Layout.preferredWidth: 250
        //     wrapMode: Text.WordWrap
        // }
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.rowSpan: 2
        // }
        // RadioButton {
        //     id: layoutTypeRadioVertical
        //     ButtonGroup.group: layoutTypeGroup
        //     text: i18n("Vertical")
        //     onCheckedChanged: if (checked) cfg_layoutType = 1;
        // }
        // RadioButton {
        //     id: layoutTypeRadioCompact
        //     ButtonGroup.group: layoutTypeGroup
        //     text: i18n("Compact")
        //     onCheckedChanged: if (checked) cfg_layoutType = 2;
        // }
        //
        // Item {
        //     width: 2
        //     height: 5
        //     Layout.columnSpan: 3
        // }
        //
        // Label {
        //     text: i18n("Widget order") + ":"
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        // RadioButton {
        //     id: widgetOrderIconFirst
        //     ButtonGroup.group: widgetOrderGroup
        //     text: i18n("Icon first")
        //     onCheckedChanged: if (checked) cfg_widgetOrder = 0;
        // }
        // Label {
        //     text: i18n("Widget order is not available in either the system tray or the Compact layout")
        //     Layout.rowSpan: 3
        //     Layout.preferredWidth: 250
        //     wrapMode: Text.WordWrap
        // }
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.rowSpan: 2
        // }
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 1
        // }
        // RadioButton {
        //     id: widgetOrderTextFirst
        //     ButtonGroup.group: widgetOrderGroup
        //     text: i18n("Text first")
        //     onCheckedChanged: if (checked) cfg_widgetOrder = 1;
        // }
        //
        // Item {
        //     width: 2
        //     height: 5
        //     Layout.columnSpan: 3
        // }

        Label {
            text: i18n("Desktop mode") + ":"
            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        }
        RadioButton {
            id: desktopModeIcon
            ButtonGroup.group: desktopModeGroup
            text: i18n("Icon")
            onCheckedChanged: if (checked) cfg_desktopMode = 0;
        }
        Label {
            id: spacer
            // text: i18n("Desktop meteogram mode is not affected by any other Layout or Appearance options")
            Layout.rowSpan: 3
            Layout.preferredWidth: 250
            // wrapMode: Text.WordWrap
        }
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.rowSpan: 2
        // }
        Item {
            width: 2
            height: 2
            Layout.columnSpan: 1
        }
        RadioButton {
            id: desktopModeMeteogram
            ButtonGroup.group: desktopModeGroup
            text: i18n("Meteogram")
            onCheckedChanged: if (checked) cfg_desktopMode = 1;
        }

        Item {
            width: 2
            height: 2
            Layout.columnSpan: 3
        }

        // Label {
        //     text: i18n("Top Margin") + ":"
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        //
        // Item {
        //     SpinBox {
        //         id: topOuterMargin
        //         Layout.alignment: Qt.AlignVCenter
        //         anchors.verticalCenter: parent.verticalCenter
        //         stepSize: 1
        //         from: -999
        //         value: cfg_topOuterMargin
        //         to: 999
        //         onValueChanged: {
        //             cfg_topOuterMargin = topOuterMargin.value
        //         }
        //     }
        //     Label {
        //         anchors.verticalCenter: parent.verticalCenter
        //         anchors.left:topOuterMargin.right
        //         anchors.leftMargin: 4
        //         text: i18nc("pixels", "px")
        //     }
        // }

        // Item {
        //     Label {
        //         id: widgetWidthLabel
        //         text: i18n("Widget Width") + ":"
        //         Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        //     }
        // }

            // Layout.alignment: Qt.AlignVCenter
            Label {
                id: widgetWidthLabel
                text: i18n("Meteogram width") + ":"
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
            }

            SpinBox {
                id: widgetWidth
                Layout.alignment: Qt.AlignVCenter
                anchors.left: widgetWidthLabel.right
                anchors.top: widgetWidthLabel.top
                // anchors.verticalCenter: parent.verticalCenter
                anchors.topMargin: -8
                anchors.leftMargin: 5
                stepSize: 1
                from: 800
                value: cfg_widgetWidth
                to: Screen.desktopAvailableWidth * 0.9
                onValueChanged: {
                    cfg_widgetWidth = widgetWidth.value
                }
                // Component.onCompleted: {
                //     // loadingData.failedAttemptCount = 0
                //     //EndMe.loadDataFromInternet()
                //     Reload.reload()
                // }
            }

            Label {
                text: i18nc("pixels", "px")
                anchors.top: widgetWidthLabel.top
                anchors.left: widgetWidth.right
                anchors.leftMargin: 5
            }

        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 3
        // }

        // Item {
        //     width: 2
        //     height: 4
        //     Layout.columnSpan: 3
        //     Layout.rowSpan: 1
        // }

        // Label {
        //     text: i18n("Left Margin") + ":"
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        //
        // Item {
        //     SpinBox {
        //         id: leftOuterMargin
        //         Layout.alignment: Qt.AlignVCenter
        //         anchors.verticalCenter: parent.verticalCenter
        //         stepSize: 1
        //         from: -999
        //         value: cfg_leftOuterMargin
        //         to: 999
        //         onValueChanged: {
        //             cfg_leftOuterMargin = leftOuterMargin.value
        //         }
        //     }
        //     Label {
        //         anchors.verticalCenter: parent.verticalCenter
        //         anchors.left:leftOuterMargin.right
        //         anchors.leftMargin: 4
        //         text: i18nc("pixels", "px")
        //     }
        // }
            // Layout.alignment: Qt.AlignVCenter
            Label {
                id: widgetHeightLabel
                text: i18n("Meteogram height") + ":"
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
            }

            SpinBox {
                id: widgetHeight
                Layout.alignment: Qt.AlignVCenter
                anchors.left: widgetHeightLabel.right
                anchors.top: widgetHeightLabel.top
                // anchors.verticalCenter: parent.verticalCenter
                anchors.topMargin: -8
                anchors.leftMargin: 5
                stepSize: 1
                from: 320
                value: cfg_widgetHeight
                to: Screen.desktopAvailableHeight * 0.75
                onValueChanged: {
                    cfg_widgetHeight = widgetHeight.value
                }
                // Component.onCompleted: {
                //     // loadingData.failedAttemptCount = 0
                //     //EndMe.loadDataFromInternet()
                //     Reload.reload()
                // }
            }

            Label {
                text: i18nc("pixels", "px")
                anchors.top: widgetHeightLabel.top
                anchors.left: widgetHeight.right
                anchors.leftMargin: 5
            }

        // Item {
        //     CheckBox {
        //         id: iconVisible
        //         Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
        //     }
        //
        //     Label {
        //         text: i18n("Icon visible")
        //         anchors.left: iconVisible.right
        //         anchors.leftMargin: 4
        //     }
        // }

        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 3
        // }

        // Label {
        //     text: i18n("Inner Margin") + ":"
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        //
        // Item {
        //     SpinBox {
        //         id: innerMargin
        //         Layout.alignment: Qt.AlignVCenter
        //         anchors.verticalCenter: parent.verticalCenter
        //         stepSize: 1
        //         from: -999
        //         value: cfg_innerMargin
        //         to: 999
        //         onValueChanged: {
        //             cfg_innerMargin = innerMargin.value
        //         }
        //     }
        //     Label {
        //         anchors.verticalCenter: parent.verticalCenter
        //         anchors.left:innerMargin.right
        //         anchors.leftMargin: 4
        //         text: i18nc("pixels", "px")
        //     }
        // }

            // Layout.alignment: Qt.AlignVCenter
            Label {
                id: hourSpanOmLabel
                text: i18n("OM forecast length") + ":"
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
            }

            SpinBox {
                id: hourSpanOm
                Layout.alignment: Qt.AlignVCenter
                anchors.left: hourSpanOmLabel.right
                anchors.top: hourSpanOmLabel.top
                // anchors.verticalCenter: parent.verticalCenter
                anchors.topMargin: -8
                anchors.leftMargin: 5
                stepSize: 1
                from: 24
                value: cfg_hourSpanOm
                to: 144
                onValueChanged: {
                    cfg_hourSpanOm = hourSpanOm.value
                }
                // Component.onCompleted: {
                //     // loadingData.failedAttemptCount = 0
                //     // main.loadDataFromInternet()
                //     Reload.reload()
                // }
            }

            Label {
                text: i18nc("hours", "hrs")
                anchors.top: hourSpanOmLabel.top
                anchors.left: hourSpanOm.right
                anchors.leftMargin: 5
            }

            // CheckBox {
            //     id: precLabelVisChoice
            //     Layout.topMargin: -4
            //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            // }
            //
            // Label {
            //     text: i18n("Precipitation label")
            //     Layout.topMargin: -4
            //     Layout.alignment: Qt.AlignLeft
            // }
            //
            // Item {
            //     width: 2
            //     height: 4
            //     Layout.columnSpan: 3
            // }

        // Label {
        //     id: reloadWidgetLabel
        //     text: i18n("Reload widget to see changes")
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
        //     Layout.topMargin: 5
        // }

        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 3
        // }
        //
        // CheckBox {
        //     id: tempLabelVisible
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        //
        // Label {
        //     text: i18n("Temperature label visible")
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
        // }
        //
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 3
        // }
        //
        // CheckBox {
        //     id: pressureLabelVisible
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        //
        // Label {
        //     text: i18n("Pressure label visible")
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
        // }
        //
        // Item {
        //     width: 2
        //     height: 4
        //     Layout.columnSpan: 3
        // }

            // Layout.alignment: Qt.AlignVCenter
        //     Label {
        //         id: mgTempFontSizeLabel
        //         text: i18n("Temperature axis font size") + ":"
        //         Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        //     }
        //
        //     SpinBox {
        //         id: mgTempFontSize
        //         Layout.alignment: Qt.AlignVCenter
        //         anchors.left: mgTempFontSizeLabel.right
        //         anchors.top: mgTempFontSizeLabel.top
        //         // anchors.verticalCenter: parent.verticalCenter
        //         anchors.topMargin: -8
        //         anchors.leftMargin: 4
        //         stepSize: 1
        //         from: 2
        //         value: cfg_mgTempFontSize
        //         to: 64
        //         onValueChanged: {
        //             cfg_mgTempFontSize = mgTempFontSize.value
        //         }
        //     }
        //
        //     Label {
        //         text: i18nc("pixels", "px")
        //         anchors.left: mgTempFontSize.right
        //         anchors.leftMargin: 4
        //     }
        //
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 3
        // }

        // CheckBox {
        //     id: tempLabelVisible
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        //
        // Label {
        //     text: i18n("Temperature label visible")
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
        // }
        //
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 3
        // }
        //
        // CheckBox {
        //     id: pressureLabelVisible
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        // }
        //
        // Label {
        //     text: i18n("Pressure label visible")
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
        // }
        //
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 3
        // }


        // Item {
        //     anchors.left: parent.left
        //     anchors.leftMargin: Kirigami.Units.largeSpacing //hourSpanOmLabel.left

        Label {
            id: tempLabelRadioGroup
            text: i18n("Temperature label") + ":"
            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        }
        RadioButton {
            id: tempLabelPositionTop
            ButtonGroup.group: tempLabelPositionGroup
            text: i18n("Top")
            onCheckedChanged: if (checked) cfg_tempLabelPosition = 0;
        }
        Item {
            width: 2
            height: 2
            Layout.rowSpan: 2
        }
        Item {
            width: 2
            height: 2
            Layout.columnSpan: 1
        }
        RadioButton {
            id: tempLabelPositionBottom
            ButtonGroup.group: tempLabelPositionGroup
            text: i18n("Bottom")
            onCheckedChanged: if (checked) cfg_tempLabelPosition = 1;
        }
        Item {
            width: 2
            height: 2
            Layout.rowSpan: 2
        }
        // Item {
        //     width: 2
        //     height: 2
        //     Layout.columnSpan: 1
        // }
        RadioButton {
            id: tempLabelPositionNone
            ButtonGroup.group: tempLabelPositionGroup
            text: i18n("None")
            onCheckedChanged: if (checked) cfg_tempLabelPosition = 2;
        }

        Item {
            Layout.preferredWidth: 200
            Layout.rowSpan: 3
            anchors.top: tempLabelRadioGroup.top
            anchors.right: parent.right
            anchors.rightMargin: Kirigami.Units.largeSpacing * 3
            Label {
                id: pressureLabelRadioGroup
                text: i18n("Pressure label") + ":"
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            }
            RadioButton {
                id: pressureLabelPositionTop
                ButtonGroup.group: pressureLabelPositionGroup
                text: i18n("Top")
                onCheckedChanged: if (checked) cfg_pressureLabelPosition = 0;
                anchors.left: pressureLabelRadioGroup.right
                anchors.leftMargin: 5
                anchors.topMargin: -2
                // anchors.top: pressureLabelRadioGroup.top
            }
            // Item {
            //     width: 2
            //     height: 2
            //     Layout.rowSpan: 2
            // }
            // Item {
            //     width: 2
            //     height: 2
            //     Layout.columnSpan: 1
            // }
            RadioButton {
                id: pressureLabelPositionBottom
                ButtonGroup.group: pressureLabelPositionGroup
                text: i18n("Bottom")
                onCheckedChanged: if (checked) cfg_pressureLabelPosition = 1;
                anchors.left: pressureLabelRadioGroup.right
                anchors.leftMargin: 5
                anchors.top: pressureLabelPositionTop.bottom
                anchors.topMargin: 5
            }
            // Item {
            //     width: 2
            //     height: 2
            //     Layout.rowSpan: 2
            // }
            // Item {
            //     width: 2
            //     height: 2
            //     Layout.columnSpan: 1
            // }
            RadioButton {
                id: pressureLabelPositionNone
                ButtonGroup.group: pressureLabelPositionGroup
                text: i18n("None")
                onCheckedChanged: if (checked) cfg_pressureLabelPosition = 2;
                anchors.left: pressureLabelRadioGroup.right
                anchors.leftMargin: 5
                anchors.top: pressureLabelPositionBottom.bottom
                anchors.topMargin: 5
            }
        }

        Item {
            width: 2
            height: 2
            Layout.columnSpan: 3
        }

            Label {
                id: mgAxisFontSizeLabel
                text: i18n("Vertical axis font size") + ":"
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                // Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                // Layout.topMargin: -5
            }

            SpinBox {
                id: mgAxisFontSize
                Layout.alignment: Qt.AlignVCenter
                anchors.left: mgAxisFontSizeLabel.right
                anchors.top: mgAxisFontSizeLabel.top
                // anchors.verticalCenter: parent.verticalCenter
                anchors.topMargin: -8
                anchors.leftMargin: 5
                stepSize: 1
                from: 2
                value: cfg_mgAxisFontSize
                to: 64
                onValueChanged: {
                    cfg_mgAxisFontSize = mgAxisFontSize.value
                }
            }

            Label {
                id: mgAxisFontSizePx
                text: i18nc("pixels", "px")
                anchors.left: mgAxisFontSize.right
                anchors.leftMargin: 5
            }
        // }

            // Item {
                // Layout.leftMargin: Kirigami.Units.largeSpacing
                // Layout.preferredWidth: 125
                // CheckBox {
                //     id: tempLabelVisible
                //     Layout.preferredWidth: 200
                //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                //     anchors.top: mgAxisFontSizeLabel.top
                //     anchors.right: parent.right
                //     anchors.rightMargin: Kirigami.Units.largeSpacing
                //     text: i18n("Temperature label")
                // }

                // Label {
                //     text: i18n("Temperature label")
                //     Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
                // }
            // }

            Item {
                width: 2
                height: 2
                Layout.columnSpan: 3
            }

            Label {
                id: mgHoursFontSizeLabel
                text: i18n("Time font size") + ":"
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                anchors.top: mgAxisFontSize.bottom
                anchors.topMargin: 13
            }

            SpinBox {
                id: mgHoursFontSize
                Layout.alignment: Qt.AlignVCenter
                anchors.left: mgHoursFontSizeLabel.right
                anchors.top: mgHoursFontSizeLabel.top
                // anchors.verticalCenter: parent.verticalCenter
                anchors.topMargin: -8
                anchors.leftMargin: 5
                stepSize: 1
                from: 2
                value: cfg_mgHoursFontSize
                to: 64
                onValueChanged: {
                    cfg_mgHoursFontSize = mgHoursFontSize.value
                }
            }

            Label {
                text: i18nc("pixels", "px")
                anchors.top: mgHoursFontSizeLabel.top
                anchors.left: mgHoursFontSize.right
                anchors.leftMargin: 5
            }

            // CheckBox {
            //     id: pressureLabelVisible
            //     Layout.preferredWidth: 200
            //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            //     anchors.top: mgHoursFontSizeLabel.top
            //     anchors.right: parent.right
            //     anchors.rightMargin: Kirigami.Units.largeSpacing
            //     text: i18n("Pressure label")
            // }

            // Item {
            //     CheckBox {
            //         id: pressureLabelVisible
            //         Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            //     }
            //
            //     Label {
            //         text: i18n("Pressure label visible")
            //         Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
            //     }
            // }

        Item {
            width: 2
            height: 2
            Layout.columnSpan: 3
        }

            // Layout.alignment: Qt.AlignVCenter
            Label {
                id: mgTrailingZeroesFontSizeLabel
                text: i18n("Trailing zeroes font size") + ":"
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                anchors.top: mgHoursFontSize.bottom
                anchors.topMargin: 13
            }

            SpinBox {
                id: mgTrailingZeroesFontSize
                Layout.alignment: Qt.AlignVCenter
                anchors.left: mgTrailingZeroesFontSizeLabel.right
                anchors.top: mgTrailingZeroesFontSizeLabel.top
                // anchors.verticalCenter: parent.verticalCenter
                anchors.topMargin: -8
                anchors.leftMargin: 5
                stepSize: 1
                from: 2
                value: cfg_mgTrailingZeroesFontSize
                to: 64
                onValueChanged: {
                    cfg_mgTrailingZeroesFontSize = mgTrailingZeroesFontSize.value
                }
            }

            Label {
                text: i18nc("pixels", "px")
                anchors.top: mgTrailingZeroesFontSizeLabel.top
                anchors.left: mgTrailingZeroesFontSize.right
                anchors.leftMargin: 5
            }

            // Item {
            //     width: 2
            //     height: 2
            //     Layout.columnSpan: 3
            // }



        //
        // Item {
        //     width: 2
        //     height: 10
        //     Layout.columnSpan: 3
        // }
        //
        // Label {
        //     text: i18n("Bottom Margin") + ":"
        //     Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        //
        //
        // }
        //
        // Item {
        //     SpinBox {
        //         id: bottomOuterMargin
        //         Layout.alignment: Qt.AlignVCenter
        //         anchors.verticalCenter: parent.verticalCenter
        //         stepSize: 1
        //         from: -999
        //         value: cfg_bottomOuterMargin
        //         to: 999
        //         onValueChanged: {
        //             cfg_bottomOuterMargin = bottomOuterMargin.value
        //         }
        //     }
        //
        //     Label {
        //         anchors.verticalCenter: parent.verticalCenter
        //         anchors.left:bottomOuterMargin.right
        //         anchors.leftMargin: 4
        //         text: i18nc("pixels", "px")
        //     }
        // }

        // Item {
        //     width: 2
        //     height: 20
        //     Layout.columnSpan: 3
        // }

    }


    // ---- dew point, humidity, lines and colours ----
    Kirigami.FormLayout {
        Layout.fillWidth: true

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Rain radar")
        }
        ComboBox {
            Kirigami.FormData.label: i18n("Forecast after the radar:")
            readonly property var hours: [2, 6, 12, 24]
            model: hours.map(h => i18n("Next %1 hours", h))
            currentIndex: Math.max(0, hours.indexOf(cfg_radarAhead))
            onActivated: cfg_radarAhead = hours[currentIndex]
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Dew point and humidity")
        }
        CheckBox {
            id: showDewBox
            Kirigami.FormData.label: i18n("Dew point:")
            text: i18n("A line on the graph, on the temperature scale")
        }
        CheckBox {
            id: showHumidityBox
            Kirigami.FormData.label: i18n("Humidity:")
            text: i18n("Relative humidity (%) along the top, with a droplet when the air is damp")
        }
        CheckBox {
            id: showDampBox
            Kirigami.FormData.label: i18n("Damp air:")
            text: i18n("Shade where the air is near saturation (within 2.5 degrees of its dew point)")
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Lines")
        }
        SpinBox { id: tempWidthBox; from: 1; to: 6; Kirigami.FormData.label: i18n("Temperature width:") }
        SpinBox { id: pressureWidthBox; from: 1; to: 6; Kirigami.FormData.label: i18n("Pressure width:") }
        SpinBox { id: dewWidthBox; from: 1; to: 6; Kirigami.FormData.label: i18n("Dew point width:") }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Colours")
        }
        ComboBox {
            id: schemeCombo
            Kirigami.FormData.label: i18n("Colour scheme:")
            textRole: "text"
            valueRole: "value"
            model: [
                { text: i18n("Colourful - colours follow the weather"), value: "colourful" },
                { text: i18n("Plasma theme"), value: "theme" }
            ]
            Component.onCompleted: currentIndex = (cfg_mgScheme === "theme" ? 1 : 0)
            onActivated: cfg_mgScheme = currentValue
        }
        CheckBox {
            id: showTempBarBox
            Kirigami.FormData.label: i18n("Colour bar:")
            text: i18n("Temperature colour bar beside the scale (blue, green, yellow, orange, red)")
            enabled: schemeCombo.currentIndex === 0
        }
        Label {
            text: schemeCombo.currentIndex === 0
                  ? i18n("Colourful: temperature runs from icy blue to red, humidity from dry (sandy) to damp (blue), rain deepens with intensity, wind arrows go green to red with strength, icons are coloured by the weather, and night hours are tinted.")
                  : i18n("Plasma theme: the meteogram uses your theme's colours.")
            wrapMode: Text.Wrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }
        Label {
            text: i18n("Pick a colour below to fix any part to one colour (it overrides the scheme); \"Theme colour\" undoes it.")
            wrapMode: Text.Wrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }
        ColourRow { key: "mgGridColour"; fallback: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.5); Kirigami.FormData.label: i18n("Grid lines:") }
        ColourRow { key: "mgDayLineColour"; fallback: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.7); Kirigami.FormData.label: i18n("Midnight lines:") }
        ColourRow { key: "mgTempWarmColour"; fallback: Kirigami.Theme.negativeTextColor; Kirigami.FormData.label: i18n("Temperature, above 0:") }
        ColourRow { key: "mgTempColdColour"; fallback: Kirigami.Theme.activeTextColor; Kirigami.FormData.label: i18n("Temperature, below 0:") }
        ColourRow { key: "mgPressureColour"; fallback: Kirigami.Theme.positiveTextColor; Kirigami.FormData.label: i18n("Pressure:") }
        ColourRow { key: "mgDewColour"; fallback: "#3cb8c8"; Kirigami.FormData.label: i18n("Dew point:") }
        ColourRow { key: "mgDampColour"; fallback: "#6aa8ff"; Kirigami.FormData.label: i18n("Damp air:") }
        ColourRow { key: "mgHumidityColour"; fallback: "#3cb8c8"; Kirigami.FormData.label: i18n("Humidity numbers:") }
        ColourRow { key: "mgRainColour"; fallback: Kirigami.Theme.linkColor; Kirigami.FormData.label: i18n("Rain bars:") }
        ColourRow { key: "mgPrecTextColour"; fallback: Kirigami.Theme.textColor; Kirigami.FormData.label: i18n("Rain amounts:") }
        ColourRow { key: "mgAxisColour"; fallback: Kirigami.Theme.textColor; Kirigami.FormData.label: i18n("Temperature scale:") }
        ColourRow { key: "mgHourColour"; fallback: Kirigami.Theme.textColor; Kirigami.FormData.label: i18n("Hours and days:") }
        ColourRow { key: "mgIconColour"; fallback: Kirigami.Theme.textColor; Kirigami.FormData.label: i18n("Weather icons:") }
        ColourRow { key: "mgWindColour"; fallback: Kirigami.Theme.textColor; Kirigami.FormData.label: i18n("Wind arrows:") }
    }
    }
}
