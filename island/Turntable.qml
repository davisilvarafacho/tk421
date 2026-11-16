import QtQuick

import "../components"
import "../theme"

// No player in the island's media view: an isometric turntable (Isoflow `block` as the plinth, the record drawn as
// iso ellipses), the arm parked off the record, and a few notes drifting up, waiting for something to play.
Item {
    id: scene

    readonly property real squash: 0.577      // a circle lying on the iso floor

    width: 300
    height: 200

    IsoTile {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 78
        width: 280
    }

    Image {
        id: plinth

        anchors.horizontalCenter: parent.horizontalCenter
        y: 74
        width: 176
        height: 110
        source: Qt.resolvedUrl("../assets/iso/block.svg")
        sourceSize: Qt.size(352, 220)
        fillMode: Image.PreserveAspectFit
    }

    // The record: concentric circles squashed onto the plinth's top face.
    Item {
        id: record

        readonly property real d: 96

        x: 156 - d / 2
        y: 116 - d / 2
        width: d
        height: d
        transform: Scale { origin.x: record.d / 2; origin.y: record.d / 2; yScale: scene.squash }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#0A0A0C"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)
        }

        Repeater {
            model: 4

            delegate: Rectangle {
                required property int index

                readonly property real d: record.d - 18 - index * 14

                x: (record.d - d) / 2
                y: x
                width: d
                height: d
                radius: d / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.07)
            }
        }

        // Label and spindle.
        Rectangle {
            anchors.centerIn: parent
            width: 32
            height: 32
            radius: 16
            color: "#8E8B88"

            Rectangle {
                anchors.centerIn: parent
                width: 5
                height: 5
                radius: 2.5
                color: "#1A1A21"
            }
        }
    }

    // Tone arm: a pivot at the back right, the arm resting beside the record.
    Rectangle {
        x: record.x + record.d + 2
        y: 86
        width: 10
        height: 10
        radius: 5
        color: "#B9B7B4"
        border.width: 1
        border.color: "#000000"
    }

    Rectangle {
        x: record.x + record.d + 6
        y: 91
        width: 3
        height: 44
        radius: 1.5
        color: "#B9B7B4"
        rotation: 12
        transformOrigin: Item.Top

        Rectangle {
            x: -2
            y: parent.height - 4
            width: 7
            height: 9
            radius: 1.5
            color: "#D9D7D4"
        }
    }

    // Notes floating up from the record and fading out.
    Repeater {
        model: 3

        delegate: Icon {
            id: note

            required property int index

            name: "music_note"
            size: 14
            color: Theme.imperial.muted
            opacity: 0
            x: 120 + index * 22
            y: 70

            SequentialAnimation {
                running: scene.visible
                loops: Animation.Infinite

                PauseAnimation { duration: note.index * 1300 }
                ParallelAnimation {
                    NumberAnimation { target: note; property: "y"; from: 72; to: 4; duration: 3900; easing.type: Easing.OutQuad }
                    NumberAnimation { target: note; property: "x"; from: 116 + note.index * 24; to: 128 + note.index * 24; duration: 3900; easing.type: Easing.InOutSine }
                    SequentialAnimation {
                        NumberAnimation { target: note; property: "opacity"; from: 0; to: 0.9; duration: 700 }
                        NumberAnimation { target: note; property: "opacity"; to: 0; duration: 3200 }
                    }
                }
                PauseAnimation { duration: (2 - note.index) * 1300 }
            }
        }
    }
}
