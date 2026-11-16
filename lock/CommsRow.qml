import QtQuick
import QtQuick.Effects

import "../components"
import "../theme"
import "../notifications/logic.js" as Logic

// One conversation of the lock's comms card: the app's icon (grey) in a small tile, app and age, then title and the
// newest text on one line. Read-only: the full log opens after unlocking.
Item {
    id: row

    required property var group
    property double now: Date.now()
    readonly property var entry: group.entries[0]

    height: 62

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: hover.hovered ? Theme.imperial.rowHover : "transparent"
    }

    HoverHandler { id: hover }

    Rectangle {
        id: tile

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        height: 38
        radius: 11
        color: Theme.imperial.surfaceAlt
        border.width: 1
        border.color: Theme.imperial.hairline

        AppTile {
            id: icon
            anchors.centerIn: parent
            size: 22
            appIcon: row.entry.appIcon
            desktopEntry: row.entry.desktopEntry
            asset: row.entry.iconAsset
            critical: row.group.critical
            layer.enabled: true
            layer.effect: MultiEffect { saturation: -1 }
            opacity: 0.85
        }
    }

    Column {
        anchors.left: tile.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Item {
            width: parent.width
            height: app.height

            Text {
                id: app
                width: parent.width - age.width - 8
                text: row.entry.label || row.entry.appName
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.imperial.muted
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            Text {
                id: age
                anchors.right: parent.right
                text: (row.group.entries.length > 1 ? row.group.entries.length + " · " : "") + Logic.relativeTime(row.group.timestamp, row.now).toLowerCase()
                color: Theme.imperial.faint
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
        }

        Row {
            width: parent.width
            spacing: 6

            Text {
                id: summary
                width: Math.min(implicitWidth, parent.width)
                text: Logic.oneLine(row.entry.summary)
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.imperial.text
                font.family: Theme.fontFamily
                font.pixelSize: 14
            }

            Text {
                width: Math.max(0, parent.width - summary.width - 6)
                visible: row.entry.body !== "" && width > 20
                text: Logic.oneLine(row.entry.body)
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.imperial.faint
                font.family: Theme.fontFamily
                font.pixelSize: 14
            }
        }
    }
}
