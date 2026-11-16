import QtQuick

import "../theme"

// The selected day's load as isometric slabs (Isoflow `block`, assets/iso), one per event, up to five. They drop in
// one after another whenever `day` changes. An empty day gets the cron clock, napping. Prototype:
// prototypes/island-views/index.html
Item {
    id: stack

    property int count: 0
    property string day: ""      // any string that changes with the selected day; a change replays the drop

    readonly property int shown: Math.min(count, 5)
    readonly property bool napping: count === 0
    property int generation: 0

    width: 60
    height: 70

    onDayChanged: generation++
    onCountChanged: generation++

    Repeater {
        // A new model each generation rebuilds the delegates, so every slab drops again.
        model: stack.generation >= 0 ? stack.shown : 0

        delegate: Image {
            id: slab

            required property int index

            x: 0
            z: index
            width: 60
            height: 60
            source: Qt.resolvedUrl("../assets/iso/block.svg")
            sourceSize: Qt.size(120, 120)
            smooth: true
            fillMode: Image.PreserveAspectFit
            opacity: 0
            y: 26 - index * 7 - 40

            readonly property real rest: 26 - index * 7

            Component.onCompleted: drop.start()

            SequentialAnimation {
                id: drop

                PauseAnimation { duration: 120 + slab.index * 90 }
                ParallelAnimation {
                    NumberAnimation { target: slab; property: "y"; to: slab.rest; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                    NumberAnimation { target: slab; property: "opacity"; to: 1; duration: 160 }
                }
            }
        }
    }

    Image {
        x: 0
        y: 10
        width: 60
        height: 60
        visible: stack.napping
        source: Qt.resolvedUrl("../assets/iso/cronjob.svg")
        sourceSize: Qt.size(120, 120)
        smooth: true
        fillMode: Image.PreserveAspectFit
    }

    // Two "z" drifting up and away from the clock while it naps.
    Repeater {
        model: 2

        delegate: Text {
            id: zed

            required property int index

            renderType: Text.CurveRendering
            text: "z"
            color: Theme.imperial.faint
            font.family: Theme.displayFont
            font.pixelSize: 10
            font.weight: Font.DemiBold
            opacity: 0
            visible: stack.napping

            SequentialAnimation {
                running: stack.napping && stack.visible
                loops: Animation.Infinite

                PauseAnimation { duration: zed.index * 1400 }
                ParallelAnimation {
                    NumberAnimation { target: zed; property: "x"; from: 46; to: 60; duration: 2800; easing.type: Easing.InQuad }
                    NumberAnimation { target: zed; property: "y"; from: 20; to: -12; duration: 2800; easing.type: Easing.InQuad }
                    NumberAnimation { target: zed; property: "scale"; from: 0.7; to: 1.15; duration: 2800 }
                    SequentialAnimation {
                        NumberAnimation { target: zed; property: "opacity"; from: 0; to: 1; duration: 560 }
                        NumberAnimation { target: zed; property: "opacity"; to: 0; duration: 2240 }
                    }
                }
                PauseAnimation { duration: (1 - zed.index) * 1400 }
            }
        }
    }
}
