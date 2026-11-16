import QtQuick

// A graphite ball (Isoflow `sphere`) on a slab (`block`), bouncing to the bass of the live spectrum; `hop()` sends it
// high (a track change). Physics run on a FrameAnimation only while it moves or music plays. Prototype:
// prototypes/island-views/index.html
Item {
    id: toy

    property real bass: 0      // 0..1, the lowest cava bands
    property bool playing: false

    property real lift: 0      // px above the slab
    property real speed: 0     // px per frame at 60 fps
    property bool kick: false

    function hop() {
        kick = true
    }

    width: 112
    height: 112

    FrameAnimation {
        id: frames

        running: toy.visible && (toy.playing || toy.lift > 0 || toy.kick)
        onTriggered: {
            const k = Math.min(3, frames.frameTime * 60)      // frames' worth of time, so the motion keeps its speed
            if (toy.kick) {
                toy.speed = Math.max(toy.speed, 7.5)
                toy.kick = false
            }
            if (toy.lift <= 0.5 && toy.playing && toy.bass > 0.55)
                toy.speed = Math.max(toy.speed, 1.8 + toy.bass * 2.6)
            toy.speed -= 0.42 * k
            toy.lift = Math.max(0, toy.lift + toy.speed * k)
            if (toy.lift === 0)
                toy.speed = 0
        }
    }

    Image {
        x: 12
        y: toy.height - height
        width: 88
        height: 88
        source: Qt.resolvedUrl("../assets/iso/block.svg")
        sourceSize: Qt.size(176, 176)
        smooth: true
        fillMode: Image.PreserveAspectFit
    }

    // Its shadow shrinks and fades as the ball rises.
    Rectangle {
        readonly property real s: 1 - Math.min(0.55, toy.lift / 60)

        x: 42
        y: toy.height - 39 - height
        width: 28
        height: 10
        radius: 5
        color: "#000000"
        opacity: 0.4 + s * 0.4
        scale: s
    }

    Image {
        id: ball

        readonly property real squash: toy.lift === 0 && toy.playing ? 1 - Math.min(0.12, toy.bass * 0.12) : 1

        x: 37
        y: toy.height - 39 - height - toy.lift
        width: 38
        height: 38
        source: Qt.resolvedUrl("../assets/iso/sphere.svg")
        sourceSize: Qt.size(76, 76)
        smooth: true
        fillMode: Image.PreserveAspectFit
        rotation: toy.lift * 3
        transform: Scale {
            origin.x: 19
            origin.y: 38
            xScale: 2 - ball.squash
            yScale: ball.squash
        }
    }
}
