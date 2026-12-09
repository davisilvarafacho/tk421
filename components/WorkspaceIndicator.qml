import QtQuick
import Quickshell.Hyprland

import "../services"
import "../theme"

// The workspace numbers of the bar pill. Hovering one previews that workspace (workspaces/WorkspacePanel.qml) and a window
// dragged from the preview can be dropped on a number. The numbers come from services/Workspaces.qml (1-4 always, plus any
// other workspace that holds windows). Prototype: prototypes/workspaces/index.html
Row {
    id: indicator

    readonly property var workspace: Hyprland.focusedWorkspace
    readonly property int activeId: workspace ? workspace.id : 0
    // A special workspace (e.g. "magic") floats above the regular one, so the
    // focused workspace stays the regular one; read it from the monitor instead.
    readonly property var monitorState: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.lastIpcObject : null
    readonly property bool isSpecial: monitorState && monitorState.specialWorkspace
        ? monitorState.specialWorkspace.name !== "" : false
    // Extra cell: the active workspace when it is not in the list (6, the widgets workspace) or a special one.
    readonly property bool overflow: isSpecial || (activeId > 0 && Workspaces.numbers.indexOf(activeId) < 0)

    property int hoverCell: 0       // the number under the pointer, so a leave and an enter in a row do not close the preview

    spacing: 0
    height: 22

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                Hyprland.refreshMonitors();
        }
    }

    Repeater {
        model: Workspaces.numbers

        delegate: WorkspaceLabel {
            required property int modelData

            number: modelData
            text: String(modelData)
            active: !indicator.isSpecial && indicator.activeId === modelData
            interactive: true
        }
    }

    WorkspaceLabel {
        visible: indicator.overflow
        text: indicator.isSpecial ? "S" : String(indicator.activeId)
        active: true
    }

    component WorkspaceLabel: Item {
        id: label

        property string text: ""
        property int number: 0          // 0 = not a workspace the user can preview or drop on
        property bool active: false
        property bool interactive: false

        readonly property bool previewed: interactive && Workspaces.shown === number
        readonly property bool source: interactive && Workspaces.dragging && Workspaces.shown === number
        readonly property bool target: interactive && Workspaces.dragging && Workspaces.dragTarget === number
        readonly property bool occupied: interactive && Workspaces.occupied.indexOf(number) >= 0

        width: 28
        height: indicator.height
        opacity: source ? 0.28 : 1

        Behavior on opacity {
            NumberAnimation { duration: 140 }
        }

        // The cell's rectangle in screen coordinates (the bar window starts at the screen origin), for the drag hit test.
        function publish() {
            if (!interactive || width <= 0)
                return
            const p = label.mapToItem(null, 0, 0)
            Workspaces.setCellRect(number, p.x, p.y, width, height)
        }

        Component.onCompleted: publish()
        onXChanged: publish()
        onNumberChanged: publish()

        Connections {
            target: indicator.parent
            enabled: label.interactive

            function onXChanged() { label.publish() }
            function onWidthChanged() { label.publish() }
        }

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: label.target ? Theme.tone("#2A2A33")
                : label.previewed ? Theme.imperial.surfaceAlt
                : Workspaces.dragging && label.interactive ? Qt.alpha(Theme.imperial.foreground, 0.035)
                : "transparent"
            scale: label.target ? 1.08 : 1

            Behavior on color {
                ColorAnimation { duration: 140 }
            }

            Behavior on scale {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
        }

        Text {
            id: labelText

            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1      // Orbitron's digits sit ~1px high at this size
            text: label.text
            color: Theme.imperial.text      // same white as the resource values; the underline marks the active one
            renderType: Text.CurveRendering
            font.family: Theme.displayFont
            font.pixelSize: 12
            font.weight: Font.Black
            font.letterSpacing: 0.4
        }

        Rectangle {
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 2
            }
            width: labelText.implicitWidth
            height: 1
            color: Theme.imperial.accent
            opacity: label.active ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }
        }

        // A quiet dot: this workspace holds windows.
        Rectangle {
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 2
                rightMargin: 4
            }
            width: 3
            height: 3
            radius: 1.5
            color: Theme.imperial.faint
            opacity: label.occupied ? 0.9 : 0
        }

        // A click goes to that workspace (a drag from the preview ends on a number, but it did not start here: no tap).
        TapHandler {
            enabled: label.interactive
            onTapped: Workspaces.focusWorkspace(label.number)
        }

        HoverHandler {
            enabled: label.interactive
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: {
                if (hovered) {
                    indicator.hoverCell = label.number
                    Workspaces.hover(label.number)
                } else if (indicator.hoverCell === label.number) {
                    indicator.hoverCell = 0
                    Workspaces.leave()
                }
            }
        }
    }
}
