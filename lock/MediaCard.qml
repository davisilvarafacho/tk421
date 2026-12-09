import QtQuick
import QtQuick.Effects

import "../services"
import "../theme"

// Now playing: the cover behind everything (grey, under 72 % ink), title, artist and transport. Without a player it
// says so and the buttons go dark.
Tile {
    id: root

    clip: true

    Item {
        id: artBox

        anchors.fill: parent
        anchors.margins: 1
        opacity: Media.present && art.status === Image.Ready ? 1 : 0
        visible: opacity > 0
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: artMask
        }

        Behavior on opacity { NumberAnimation { duration: 1000; easing.type: Easing.OutCubic } }

        Image {
            id: art

            anchors.fill: parent
            source: Media.art
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: art
            saturation: -1
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.imperial.ink
            opacity: 0.72
        }
    }

    Rectangle {
        id: artMask

        anchors.fill: artBox
        radius: root.radius - 1
        visible: false
        layer.enabled: true
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        x: 26
        width: parent.width - 52
        spacing: 4

        Text {
            width: parent.width
            text: Media.present ? (Media.title || "Unknown track") : "Nothing playing"
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Theme.imperial.bright
            font.family: Theme.fontFamily
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: Media.present ? (Media.artist || Media.source) : "The holonet is quiet"
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Theme.imperial.muted
            font.family: Theme.fontFamily
            font.pixelSize: 14
        }

        Item { width: 1; height: 10 }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            LockButton {
                icon: "skip_previous"
                enabledControl: Media.canControl
                onClicked: Media.previous()
            }

            LockButton {
                icon: Media.playing ? "pause" : "play_arrow"
                wide: true
                checked: Media.playing
                enabledControl: Media.canControl
                onClicked: Media.toggle()
            }

            LockButton {
                icon: "skip_next"
                enabledControl: Media.canControl
                onClicked: Media.next()
            }
        }
    }
}
