import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

import "../theme"
import "logic.js" as Logic

// The centre column: the big Orbitron clock (hours white, minutes grey), the date, the TK-421 plaque, the password
// pill and the state line (wrong password, caps lock).
Item {
    id: root

    required property var session
    property real centerScale: 0.75
    property bool active: false
    property alias input: pw.input
    property bool caps: false

    readonly property real cw: 600 * centerScale
    readonly property int gap: Math.round(18 * centerScale)
    // Orbitron is far wider than Caelestia's condensed Google Sans: size the clock to fit the column.
    readonly property int clockPx: Math.round(Math.min(200 * centerScale, (cw * 0.94 - gap) / (fourDigits.advanceWidth / 100)))
    readonly property var line: Logic.stateLine(session, caps)

    function reshuffle() {
        pw.reshuffle()
    }

    width: cw

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    TextMetrics {
        id: fourDigits
        font.family: Theme.displayFont
        font.pixelSize: 100
        font.weight: Font.DemiBold
        text: "0000"
    }

    TextMetrics {
        id: hourMetrics
        font: hours.font
        text: hours.text
    }

    // Caps lock comes from Hyprland (the lock surface has no keyboard LED state of its own).
    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.caps = Logic.capsLock(text)
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: if (!devices.running) devices.running = true
    }

    Column {
        width: parent.width
        topPadding: 30
        spacing: 20

        // The clock box is the digits' tight height (Caelestia's calcTopOff trick).
        Item {
            id: clockBox

            readonly property real topOff: hourMetrics.tightBoundingRect.y - hourMetrics.boundingRect.y

            anchors.horizontalCenter: parent.horizontalCenter
            width: hours.implicitWidth + root.gap + minutes.implicitWidth
            height: hourMetrics.tightBoundingRect.height

            Text {
                id: hours
                y: -clockBox.topOff
                text: Qt.formatTime(clock.date, "HH")
                color: Theme.imperial.bright
                font.family: Theme.displayFont
                font.pixelSize: root.clockPx
                font.weight: Font.DemiBold
                renderType: Text.CurveRendering
            }

            Text {
                id: minutes
                anchors.right: parent.right
                y: -clockBox.topOff
                text: Qt.formatTime(clock.date, "mm")
                color: Theme.imperial.faint
                font: hours.font
                renderType: Text.CurveRendering
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("en_US").toString(clock.date, "dddd · d MMM").toUpperCase()
            color: Theme.imperial.muted
            font.family: Theme.displayFont
            font.pixelSize: 15
            font.weight: Font.Medium
            font.letterSpacing: 4.8
            renderType: Text.CurveRendering
        }

        Item {
            id: plaque

            readonly property int plateW: Math.round(root.cw * 0.62)
            readonly property int plateH: Math.round(plateW * 0.682)

            anchors.horizontalCenter: parent.horizontalCenter
            width: plateW
            height: plateH + Math.round(48 * root.centerScale) - 20

            Shape {
                y: parent.height - plaque.plateH
                width: plaque.plateW
                height: plaque.plateH
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Theme.imperial.surface
                    strokeColor: Theme.imperial.hairline
                    strokeWidth: 1
                    PathSvg { path: Logic.shape("Plaque", plaque.plateW, plaque.plateH) }
                }

                Image {
                    anchors.centerIn: parent
                    width: Math.round(plaque.plateH * 0.62)
                    height: width
                    source: Qt.resolvedUrl("../assets/helmet.svg")
                    sourceSize: Qt.size(width * 2, height * 2)
                    opacity: 0.9
                    smooth: true
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: -8
            bottomPadding: Math.max(0, Math.round(28 * root.centerScale) - 20)
            text: "TK-421"
            color: Theme.imperial.faint
            font.family: Theme.displayFont
            font.pixelSize: 12
            font.weight: Font.Medium
            font.letterSpacing: 4.3
            renderType: Text.CurveRendering
        }

        PasswordField {
            id: pw
            anchors.horizontalCenter: parent.horizontalCenter
            session: root.session
            maxWidth: root.cw * 0.8
        }

        // State line: the error flashes twice when it arrives; caps lock is a quiet grey note.
        Item {
            id: flashBox

            width: parent.width
            height: 20

            Text {
                id: stateText

                property string shown: ""

                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: shown
                textFormat: Text.PlainText
                color: root.line.error ? Theme.imperial.dangerText : Theme.imperial.muted
                font.family: Theme.fontFamily
                font.pixelSize: 13
                opacity: root.line.text !== "" ? 1 : 0
                scale: root.line.text !== "" ? 1 : 0.7

                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

                SequentialAnimation {
                    id: flash
                    loops: 2
                    NumberAnimation { target: flashBox; property: "opacity"; to: 0.3; duration: 200 }
                    NumberAnimation { target: flashBox; property: "opacity"; to: 1; duration: 200 }
                }
            }
        }
    }

    Connections {
        target: root

        function onLineChanged() {
            if (root.line.text !== "")
                stateText.shown = root.line.text
            if (root.line.error)
                flash.restart()
        }
    }
}
