import QtQuick
import Quickshell
import Quickshell.Io

import "../services"
import "../theme"
import "logic.js" as Logic
import "../widgets/logic.js" as WidgetLogic

// Live spectrum in the island's style: 48 muted round bars mirrored around a centre line, read from
// `cava -p widgets/cava.conf` (the same 48-band raw output as the island's) only while the lock shows and music plays. Without a player, the "Silent" scene
// (IsoSpeakers) takes its place; paused, the bars rest flat.
Tile {
    id: root

    property bool active: false
    property bool tall: false
    readonly property int bands: 48
    property var levels: Array(bands).fill(0)
    readonly property bool silent: !Media.present
    readonly property bool live: Media.present && Media.playing

    implicitHeight: header.height + stage.height + footer.height + 18 + 16 + 20

    Process {
        running: root.active && root.live
        command: ["cava", "-p", Quickshell.shellPath("widgets/cava.conf")]
        stdout: SplitParser {
            onRead: line => root.levels = WidgetLogic.parseFrame(line, root.bands, 1000)
        }
        onRunningChanged: if (!running) root.levels = Array(root.bands).fill(0)
    }

    Item {
        id: header

        x: 22
        y: 18
        width: parent.width - 44
        height: 16

        TileLabel {
            anchors.verticalCenter: parent.verticalCenter
            text: "Cava"
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Logic.cavaState(Media.present, Media.playing)
            color: root.live ? Theme.imperial.text : Theme.imperial.faint
            font.family: Theme.fontFamily
            font.pixelSize: 12
            renderType: Text.CurveRendering

            Behavior on color { ColorAnimation { duration: 300 } }
        }
    }

    Item {
        id: stage

        x: 22
        y: header.y + header.height + 10
        width: parent.width - 44
        height: root.tall ? 260 : 150

        // Centre line.
        Rectangle {
            width: parent.width
            height: 1
            y: Math.round(parent.height / 2)
            color: Qt.alpha(Theme.imperial.foreground, 0.04)
            opacity: bars.opacity
        }

        Row {
            id: bars

            readonly property real barHeight: root.tall ? 220 : 112

            anchors.fill: parent
            spacing: (width - 3 * root.bands) / (root.bands - 1)
            opacity: root.silent ? 0 : 1

            Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

            Repeater {
                model: root.bands

                Item {
                    required property int index

                    width: 3
                    height: bars.height

                    Rectangle {
                        width: 3
                        height: Math.max(2, Math.round((root.levels[index] ?? 0) * bars.barHeight))
                        y: (parent.height - height) / 2
                        radius: 1.5
                        color: Theme.imperial.muted
                    }
                }
            }
        }

        IsoSpeakers {
            anchors.fill: parent
            running: root.active && root.silent
            opacity: root.silent ? 1 : 0
            visible: opacity > 0
            transform: Translate { y: root.silent ? 0 : 8; Behavior on y { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } } }

            Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        }
    }

    Item {
        id: footer

        x: 22
        y: stage.y + stage.height + 10
        width: parent.width - 44
        height: 14

        Text {
            text: root.bands + " bands"
            color: Theme.imperial.border
            font.family: Theme.fontFamily
            font.pixelSize: 11
            renderType: Text.CurveRendering
        }

        Text {
            anchors.right: parent.right
            text: "PipeWire"
            color: Theme.imperial.border
            font.family: Theme.fontFamily
            font.pixelSize: 11
            renderType: Text.CurveRendering
        }
    }
}
