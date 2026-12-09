import QtQuick
import QtQuick.Shapes

import "../services"
import "../theme"
import "../notifications/logic.js" as Logic

// The comms log on the lock: the newest conversations (read-only), or, when there are none, the relay tower of the
// empty comms log (notifications/NotificationCenter.qml) sending slow rings across its floor.
Tile {
    id: root

    property bool active: false
    property double now: Date.now()
    readonly property var groups: Logic.conversations(Notifications.history, now)

    Timer {
        interval: 30000
        repeat: true
        running: root.active
        onTriggered: root.now = Date.now()
    }

    Item {
        id: header

        x: 20
        y: 18
        width: parent.width - 40
        height: 16

        TileLabel {
            anchors.verticalCenter: parent.verticalCenter
            text: "Comms log"
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: Notifications.unreadCount > 0
            text: Notifications.unreadCount + " new"
            color: Theme.imperial.faint
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    Item {
        id: area

        x: 16
        y: header.y + header.height + 12
        width: parent.width - 32
        height: parent.height - y - 16
        clip: true

        Column {
            width: parent.width
            spacing: 4

            Repeater {
                model: root.groups.slice(0, Math.max(1, Math.floor((area.height + 4) / 66)))

                CommsRow {
                    required property var modelData
                    width: area.width
                    group: modelData
                    now: root.now
                }
            }
        }

        // Empty: the relay tower, still listening.
        Item {
            id: empty

            readonly property bool live: visible && root.active && !Notifications.dnd

            anchors.centerIn: parent
            width: 320
            height: 180 + 50
            visible: root.groups.length === 0

            Item {
                id: scene

                readonly property real gx: 160
                readonly property real gy: 128
                property real phase: 0

                width: 320
                height: 180

                Image {
                    x: 0
                    y: scene.gy - 126 * 0.8         // floor.svg's ground point is (200, 126) of 400 x 148
                    width: 320
                    height: 118
                    source: Qt.resolvedUrl("../assets/iso/floor.svg")
                    sourceSize: Qt.size(640, 236)
                    opacity: 0.9
                }

                NumberAnimation on phase {
                    from: 0
                    to: 1
                    duration: 4200
                    loops: Animation.Infinite
                    running: empty.live
                }

                Repeater {
                    model: 3

                    Shape {
                        id: ring

                        required property int index
                        readonly property real p: (scene.phase + index / 3) % 1

                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        visible: empty.live
                        opacity: 0.55 * (1 - p)

                        ShapePath {
                            strokeColor: Theme.imperial.bright
                            strokeWidth: 1
                            fillColor: "transparent"

                            PathAngleArc {
                                centerX: scene.gx
                                centerY: scene.gy
                                radiusX: 124 * (0.18 + 0.82 * ring.p)
                                radiusY: 62 * (0.18 + 0.82 * ring.p)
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

                Rectangle {
                    x: scene.gx - 2.5
                    y: tower.y - 2
                    width: 5
                    height: 5
                    radius: 2.5
                    color: Theme.imperial.bright
                    opacity: Notifications.dnd ? 0.18 : 1

                    SequentialAnimation on opacity {
                        running: empty.live
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                        PropertyAction { value: 0.25 }
                        PauseAnimation { duration: 720 }
                        PropertyAction { value: 1 }
                        PauseAnimation { duration: 1680 }
                    }
                }
            }

            Column {
                y: scene.height + 4
                width: parent.width
                spacing: 4

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "No transmissions"
                    color: Theme.imperial.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    renderType: Text.CurveRendering
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Notifications.dnd ? "Off the air." : "All channels clear. Still listening."
                    color: Theme.imperial.faint
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    renderType: Text.CurveRendering
                }
            }
        }
    }
}
