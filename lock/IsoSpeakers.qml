import QtQuick

import "../theme"

import "logic.js" as Logic

// The cava card's "Silent" scene: a stereo pair of isometric speakers in the Isoflow style (assets/iso: light top
// #cccccf, left face #a1a1a4, right face #727275, black outline, a soft shadow to the right) on the launcher's floor
// grid. A still, dotted ring at each foot marks where the waves would come from; the standby lamps breathe slowly.
Item {
    id: root

    property bool running: true
    readonly property real k: height / 150
    readonly property var cabinets: [width / 2 - 78 * k, width / 2 + 78 * k].map(cx => Logic.speaker(cx, height - 34 * k, k))

    Image {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -2
        width: 360 * root.k
        height: width * 148 / 400
        source: Qt.resolvedUrl("../assets/iso/floor.svg")
        sourceSize: Qt.size(width * 2, height * 2)
        smooth: true
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: true

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const k = root.k
            const poly = (pts, fill, stroke, lw) => {
                ctx.beginPath()
                ctx.moveTo(pts[0][0], pts[0][1])
                for (let i = 1; i < pts.length; i++)
                    ctx.lineTo(pts[i][0], pts[i][1])
                ctx.closePath()
                if (fill) {
                    ctx.fillStyle = fill
                    ctx.fill()
                }
                if (stroke) {
                    ctx.strokeStyle = stroke
                    ctx.lineWidth = lw
                    ctx.lineJoin = "round"
                    ctx.stroke()
                }
            }
            for (const s of root.cabinets) {
                // dotted hush ring around the foot
                ctx.fillStyle = Qt.rgba(0.95, 0.94, 0.93, 0.18)
                const n = 44
                for (let i = 0; i < n; i++) {
                    const t = i / n * Math.PI * 2
                    ctx.beginPath()
                    ctx.arc(s.ground[0] + 46 * k * Math.cos(t), s.ground[1] + 23 * k * Math.sin(t), 0.7, 0, Math.PI * 2)
                    ctx.fill()
                }
                ctx.globalAlpha = 0.35
                poly(s.shadow, "#000000")
                ctx.globalAlpha = 1
                poly(s.top, "#cccccf", "#000000", 2.2 * k)
                poly(s.left, "#a1a1a4", "#000000", 2.2 * k)
                poly(s.right, "#727275", "#000000", 2.2 * k)
                poly(s.woofer[0], "#161618", "#000000", 1.2 * k)
                poly(s.woofer[1], "#3d3d40")
                poly(s.woofer[2], "#8a8a8d")
                poly(s.tweeter[0], "#161618", "#000000", 1 * k)
                poly(s.tweeter[1], "#9d9da0")
            }
        }
    }

    // Standby lamps: on, nothing playing.
    Repeater {
        model: root.cabinets

        Rectangle {
            required property var modelData
            required property int index

            x: modelData.led[0] - width / 2
            y: modelData.led[1] - height / 2
            width: 3.6 * root.k
            height: 3 * root.k
            radius: height / 2
            color: Theme.imperial.bright
            opacity: 0.18

            SequentialAnimation on opacity {
                running: root.running
                loops: Animation.Infinite
                NumberAnimation { to: 0.95; duration: 1800; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.18; duration: 1800; easing.type: Easing.InOutSine }
            }
        }
    }
}
