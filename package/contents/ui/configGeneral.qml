import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtCore
import Qt.labs.platform as Platform
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_magnification: magnificationSlider.value
    property alias cfg_influenceWidth: influenceSlider.value
    property alias cfg_iconSize: iconSizeSlider.value
    property var cfg_launchers: []

    Kirigami.FormLayout {
        anchors.fill: parent

        QQC2.Slider {
            id: magnificationSlider
            Kirigami.FormData.label: "Magnification:"
            from: 1.2
            to: 3.0
            stepSize: 0.1
            QQC2.ToolTip.text: value.toFixed(1) + "x"
            QQC2.ToolTip.visible: hovered
        }

        QQC2.Slider {
            id: influenceSlider
            Kirigami.FormData.label: "Influence radius (px):"
            from: 60
            to: 300
            stepSize: 10
            QQC2.ToolTip.text: value + " px"
            QQC2.ToolTip.visible: hovered
        }

        QQC2.Slider {
            id: iconSizeSlider
            Kirigami.FormData.label: "Base icon size (px):"
            from: 24
            to: 96
            stepSize: 4
            QQC2.ToolTip.text: value + " px"
            QQC2.ToolTip.visible: hovered
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Pinned Apps"
        }

        ColumnLayout {
            Kirigami.FormData.label: ""
            spacing: 4

            Repeater {
                model: cfg_launchers

                RowLayout {
                    spacing: 8

                    QQC2.Label {
                        text: modelData.replace(/^.*[:/]/, "").replace(/\.desktop$/, "")
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    QQC2.Button {
                        icon.name: "list-remove"
                        implicitWidth: 32
                        implicitHeight: 32
                        onClicked: {
                            var list = cfg_launchers.slice()
                            list.splice(index, 1)
                            cfg_launchers = list
                        }
                    }
                }
            }

            QQC2.Button {
                text: "Add application…"
                icon.name: "list-add"
                Layout.topMargin: 4
                onClicked: fileDialog.open()
            }
        }
    }

    Platform.FileDialog {
        id: fileDialog
        title: "Select application"
        nameFilters: ["Desktop files (*.desktop)"]
        folder: {
            var flatpak = "/var/lib/flatpak/exports/share/applications"
            var local = StandardPaths.writableLocation(StandardPaths.HomeLocation) + "/.local/share/applications"
            return "file:///usr/share/applications"
        }
        onAccepted: {
            var path = fileDialog.file.toString()
            var list = cfg_launchers.slice()
            if (list.indexOf(path) === -1) {
                list.push(path)
                cfg_launchers = list
            }
        }
    }
}
