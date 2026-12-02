/*
 * X-Seti - Dec 2026 - Atmosphere wallpaper settings (Desktop and Wallpaper settings page)
 */
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    property string cfg_Image
    property int cfg_FillMode
    property alias cfg_Color: colorField.text
    property int cfg_Frost
    property int cfg_DropBrightness
    property int cfg_DropContrast

    RowLayout {
        Kirigami.FormData.label: "Picture:"
        QQC2.TextField {
            id: imageField
            Layout.minimumWidth: Kirigami.Units.gridUnit * 18
            text: page.cfg_Image.replace(/^file:\/\//, "")
            placeholderText: "/path/to/picture.jpg"
            onEditingFinished: page.cfg_Image = text
        }
        QQC2.Button {
            text: "Browse…"
            icon.name: "document-open"
            onClicked: imageDialog.open()
        }
    }

    FileDialog {
        id: imageDialog
        title: "Choose a picture"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.jpg *.jpeg *.png *.webp *.avif *.jxl *.bmp)", "All files (*)"]
        onAccepted: {
            page.cfg_Image = selectedFile.toString().replace(/^file:\/\//, "")
            imageField.text = page.cfg_Image
        }
    }

    QQC2.ComboBox {
        Kirigami.FormData.label: "Positioning:"
        textRole: "text"
        valueRole: "value"
        model: [
            { text: "Scaled and cropped", value: 2 },
            { text: "Scaled", value: 0 },
            { text: "Scaled, keep proportions", value: 1 },
            { text: "Centred", value: 6 },
            { text: "Tiled", value: 3 }
        ]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_FillMode))
        onActivated: page.cfg_FillMode = currentValue
    }

    QQC2.TextField {
        id: colorField
        Kirigami.FormData.label: "Background colour:"
        placeholderText: "#101418"
    }

    RowLayout {
        Kirigami.FormData.label: "Frost while raining:"
        QQC2.Slider {
            id: frostSlider
            from: 0
            to: 100
            stepSize: 5
            value: page.cfg_Frost
            onMoved: page.cfg_Frost = value
            Layout.minimumWidth: Kirigami.Units.gridUnit * 12
        }
        QQC2.Label {
            text: frostSlider.value + "%"
        }
    }

    RowLayout {
        Kirigami.FormData.label: "Drop brightness:"
        QQC2.Slider {
            id: dropBrightnessSlider
            from: -50
            to: 50
            stepSize: 5
            value: page.cfg_DropBrightness
            onMoved: page.cfg_DropBrightness = value
            Layout.minimumWidth: Kirigami.Units.gridUnit * 12
        }
        QQC2.Label {
            text: (dropBrightnessSlider.value > 0 ? "+" : "") + dropBrightnessSlider.value
            Layout.minimumWidth: Kirigami.Units.gridUnit * 2
        }
        QQC2.ToolButton {
            icon.name: "edit-undo"
            visible: page.cfg_DropBrightness !== 0
            onClicked: page.cfg_DropBrightness = 0
            QQC2.ToolTip.text: "Reset"
            QQC2.ToolTip.visible: hovered
        }
    }

    RowLayout {
        Kirigami.FormData.label: "Drop contrast:"
        QQC2.Slider {
            id: dropContrastSlider
            from: -50
            to: 50
            stepSize: 5
            value: page.cfg_DropContrast
            onMoved: page.cfg_DropContrast = value
            Layout.minimumWidth: Kirigami.Units.gridUnit * 12
        }
        QQC2.Label {
            text: (dropContrastSlider.value > 0 ? "+" : "") + dropContrastSlider.value
            Layout.minimumWidth: Kirigami.Units.gridUnit * 2
        }
        QQC2.ToolButton {
            icon.name: "edit-undo"
            visible: page.cfg_DropContrast !== 0
            onClicked: page.cfg_DropContrast = 0
            QQC2.ToolTip.text: "Reset"
            QQC2.ToolTip.visible: hovered
        }
    }

    QQC2.Label {
        Layout.fillWidth: true
        Layout.maximumWidth: Kirigami.Units.gridUnit * 26
        wrapMode: Text.Wrap
        opacity: 0.7
        text: "The weather comes from the Atmosphere weather widget: add it to a panel or the desktop "
              + "and switch on Desktop Effects in its settings (\"Turn desktop into wet glass\" gives rain "
              + "on glass). Desktop icons and panels always stay sharp."
    }
}
