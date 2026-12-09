import QtQuick

import "../components"
import "../theme"

// Transport button of the island's media view: a 44 px round cell, or the 52 px white disc for play/pause.
Rectangle {
    id: button

    property string glyph
    property bool main: false
    signal clicked()

    width: main ? 52 : 44
    height: width
    radius: width / 2
    color: main ? (area.containsMouse ? Theme.imperial.foreground : Theme.imperial.text)
                : (area.containsMouse ? Qt.alpha(Theme.imperial.foreground, 0.06) : "transparent")
    scale: area.pressed ? 0.94 : 1

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 90 } }

    Icon {
        anchors.centerIn: parent
        name: button.glyph
        size: button.main ? 26 : 22
        color: button.main ? Theme.imperial.ink : Theme.imperial.text
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
