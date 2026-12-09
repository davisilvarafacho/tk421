import QtQuick
import Quickshell.Io

import "../services"
import "../theme"
import "logic.js" as Logic
import "../widgets/logic.js" as WidgetLogic

// CPU, RAM and disk as three filled shapes (hexagon, rounded square, circle), with the CPU temperature on a small
// round badge hung on the hexagon's upper right edge, as in Caelestia's lock.
Tile {
    id: root

    property bool active: false
    property real sideWidth: 391
    property real disk: 0
    readonly property real fontScale: {
        const diff = sideWidth / 391 - 1
        return 1 + Math.pow(Math.abs(diff), 0.8) * Math.sign(diff)
    }
    readonly property real gauge: (width - 32 - 32) / 3

    implicitHeight: gauge + 32

    Process {
        id: df
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = WidgetLogic.parseDf(text)
                if (d)
                    root.disk = 100 * d.used / d.size
            }
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: df.running = true
    }

    Row {
        x: 16
        y: 16
        spacing: 16

        ResourceGauge {
            id: cpu

            width: root.gauge
            shape: "Hexagon"
            icon: "memory"
            key: "CPU"
            value: Resources.cpu
            fontScale: root.fontScale
            running: root.active

            // Temperature badge (only once the detail sample has a reading).
            Item {
                readonly property var edge: Logic.outlinePoint("Hexagon", -45, cpu.width)
                readonly property int labelSize: Math.round(14 * cpu.width / 112)
                readonly property int size: { const s = Math.round(labelSize * 2.9); return s + s % 2 }

                visible: Resources.cpuTemp >= 0
                width: size
                height: size
                x: edge.x - size / 2 + 12
                y: Math.max(edge.y - size / 2, -15)

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.imperial.surfaceAlt
                    border.width: 1
                    border.color: Qt.alpha(Theme.imperial.foreground, 0.12)
                }

                Text {
                    anchors.centerIn: parent
                    text: Math.round(Resources.cpuTemp) + "°"
                    color: Theme.imperial.text
                    font.family: Theme.fontFamily
                    font.pixelSize: parent.labelSize
                    font.weight: Font.DemiBold
                }
            }
        }

        ResourceGauge {
            width: root.gauge
            shape: "RoundSquare"
            icon: "memory_alt"
            key: "RAM"
            value: Resources.ram
            fontScale: root.fontScale
            running: root.active
        }

        ResourceGauge {
            width: root.gauge
            shape: "Circle"
            icon: "hard_drive"
            key: "DISK"
            value: root.disk
            fontScale: root.fontScale
            running: root.active
        }
    }
}
