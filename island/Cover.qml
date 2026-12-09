import QtQuick
import QtQuick.Effects

import "../components"
import "../services"
import "../theme"

// Album cover with rounded corners; grey and dimmed while paused. A music note without art.
Item {
    id: cover

    property real radius: 8
    property int resolution: 192      // source pixels; raise it for big covers

    Rectangle {
        id: coverMask
        anchors.fill: parent
        radius: cover.radius
        visible: false
        layer.enabled: true
    }

    Rectangle {
        anchors.fill: parent
        radius: cover.radius
        color: Theme.imperial.surfaceAlt
        border.width: 1
        border.color: Theme.imperial.hairline
        visible: coverImage.status !== Image.Ready

        Icon {
            anchors.centerIn: parent
            name: "music_note"
            size: Math.round(cover.width * 0.45)
            color: Theme.tone("#3A393F")
        }
    }

    Image {
        id: coverImage
        anchors.fill: parent
        source: Media.art
        sourceSize.width: cover.resolution
        sourceSize.height: cover.resolution
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        layer.enabled: true
        onStatusChanged: if (status === Image.Error) Media.artFailed(String(source))
    }

    MultiEffect {
        anchors.fill: parent
        visible: coverImage.status === Image.Ready
        source: coverImage
        maskEnabled: true
        maskSource: coverMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        saturation: Media.playing ? 0 : -1
        brightness: Media.playing ? 0 : -0.3

        Behavior on saturation { NumberAnimation { duration: 300 } }
        Behavior on brightness { NumberAnimation { duration: 300 } }
    }
}
