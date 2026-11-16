import QtQuick

import "../components"
import "../theme"

// Transport button of the island's now-playing deck: a glyph on a 32 px cell with the hover chip.
Rectangle {
    id: deckButton

    property string glyph
    property bool main: false
    signal clicked()

    width: 32
    height: 32
    radius: 10
    color: area.containsMouse ? Theme.imperial.surfaceAlt : "transparent"

    Icon {
        anchors.centerIn: parent
        name: deckButton.glyph
        size: deckButton.main ? 22 : 16
        color: deckButton.main || area.containsMouse ? Theme.imperial.text : Theme.imperial.muted
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: deckButton.clicked()
    }
}
