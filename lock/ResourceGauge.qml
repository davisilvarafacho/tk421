import QtQuick

import "../components"
import "../theme"
import "logic.js" as Logic

// One resource as a filled shape (Caelestia's resource blobs, here precise polygons): the outline on graphite, a
// faint white water line at `value` (0..100) that waves slowly, the icon, the percentage and an Orbitron key.
Item {
    id: root

    property string shape: "Hexagon"
    property string icon: "memory"
    property string key: "CPU"
    property real value: 0
    property real fontScale: 1
    property bool running: true

    property real shown: value
    property real phase: Math.random() * 6

    implicitHeight: width

    Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }

    NumberAnimation on phase {
        running: root.running
        from: 0
        to: Math.PI * 2
        duration: 4400
        loops: Animation.Infinite
    }

    onPhaseChanged: canvas.requestPaint()
    onShownChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const s = width
            const outline = Logic.shape(root.shape, s, s)
            ctx.path = outline
            ctx.fillStyle = Theme.tone("#121216")
            ctx.fill()
            ctx.save()
            ctx.path = outline
            ctx.clip()
            const top = s * (1 - Math.max(0, Math.min(100, root.shown)) / 100)
            const amp = s * 0.018
            ctx.beginPath()
            for (let i = 0; i <= 24; i++) {
                const x = s * i / 24
                const y = top + amp * Math.sin(Math.PI * 4 * i / 24 + root.phase)
                if (i === 0)
                    ctx.moveTo(x, y)
                else
                    ctx.lineTo(x, y)
            }
            ctx.lineTo(s, s)
            ctx.lineTo(0, s)
            ctx.closePath()
            ctx.fillStyle = Qt.alpha(Theme.imperial.bright, 0.10)
            ctx.fill()
            ctx.beginPath()
            for (let j = 0; j <= 24; j++) {
                const x = s * j / 24
                const y = top + amp * Math.sin(Math.PI * 4 * j / 24 + root.phase)
                if (j === 0)
                    ctx.moveTo(x, y)
                else
                    ctx.lineTo(x, y)
            }
            ctx.strokeStyle = Qt.alpha(Theme.imperial.bright, 0.35)
            ctx.lineWidth = 1
            ctx.stroke()
            ctx.restore()
            ctx.path = outline
            ctx.strokeStyle = Qt.alpha(Theme.imperial.foreground, 0.09)
            ctx.lineWidth = 1
            ctx.stroke()
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 2

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.icon
            size: Math.round(20 * root.fontScale)
            color: Theme.imperial.muted
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.value.toFixed(1) + "%"
            color: Theme.imperial.bright
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(30 * root.fontScale)
            font.weight: Font.DemiBold
            font.letterSpacing: -0.5
            font.features: { "tnum": 1 }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.key
            color: Theme.imperial.faint
            font.family: Theme.displayFont
            font.pixelSize: 9
            font.letterSpacing: 2.2
            renderType: Text.CurveRendering
        }
    }
}
