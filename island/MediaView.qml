import QtQuick

import "../components"
import "../services"
import "../theme"
import "daylogic.js" as Day

// The island's media view (720 x 340): the player's name top-left, the island clock in the middle (Island.qml), a
// chip top-right that jumps to the calendar; a big cover, title, artist and album, a live 48-band spectrum, a
// seekable progress line, transport, and a graphite ball bouncing to the bass. Prototype:
// prototypes/island-views/index.html
Item {
    id: root

    required property date today
    property var levels: []

    signal jump()

    readonly property var c: Theme.imperial
    readonly property int remaining: Day.left(Agenda.eventsOn(today), today.getHours() * 60 + today.getMinutes())
    property bool seeking: false
    property real seekTo: 0

    width: 720
    height: 340

    function fmt(seconds) {
        const s = Math.max(0, Math.floor(seconds))
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    // A track change sends the ball up, from the buttons or from the player itself.
    Connections {
        target: Media
        function onTitleChanged() {
            ball.hop()
        }
    }

    // Header: the player's name with a live dot (still and faint while paused).
    Row {
        x: 28
        y: 16
        height: 34
        spacing: 8
        visible: Media.present

        Rectangle {
            id: liveDot
            anchors.verticalCenter: parent.verticalCenter
            width: 6
            height: 6
            radius: 3
            color: Media.playing ? root.c.text : root.c.faint

            SequentialAnimation on opacity {
                running: Media.playing && root.visible
                loops: Animation.Infinite
                onRunningChanged: if (!running) liveDot.opacity = 1
                NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutSine }
            }
        }

        Text {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: Media.source
            textFormat: Text.PlainText
            color: root.c.muted
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    JumpChip {
        x: parent.width - 28 - width
        y: 18
        onClicked: root.jump()

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "calendar_today"
            size: Theme.iconSize.panel
            color: Theme.imperial.text
        }

        Text {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.locale("en_US").toString(root.today, "ddd d MMM")
            color: Theme.imperial.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        Text {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: root.remaining === 0 ? "Nothing left today" : root.remaining + " left today"
            color: Theme.imperial.muted
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    Item {
        anchors.fill: parent
        visible: Media.present

        Cover {
            x: 28
            y: 70
            width: 242
            height: 242
            radius: 18
            resolution: 484
        }

        Item {
            id: col

            x: 298
            y: 70
            width: 394
            height: 242

            Text {
                id: title
                renderType: Text.CurveRendering
                width: parent.width
                text: Media.title
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                lineHeight: 1.12
                color: root.c.text
                font.family: Theme.fontFamily
                font.pixelSize: 24
                font.weight: Font.DemiBold
                font.letterSpacing: -0.3
            }

            Text {
                renderType: Text.CurveRendering
                anchors.top: title.bottom
                anchors.topMargin: 6
                width: parent.width
                text: Media.artist + (Media.album !== "" ? "  ·  " + Media.album : "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.c.muted
                font.family: Theme.fontFamily
                font.pixelSize: 15
            }

            Spectrum {
                y: 104
                width: parent.width
                height: 44
                levels: root.levels
                bands: 48
                barWidth: 3
                fromBottom: true
            }

            // Progress: click or drag to seek (only when the player can).
            Item {
                id: seek

                readonly property real fraction: Media.length > 0
                    ? Math.max(0, Math.min(1, (root.seeking ? root.seekTo : Media.position) / Media.length)) : 0

                y: 158
                width: parent.width
                height: 18

                Rectangle {
                    y: 7
                    width: parent.width
                    height: 4
                    radius: 2
                    color: root.c.surfaceAlt

                    Rectangle {
                        width: parent.width * seek.fraction
                        height: parent.height
                        radius: 2
                        color: root.c.text
                    }
                }

                Rectangle {
                    x: parent.width * seek.fraction - 6
                    y: 3
                    width: 12
                    height: 12
                    radius: 6
                    color: root.c.text
                    scale: seekArea.containsMouse || root.seeking ? 1 : 0
                    visible: Media.canSeek

                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    id: seekArea

                    function at(x) {
                        return Math.max(0, Math.min(1, x / width)) * Media.length
                    }

                    anchors.fill: parent
                    enabled: Media.canSeek && Media.length > 0
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => {
                        root.seekTo = at(mouse.x)
                        root.seeking = true
                    }
                    onPositionChanged: mouse => {
                        if (root.seeking)
                            root.seekTo = at(mouse.x)
                    }
                    onReleased: {
                        Media.seek(root.seekTo)
                        root.seeking = false
                    }
                    onCanceled: root.seeking = false
                }
            }

            Text {
                renderType: Text.CurveRendering
                y: 180
                text: root.fmt(root.seeking ? root.seekTo : Media.position)
                color: root.c.faint
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }

            Text {
                renderType: Text.CurveRendering
                anchors.right: parent.right
                y: 180
                text: Media.length > 0 ? root.fmt(Media.length) : ""
                color: root.c.faint
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }

            Row {
                x: -6
                anchors.bottom: parent.bottom
                spacing: 8

                TransportButton { anchors.verticalCenter: parent.verticalCenter; glyph: "skip_previous"; onClicked: Media.previous() }
                TransportButton { anchors.verticalCenter: parent.verticalCenter; glyph: Media.playing ? "pause" : "play_arrow"; main: true; onClicked: Media.toggle() }
                TransportButton { anchors.verticalCenter: parent.verticalCenter; glyph: "skip_next"; onClicked: Media.next() }
            }

            IsoBall {
                id: ball

                x: parent.width - width + 10
                y: parent.height - height + 14
                bass: root.levels.length > 2 ? (root.levels[0] + root.levels[1] + root.levels[2]) / 3 : 0
                playing: Media.playing
            }
        }
    }

    // Empty state: no player. A turntable waiting for a record.
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 62
        visible: !Media.present
        spacing: 12

        Turntable { anchors.horizontalCenter: parent.horizontalCenter }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4

            Text {
                renderType: Text.CurveRendering
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Nothing playing"
                color: root.c.text
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: Font.Medium
            }

            Text {
                renderType: Text.CurveRendering
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Put a record on"
                color: root.c.muted
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
        }
    }
}
