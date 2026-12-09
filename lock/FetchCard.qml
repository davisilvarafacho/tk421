import QtQuick
import Quickshell
import Quickshell.Io

import "../theme"
import "logic.js" as Logic

// Caelestia's fetch block in the TK-421 language: a prompt chip, the Death Star mark, four Monaspace lines and the
// TK421-Imperial-Mono terminal palette (terminal/TK421-Imperial-Mono, colours 0-7).
Tile {
    id: root

    property bool active: false
    property real sideWidth: 391
    property real rootHeight: 724

    property string os: "Linux"
    property string uptime: ""
    readonly property int monoSize: sideWidth > 400 ? 15 : 14
    readonly property var palette: ["#1A1A21", "#7F7D84", "#918F95", "#A2A0A3", "#8A8E99", "#B0AEB2", "#C0BEBF", "#CFCDCA"]
    readonly property var lines: {
        const out = []
        if (rootHeight > 600)
            out.push(["OS", os])
        if (rootHeight > 500)
            out.push(["WM", "Hyprland"])
        out.push(["USER", Quickshell.env("USER") || "tk421"])
        out.push(["UP", uptime])
        return out
    }

    implicitHeight: column.implicitHeight + 48

    FileView {
        path: "/etc/os-release"
        onLoaded: root.os = Logic.osName(text())
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: root.uptime = Logic.uptimeShort(Number(text().split(" ")[0]))
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.active
        onTriggered: uptimeFile.reload()
    }

    Column {
        id: column

        x: 26
        y: 24
        width: parent.width - 52
        spacing: 8

        Row {
            spacing: 12

            Rectangle {
                width: prompt.implicitWidth + 20
                height: prompt.implicitHeight + 12
                radius: 8
                color: Theme.imperial.bright

                Text {
                    id: prompt
                    anchors.centerIn: parent
                    text: ">"
                    color: Theme.imperial.ink
                    font.family: Theme.monoFont
                    font.pixelSize: root.monoSize
                    font.weight: Font.DemiBold
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "tk421fetch"
                color: Theme.imperial.text
                font.family: Theme.monoFont
                font.pixelSize: root.monoSize
            }
        }

        Row {
            spacing: 26

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 116
                height: 116
                visible: root.sideWidth > 320
                source: Qt.resolvedUrl("../assets/deathstar.svg")
                sourceSize: Qt.size(232, 232)
                opacity: 0.92
                smooth: true
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                topPadding: 12
                bottomPadding: 12
                spacing: 11

                Repeater {
                    model: root.lines

                    Row {
                        required property var modelData

                        Text {
                            width: root.monoSize * 3.4
                            text: modelData[0]
                            color: Theme.imperial.faint
                            font.family: Theme.monoFont
                            font.pixelSize: root.monoSize
                        }

                        Text {
                            text: modelData[1]
                            textFormat: Text.PlainText
                            color: Theme.imperial.text
                            font.family: Theme.monoFont
                            font.pixelSize: root.monoSize
                        }
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 8
            spacing: 20
            visible: root.rootHeight > 570

            Repeater {
                model: root.palette.slice(0, Math.max(0, Math.min(8, Math.floor((column.width + 20) / 46))))

                Rectangle {
                    required property string modelData

                    width: 26
                    height: 26
                    radius: 7
                    color: modelData
                    border.width: 1
                    border.color: Theme.imperial.hairline
                }
            }
        }
    }
}
