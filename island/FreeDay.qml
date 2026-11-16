import QtQuick

import "../theme"

// Empty day in the island's calendar view: "clear skies". A figure (Isoflow `user`) stands on a plinth over the iso
// floor while a cloud drifts by and the sun (Isoflow `sphere`) travels an arc that follows the hour of the day: on
// today it is where the sun is now, on any other day it sits at noon; between 18:00 and 06:00 it is a dim moon.
Item {
    id: scene

    property real hour: 12      // 0..24, fractional
    readonly property bool night: hour < 6 || hour >= 18
    // 0 at the left horizon, 1 at the right one; the night runs its own arc.
    readonly property real arc: night ? (((hour + 6) % 24) / 12) : (hour - 6) / 12

    width: 300
    height: 200

    function iso(name) {
        return Qt.resolvedUrl("../assets/iso/" + name + ".svg")
    }

    IsoTile {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 78
        width: 280
    }

    // The sun (or moon) behind everything, on a half ellipse over the scene.
    Image {
        readonly property real cx: 150 - 118 * Math.cos(Math.PI * scene.arc)
        readonly property real cy: 112 - 92 * Math.sin(Math.PI * scene.arc)

        x: cx - width / 2
        y: cy - height / 2
        width: 30
        height: 30
        source: scene.iso("sphere")
        sourceSize: Qt.size(60, 60)
        fillMode: Image.PreserveAspectFit
        opacity: scene.night ? 0.35 : 0.95

        Behavior on x { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    }

    Image {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 100
        width: 120
        height: 75
        source: scene.iso("block")
        sourceSize: Qt.size(240, 150)
        fillMode: Image.PreserveAspectFit
    }

    // The figure, breathing very slightly.
    Image {
        id: figure

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: 2
        y: 84
        width: 50
        height: 50
        source: scene.iso("user")
        sourceSize: Qt.size(100, 100)
        fillMode: Image.PreserveAspectFit
        transformOrigin: Item.Bottom

        SequentialAnimation on scale {
            running: scene.visible
            loops: Animation.Infinite
            NumberAnimation { from: 1; to: 1.025; duration: 2200; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.025; to: 1; duration: 2200; easing.type: Easing.InOutSine }
        }
    }

    // A cloud crossing the sky slowly, bobbing a little, faded at both ends.
    Image {
        id: cloud

        property real t: 0

        x: -60 + t * 360
        y: 18 + 4 * Math.sin(t * Math.PI * 6)
        width: 52
        height: 56
        source: scene.iso("cloud")
        sourceSize: Qt.size(104, 112)
        fillMode: Image.PreserveAspectFit
        opacity: Math.min(1, Math.min(t, 1 - t) * 6) * 0.9

        NumberAnimation on t {
            running: scene.visible
            loops: Animation.Infinite
            from: 0
            to: 1
            duration: 38000
        }
    }
}
