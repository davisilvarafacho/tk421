import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes

import "../components"
import "../services"
import "../theme"
import "logic.js" as Logic

// The comms log. It has no frame of its own: it hangs from the toolbar pill, exactly as wide, in the same opaque ink, so
// the pill seems to grow down into it (the pill squares its bottom corners while `Notifications.docked`). One entry per
// conversation (ConversationRow). Opened by the bell, IPC `notifications toggleCenter` or SUPER+N.
// Prototype: prototypes/notifications/comms.html
PanelWindow {
    id: win

    readonly property var c: Theme.imperial
    readonly property bool opened: Notifications.centerOpen
    readonly property real bottomGap: 8
    readonly property var groups: Logic.conversations(Notifications.history, now)

    property double now: Date.now()
    property var expandedKeys: []

    // The pill spans y 4..34; the log starts on its bottom hairline row and covers it.
    anchors {
        top: true
        right: true
        bottom: true
    }
    margins.top: 33
    margins.right: 30
    implicitWidth: Math.round(Notifications.dockWidth)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // Stay mapped while the close animation plays.
    visible: opened || sheet.height > 0

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "tk421-notifications"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Only the log takes input; the rest of the window is click-through.
    mask: Region { item: sheet }

    Binding {
        target: Notifications
        property: "docked"
        value: win.visible
    }

    component Ease: NumberAnimation {
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
    }

    onOpenedChanged: {
        now = Date.now()
        if (!opened)
            expandedKeys = []
    }

    // A click outside closes it. Held while a screenshot is being taken (Dropdown.held), so SUPER+S can capture it.
    HyprlandFocusGrab {
        windows: [win]
        active: win.opened && !Dropdown.held
        onCleared: Notifications.closeByGrab()
    }

    Shortcut {
        sequence: "Escape"
        enabled: win.opened
        onActivated: Notifications.setCenterOpen(false)
    }

    // Relative times ("4m") stay fresh while it is open.
    Timer {
        interval: 30000
        repeat: true
        running: win.opened
        onTriggered: win.now = Date.now()
    }

    Item {
        id: sheet

        // Height follows the content, capped by the screen.
        readonly property real full: Math.min(win.height - win.bottomGap,
            body.y + (list.count > 0 ? list.contentHeight : empty.height) + 12)

        width: win.width
        height: win.opened ? full : 0
        clip: true

        Behavior on height { Ease { duration: win.opened ? 520 : 340 } }

        // The hairline on the sides and bottom (no top edge: the pill is there), then the ink inside it.
        Rectangle {
            anchors.fill: parent
            color: win.c.hairline
            bottomLeftRadius: 22
            bottomRightRadius: 22
        }

        Rectangle {
            x: 1
            width: parent.width - 2
            height: parent.height - 1
            color: win.c.ink
            bottomLeftRadius: 21
            bottomRightRadius: 21
        }

        Item {
            id: content

            width: parent.width
            height: sheet.full
            opacity: win.opened ? 1 : 0

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: win.opened ? 140 : 0 }
                    NumberAnimation { duration: win.opened ? 320 : 140 }
                }
            }

            // Header: title, silence, purge.
            Item {
                id: header

                x: 22
                y: 16
                width: parent.width - 22 - 16
                height: 28

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1
                    text: "COMMS LOG"
                    color: win.c.text
                    renderType: Text.CurveRendering
                    font.family: Theme.displayFont
                    font.pixelSize: 11
                    font.letterSpacing: 2.2
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    HeadButton {
                        icon: "notifications_paused"
                        label: "Silence"
                        lit: Notifications.dnd
                        onClicked: Notifications.setDnd(!Notifications.dnd)
                    }

                    HeadButton {
                        label: "Purge"
                        enabled: Notifications.history.length > 0
                        opacity: enabled ? 1 : 0.35
                        onClicked: Notifications.clear()
                    }
                }
            }

            Text {
                id: silenced

                x: 22
                y: header.y + header.height + 8
                width: parent.width - 44
                // While the log is empty its own copy says it.
                height: visible ? implicitHeight : 0
                visible: Notifications.dnd && list.count > 0
                text: "Comms silenced. Critical alerts still come through."
                color: win.c.muted
                wrapMode: Text.Wrap
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Item {
                id: body

                x: 10
                y: silenced.y + silenced.height + (silenced.visible ? 10 : 2)
                width: parent.width - 20
                height: sheet.full - y - 12

                ListView {
                    id: list

                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    visible: count > 0

                    model: ScriptModel {
                        values: win.groups
                        objectProp: "key"
                    }

                    delegate: ConversationRow {
                        now: win.now
                        expanded: win.expandedKeys.indexOf(modelData.key) >= 0
                        onExpandRequested: win.expandedKeys = win.expandedKeys.concat([modelData.key])
                    }

                    add: Transition {
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
                    }

                    remove: Transition {
                        NumberAnimation { property: "opacity"; to: 0; duration: 140 }
                    }

                    displaced: Transition {
                        NumberAnimation { property: "y"; duration: 280; easing.type: Easing.OutCubic }
                    }
                }

                // Empty log: a relay tower on an isometric floor sending slow rings across it (nothing came in, still
                // listening). Silence stops the rings and dims the beacon: off the air.
                // Prototype: prototypes/notifications/empty.html
                Item {
                    id: empty

                    readonly property bool live: visible && win.opened && !Notifications.dnd

                    width: parent.width
                    height: emptyText.y + emptyText.height + 14
                    visible: list.count === 0

                    Item {
                        id: scene

                        // Ground point (centre of the rings, foot of the tower) in scene coordinates.
                        readonly property real gx: 160
                        readonly property real gy: 120

                        x: Math.round((parent.width - width) / 2)
                        y: 8
                        width: 320
                        height: 180

                        // The floor: an isometric grid (32x16 diamonds) fading out in an ellipse around the ground point.
                        Canvas {
                            readonly property color gridColor: Theme.imperial.text
                            onGridColorChanged: requestPaint()
                            anchors.fill: parent
                            onPaint: {
                                const ctx = getContext("2d")
                                ctx.reset()
                                ctx.save()
                                ctx.translate(scene.gx, scene.gy)
                                ctx.scale(1, 0.5)                       // the 2:1 isometric squash; lines become 45 degrees
                                const g = ctx.createRadialGradient(0, 0, 0, 0, 0, 150)
                                g.addColorStop(0, Qt.alpha(gridColor, 0.16))
                                g.addColorStop(0.6, Qt.alpha(gridColor, 0.06))
                                g.addColorStop(1, Qt.alpha(gridColor, 0))
                                ctx.strokeStyle = g
                                ctx.lineWidth = 0.7
                                ctx.beginPath()
                                for (let c = -320; c <= 320; c += 32) {
                                    ctx.moveTo(c - 160, -160); ctx.lineTo(c + 160, 160)
                                    ctx.moveTo(c + 160, -160); ctx.lineTo(c - 160, 160)
                                }
                                ctx.stroke()
                                ctx.restore()
                            }
                        }

                        // One phase drives the three rings, a third of a cycle apart.
                        property real phase: 0

                        NumberAnimation on phase {
                            from: 0
                            to: 1
                            duration: 4800
                            loops: Animation.Infinite
                            running: empty.live
                        }

                        Repeater {
                            model: 3

                            Shape {
                                id: ring

                                required property int index
                                readonly property real p: (scene.phase + 0.125 + index / 3) % 1
                                readonly property real t: 1 - Math.pow(1 - p, 4)     // ease-out: fast, then settling

                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer
                                visible: empty.live
                                opacity: p < 0.08 ? 0.38 * p / 0.08 : 0.38 * (1 - (t - 0.28) / 0.72)

                                ShapePath {
                                    strokeColor: win.c.text
                                    strokeWidth: 1
                                    fillColor: "transparent"

                                    PathAngleArc {
                                        centerX: scene.gx
                                        centerY: scene.gy
                                        radiusX: 124 * (0.18 + 0.82 * ring.t)
                                        radiusY: 62 * (0.18 + 0.82 * ring.t)
                                        startAngle: 0
                                        sweepAngle: 360
                                    }
                                }
                            }
                        }

                        Image {
                            id: tower

                            x: scene.gx - width / 2
                            y: scene.gy + 2 - height
                            height: 124
                            width: Math.round(height * 260.4 / 517.7)
                            sourceSize.height: 248
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            source: Qt.resolvedUrl("../assets/iso/tower.svg")
                        }

                        // The beacon on the tip: a slow blink while listening, nearly dark while silenced.
                        Item {
                            x: scene.gx - 4.5
                            y: tower.y - 3
                            width: 9
                            height: 9
                            opacity: Notifications.dnd ? 0.18 : 1

                            Item {
                            anchors.fill: parent

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: win.c.text
                                opacity: Notifications.dnd ? 0 : 0.18
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 3
                                height: 3
                                radius: 1.5
                                color: win.c.text
                            }

                            // Ends each cycle lit, so it rests at full opacity once stopped.
                            SequentialAnimation on opacity {
                                running: empty.live
                                loops: Animation.Infinite
                                alwaysRunToEnd: true
                                PropertyAction { value: 0.15 }
                                PauseAnimation { duration: 910 }
                                PropertyAction { value: 1 }
                                PauseAnimation { duration: 1490 }
                            }
                            }
                        }
                    }

                    Column {
                        id: emptyText

                        y: scene.y + scene.height + 4
                        width: parent.width
                        spacing: 2

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "No transmissions"
                            color: win.c.text
                            renderType: Text.CurveRendering
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: Notifications.dnd ? "Off the air. Critical alerts still come through."
                                                    : "All channels clear. Still listening."
                            color: win.c.muted
                            wrapMode: Text.Wrap
                            renderType: Text.CurveRendering
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}
