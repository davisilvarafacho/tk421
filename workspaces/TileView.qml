import QtQuick
import Quickshell.Wayland

import "../components"
import "../services"
import "../theme"
import "logic.js" as Logic

// One window in the workspace preview: where it really sits on the screen, showing its live content (a ScreencopyView of that
// toplevel, which also works for windows on other workspaces). Without a capture it falls back to a card with the app's mark and
// title. A title chip appears on hover. A pinned window (the Picture-in-Picture) carries a pin badge: it follows the user across
// workspaces and cannot be moved. Prototype: prototypes/workspaces/live.html
Item {
    id: tile

    property var win: null              // an entry of Logic.previewWindows
    property real mapW: 0               // size of the screen map this tile sits in
    property real mapH: 0
    property real screenW: 2560
    property real screenH: 1080
    property bool lifted: false         // being dragged: the card stays behind, dimmed

    readonly property var r: Logic.tileRect(win, screenW, screenH)
    readonly property bool pinned: win ? !win.movable : false
    readonly property bool hot: hover.hovered && !pinned

    // The Wayland toplevel to capture (null until the compositor has announced it).
    property var source: null
    function resolve() {
        source = win ? Workspaces.toplevelFor(win.address) : null
    }
    Component.onCompleted: resolve()

    Connections {
        target: Workspaces

        function onWindowsChanged() {
            tile.resolve()
        }
    }

    x: Math.round(r.x * mapW)
    y: Math.round(r.y * mapH)
    width: Math.max(10, Math.round(r.w * mapW))
    height: Math.max(10, Math.round(r.h * mapH))
    opacity: lifted ? 0.25 : 1

    // A drag must not outlive its tile (the preview was rebuilt under the pointer).
    Component.onDestruction: {
        if (lifted) {
            Workspaces.dragging = false
            Workspaces.dragTarget = 0
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: 160 }
    }

    // Fallback while there is no capture: the app's mark and title on a dark card.
    Rectangle {
        anchors.fill: parent
        radius: 5
        color: Theme.tone("#121216")
        visible: !shot.hasContent

        Column {
            anchors.centerIn: parent
            spacing: 6
            width: parent.width - 16

            Rectangle {
                width: 22
                height: 22
                radius: 7
                color: Theme.tone("#26262D")
                anchors.horizontalCenter: parent.horizontalCenter

                Text {
                    anchors.centerIn: parent
                    text: tile.win ? tile.win.mark : ""
                    textFormat: Text.PlainText
                    color: Theme.imperial.muted
                    renderType: Text.CurveRendering
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }

            Text {
                visible: tile.height > 54
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                // Window titles come from the apps: never rich text.
                text: tile.win ? tile.win.label : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.imperial.muted
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }

    // The window itself, live while the preview is open (the capture stops when the panel closes).
    ScreencopyView {
        id: shot

        anchors.fill: parent
        captureSource: tile.source
        live: Workspaces.shown > 0
        paintCursor: false
        visible: hasContent
        // A window with transparency (a terminal with background opacity) must not make the panel see-through: flatten it first.
        layer.enabled: true
    }

    // Edge: faint at rest, bright under the pointer (not for the pinned window, which cannot be moved).
    Rectangle {
        anchors.fill: parent
        radius: 5
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Theme.imperial.foreground, tile.hot ? 0.55 : tile.pinned ? 0.2 : 0.13)

        Behavior on border.color {
            ColorAnimation { duration: 140 }
        }
    }

    // Title chip, bottom-left, on hover only.
    Rectangle {
        anchors {
            left: parent.left
            bottom: parent.bottom
            leftMargin: 6
            bottomMargin: 6
        }
        width: Math.min(chipRow.implicitWidth + 14, tile.width - 12)
        height: 24
        radius: 9
        color: Qt.alpha(Theme.imperial.ink, 0.82)
        border.width: 1
        border.color: Theme.imperial.hairline
        opacity: hover.hovered && !tile.lifted ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 140 }
        }

        Row {
            id: chipRow

            x: 5
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Rectangle {
                width: 16
                height: 16
                radius: 5
                color: Theme.tone("#26262D")

                Text {
                    anchors.centerIn: parent
                    text: tile.win ? tile.win.mark : ""
                    textFormat: Text.PlainText
                    color: Theme.imperial.muted
                    renderType: Text.CurveRendering
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                }
            }

            Text {
                width: Math.min(implicitWidth, tile.width - 12 - 14 - 22)
                anchors.verticalCenter: parent.verticalCenter
                text: tile.win ? tile.win.label + (tile.pinned ? " · follows you" : "") : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.imperial.text
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }

    // The pinned window follows the user across workspaces.
    Rectangle {
        visible: tile.pinned
        anchors {
            top: parent.top
            right: parent.right
            topMargin: 5
            rightMargin: 5
        }
        width: 18
        height: 18
        radius: 6
        color: Qt.alpha(Theme.imperial.ink, 0.8)
        border.width: 1
        border.color: Theme.imperial.hairline

        Icon {
            anchors.centerIn: parent
            name: "keep"
            size: 10
            color: Theme.imperial.muted
        }
    }

    HoverHandler {
        id: hover
        cursorShape: tile.pinned ? Qt.ArrowCursor : Qt.OpenHandCursor
    }

    // Dragging a movable tile: it only counts after 5 px of travel. While the button is held the compositor keeps sending the
    // pointer to this surface even outside it, so the positions (in the panel window's coordinates) may fall on the bar's numbers.
    signal dragBegan()
    signal dragMoved(real wx, real wy)
    signal dragEnded(real wx, real wy)

    MouseArea {
        id: dragArea

        property point origin
        property bool started: false

        anchors.fill: parent
        enabled: !tile.pinned
        cursorShape: started ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: mouse => {
            started = false
            origin = Qt.point(mouse.x, mouse.y)
        }

        onPositionChanged: mouse => {
            if (!pressed)
                return
            if (!started) {
                if (Math.hypot(mouse.x - origin.x, mouse.y - origin.y) < 5)
                    return
                started = true
                tile.lifted = true
                tile.dragBegan()
            }
            const p = dragArea.mapToItem(null, mouse.x, mouse.y)
            tile.dragMoved(p.x, p.y)
        }

        onReleased: mouse => finish(mouse.x, mouse.y)
        onCanceled: finish(-10000, -10000)

        function finish(mx, my) {
            if (!started)
                return
            started = false
            tile.lifted = false
            const p = dragArea.mapToItem(null, mx, my)
            tile.dragEnded(p.x, p.y)
        }
    }
}
