import Quickshell
import Quickshell.Wayland
import QtQuick

import "../services"
import "../theme"
import "logic.js" as Logic

// Preview of the workspace under the bar pill's numbers: the windows where they really sit on the screen, with their live content
// (workspaces/TileView.qml). It floats 6 px under
// the pill (ink fill, hairline, radius 18, like the other panels) and stays open while the pointer is on a number or on it.
// State lives in services/Workspaces.qml. Prototypes: prototypes/workspaces/index.html, live.html
PanelWindow {
    id: root

    readonly property var c: Theme.imperial
    readonly property real screenW: screen ? screen.width : 2560
    readonly property real screenH: screen ? screen.height : 1080
    readonly property real panelWidth: 660
    readonly property real mapWidth: panelWidth - 28
    readonly property real mapHeight: Math.round(mapWidth * screenH / screenW)
    readonly property var firstCell: Workspaces.cellRects["1"] ?? null
    readonly property bool open: Workspaces.shown > 0

    property int lastShown: 1           // keeps the content while the panel fades out
    readonly property var liveTiles: Logic.previewWindows(Workspaces.windows, lastShown)
    // The tiles the Repeater shows: only replaced when their content changes and never while dragging (a rebuild would
    // destroy the tile under the pointer and end the drag: any title change on any workspace reaches liveTiles).
    property var tiles: []
    property string tilesJson: ""

    function syncTiles() {
        if (Workspaces.dragging)
            return
        const json = JSON.stringify(liveTiles)
        if (json !== tilesJson) {
            tilesJson = json
            tiles = liveTiles
        }
    }

    onLiveTilesChanged: syncTiles()
    Component.onCompleted: syncTiles()
    readonly property int realCount: tiles.filter(t => t.movable).length

    onOpenChanged: if (open) lastShown = Workspaces.shown

    Connections {
        target: Workspaces

        function onShownChanged() {
            if (Workspaces.shown > 0)
                root.lastShown = Workspaces.shown
        }

        function onDraggingChanged() {
            root.syncTiles()
        }
    }

    anchors {
        top: true
        left: true
    }
    margins.top: 40
    margins.left: firstCell ? Math.max(8, Math.round(firstCell.x - 6)) : 30
    implicitWidth: panelWidth
    implicitHeight: Math.ceil(panel.height) + 8
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: open || panel.opacity > 0.01 || toast.opacity > 0.01

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "tk421-workspaces"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Only the panel and the undo toast take input; the rest of the window is click-through.
    mask: Region {
        Region { item: panel.visible ? panel : null }
        Region { item: toast.visible ? toast : null }
    }

    // The pointer in screen coordinates (the window sits at its margins), for the drop hit test.
    function dragTo(wx, wy) {
        ghost.x = wx - 30
        ghost.y = wy - 22
        Workspaces.dragTarget = Logic.cellAt(margins.left + wx, margins.top + wy, Workspaces.cellRects, lastShown, Workspaces.numbers)
    }

    function dropAt(tileWin) {
        const target = Workspaces.dragTarget
        Workspaces.dragging = false
        Workspaces.dragTarget = 0
        if (target > 0) {
            Workspaces.moveWindow(tileWin.address, target, lastShown, tileWin.label)
            Workspaces.closePreview()
        } else {
            Workspaces.leave()
        }
    }

    Component.onDestruction: {
        Workspaces.dragging = false
        Workspaces.dragTarget = 0
    }

    Rectangle {
        id: panel

        width: root.panelWidth
        height: col.implicitHeight + 26
        radius: 18
        color: root.c.ink
        border.width: 1
        border.color: root.c.hairline
        visible: opacity > 0.01
        opacity: root.open ? 1 : 0
        y: root.open ? 0 : -4

        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }

        Behavior on y {
            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            onHoveredChanged: Workspaces.pointerInside = hovered
        }

        Column {
            id: col

            x: 14
            y: 14
            width: root.mapWidth

            Item {
                width: parent.width
                height: 30

                Text {
                    x: 6
                    y: 4
                    text: "WORKSPACE " + root.lastShown
                    color: root.c.text
                    renderType: Text.CurveRendering
                    font.family: Theme.displayFont
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1.6
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    y: 2
                    text: root.realCount === 0 ? "Empty" : root.realCount + (root.realCount === 1 ? " window" : " windows")
                    color: root.c.faint
                    renderType: Text.CurveRendering
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            Rectangle {
                id: map

                width: root.mapWidth
                height: root.mapHeight
                radius: 10
                color: Theme.tone("#070709")
                border.width: 1
                border.color: root.c.hairline
                clip: true

                // The 38 px the bar reserves, drawn faintly so the map reads as the real screen.
                Rectangle {
                    width: parent.width
                    height: Math.round(38 / root.screenH * map.height)
                    color: Qt.alpha(Theme.imperial.foreground, 0.03)

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: root.c.hairline
                    }
                }

                Text {
                    visible: root.realCount === 0
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    lineHeight: 1.4
                    text: "Nothing here yet\nDrop a window on this number to start it"
                    color: root.c.faint
                    renderType: Text.CurveRendering
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Repeater {
                    model: root.tiles

                    delegate: TileView {
                        required property var modelData

                        win: modelData
                        mapW: map.width
                        mapH: map.height
                        screenW: root.screenW
                        screenH: root.screenH

                        onDragBegan: {
                            ghost.mark = modelData.mark
                            ghost.label = modelData.label
                            ghost.capture = Workspaces.toplevelFor(modelData.address)
                            ghost.aspect = modelData.h > 0 && modelData.w > 0 ? modelData.h / modelData.w : 0.5
                            Workspaces.dragging = true
                        }
                        onDragMoved: (wx, wy) => root.dragTo(wx, wy)
                        onDragEnded: (wx, wy) => {
                            root.dragTo(wx, wy)
                            root.dropAt(modelData)
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: 32

                Text {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 3
                    text: !Workspaces.dragging ? "Drag a window onto a number to move it"
                        : Workspaces.dragTarget > 0 ? "Move to workspace " + Workspaces.dragTarget
                        : "Drop it on a number"
                    color: Workspaces.dragging && Workspaces.dragTarget > 0 ? root.c.text : root.c.faint
                    renderType: Text.CurveRendering
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }
        }
    }

    // A miniature of the window under the pointer while dragging (it can only be drawn inside this window; the numbers light
    // up in the bar). Live capture when there is one, else the app's mark and title.
    Rectangle {
        id: ghost

        property var capture: null
        property real aspect: 0.5
        property string mark: ""
        property string label: ""

        visible: Workspaces.dragging
        z: 10
        width: 220
        height: Math.max(40, Math.min(180, Math.round(width * aspect)))
        radius: 6
        color: Theme.tone("#121216")
        border.width: 1
        border.color: Qt.alpha(Theme.imperial.foreground, 0.4)
        rotation: -1.5

        Text {
            anchors.centerIn: parent
            width: parent.width - 16
            horizontalAlignment: Text.AlignHCenter
            visible: !ghostShot.hasContent
            text: ghost.mark + "  " + ghost.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.c.text
            renderType: Text.CurveRendering
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }

        ScreencopyView {
            id: ghostShot

            anchors.fill: parent
            anchors.margins: 1
            captureSource: ghost.capture
            live: Workspaces.dragging
            paintCursor: false
            visible: hasContent
            layer.enabled: true     // flatten: a transparent window must not make the ghost see-through
        }
    }

    // After a move: a quiet row where the panel was, with Undo for 5 s (services/Workspaces.qml owns the timer).
    Rectangle {
        id: toast

        readonly property var info: Workspaces.undoInfo

        width: toastRow.implicitWidth + 28
        height: 36
        radius: 14
        color: root.c.ink
        border.width: 1
        border.color: root.c.hairline
        visible: opacity > 0.01
        opacity: info !== null && !root.open ? 1 : 0
        y: opacity > 0.5 ? 0 : -4

        Behavior on opacity {
            NumberAnimation { duration: 180 }
        }

        Behavior on y {
            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
        }

        // Keep the last message while the toast fades out.
        property string message: ""
        onInfoChanged: if (info) message = info.label + " moved to workspace " + info.to

        Row {
            id: toastRow

            x: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: toast.message
                textFormat: Text.PlainText
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 300)
                color: root.c.muted
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Rectangle {
                width: undoText.implicitWidth + 16
                height: 26
                anchors.verticalCenter: parent.verticalCenter
                radius: 8
                color: undoArea.containsMouse ? root.c.rowHover : "transparent"

                Text {
                    id: undoText

                    anchors.centerIn: parent
                    text: "Undo"
                    color: root.c.text
                    renderType: Text.CurveRendering
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: undoArea

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Workspaces.undo()
                }
            }
        }
    }
}
