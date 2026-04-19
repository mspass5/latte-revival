import QtQuick
import QtQuick.Layouts
import QtCore
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.taskmanager 0.1 as TaskManager

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation

    // Remove default SVG background — we draw our own
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property bool vertical: plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property real maxScale: plasmoid.configuration.magnification
    readonly property real influencePixels: plasmoid.configuration.influenceWidth
    readonly property real baseSize: plasmoid.configuration.iconSize
    readonly property real itemSpacing: 6
    readonly property bool darkMode: Kirigami.Theme.backgroundColor.hslLightness < 0.5

    // Nominal size of one icon slot at scale 1.0 — used as stable reference grid.
    // iconScale must NOT depend on animated item positions to avoid feedback loops.
    readonly property real slotSize: baseSize + itemSpacing

    property real rowMousePos: -1
    property bool rowHovered: false

    // Mouse position expressed as a fractional slot index on the base grid.
    // Stable: does not depend on actual (animated) item positions.
    readonly property real hoverFractionalIndex: rowHovered && rowMousePos >= 0
        ? rowMousePos / slotSize
        : -1

    TaskManager.TasksModel {
        id: tasksModel
        sortMode: TaskManager.TasksModel.SortVirtualDesktop
        groupMode: TaskManager.TasksModel.GroupApplications
        virtualDesktop: virtualDesktopInfo.currentDesktop
        activity: activityInfo.currentActivity
        filterByVirtualDesktop: true
        filterByScreen: false
        filterByActivity: true
        launcherList: plasmoid.configuration.launchers
    }

    TaskManager.VirtualDesktopInfo {
        id: virtualDesktopInfo
    }

    TaskManager.ActivityInfo {
        id: activityInfo
    }

    Component.onCompleted: {
        if (plasmoid.configuration.launchers.length === 0) {
            var xhr = new XMLHttpRequest()
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE) return
                var lines = xhr.responseText.split('\n')
                for (var i = 0; i < lines.length; i++) {
                    if (lines[i].startsWith('launchers=')) {
                        plasmoid.configuration.launchers = lines[i].substring('launchers='.length).split(',')
                        break
                    }
                }
            }
            xhr.open("GET", "file://" + StandardPaths.writableLocation(StandardPaths.HomeLocation) + "/.config/plasma-org.kde.plasma.desktop-appletsrc")
            xhr.send()
        }
    }

    fullRepresentation: Item {
        id: container

        readonly property real contentWidth: root.vertical
            ? root.baseSize + 16
            : taskRow.implicitWidth + 16
        readonly property real contentHeight: root.vertical
            ? taskRow.implicitHeight + 16
            : root.baseSize * root.maxScale + 16

        implicitWidth: contentWidth
        implicitHeight: contentHeight
        Layout.preferredWidth: contentWidth
        Layout.preferredHeight: contentHeight

        // Frosted glass background — KWin blurs behind transparent windows automatically
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            // In dark mode: white tint; in light mode: dark tint
            color: root.darkMode ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
            border.color: root.darkMode ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.12)
            border.width: 1
        }

        Row {
            id: taskRow
            spacing: root.itemSpacing

            anchors.bottom: root.vertical ? undefined : parent.bottom
            anchors.bottomMargin: 4
            anchors.left: root.vertical ? undefined : parent.left
            anchors.leftMargin: 8
            anchors.horizontalCenter: root.vertical ? parent.horizontalCenter : undefined

            HoverHandler {
                onHoveredChanged: {
                    root.rowHovered = hovered
                    if (!hovered) root.rowMousePos = -1
                }
                onPointChanged: {
                    if (hovered) {
                        root.rowMousePos = root.vertical
                            ? point.position.y
                            : point.position.x
                    }
                }
            }

            Repeater {
                model: tasksModel

                delegate: Item {
                    id: taskItem

                    // Scale based on fractional index distance — no x/width dependency,
                    // so no feedback loop with the layout animation below.
                    readonly property real iconScale: {
                        var fi = root.hoverFractionalIndex
                        if (fi < 0) return 1.0
                        var dist = Math.abs(index - fi)
                        var maxDist = root.influencePixels / root.slotSize
                        if (dist >= maxDist) return 1.0
                        var t = 1.0 - dist / maxDist
                        t = (1.0 - Math.cos(Math.PI * t)) / 2.0
                        return 1.0 + (root.maxScale - 1.0) * t
                    }

                    readonly property bool isPinned: model.IsLauncher === true

                    // Growing width pushes neighbors in the Row layout
                    width: root.baseSize * taskItem.iconScale + root.itemSpacing
                    height: root.baseSize + root.itemSpacing

                    Behavior on width {
                        NumberAnimation { duration: 150; easing.type: Easing.InOutQuad }
                    }

                    Kirigami.Icon {
                        source: model.decoration

                        width: parent.width - root.itemSpacing
                        height: width

                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton

                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    contextMenu.open()
                                    return
                                }
                                var idx = tasksModel.makeModelIndex(index)
                                if (taskItem.isPinned) {
                                    tasksModel.requestActivate(idx)
                                } else if (model.IsActive && !model.IsMinimized) {
                                    tasksModel.requestToggleMinimized(idx)
                                } else {
                                    tasksModel.requestActivate(idx)
                                }
                            }

                            PlasmaComponents.ToolTip {
                                text: model.display ?? ""
                                visible: parent.containsMouse
                            }
                        }

                        PlasmaComponents.Menu {
                            id: contextMenu

                            PlasmaComponents.MenuItem {
                                text: model.IsLauncher ? "Remove from Dock" : "Pin to Dock"
                                icon.name: model.IsLauncher ? "list-remove" : "bookmark-new"
                                onClicked: {
                                    var idx = tasksModel.makeModelIndex(index)
                                    tasksModel.requestToggleLauncher(idx)
                                }
                            }

                            PlasmaComponents.MenuItem {
                                text: "Close"
                                icon.name: "window-close"
                                visible: !taskItem.isPinned
                                onClicked: {
                                    var idx = tasksModel.makeModelIndex(index)
                                    tasksModel.requestClose(idx)
                                }
                            }
                        }
                    }

                    // Active window indicator dot
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 4
                        height: 4
                        radius: 2
                        color: Kirigami.Theme.highlightColor
                        visible: model.IsLauncher !== true
                    }
                }
            }
        }
    }
}
