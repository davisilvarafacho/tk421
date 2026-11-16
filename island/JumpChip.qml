import QtQuick

import "../theme"

// Top-right chip of the island's open views: jumps to the other view (calendar <-> media). A hairline capsule that
// fills with the chip colour under the pointer. Prototype: prototypes/island-views/index.html
Rectangle {
    id: chip

    default property alias content: row.data
    signal clicked()

    width: row.implicitWidth + 21
    height: 30
    radius: 15
    color: area.containsMouse ? Theme.imperial.surfaceAlt : "transparent"
    border.width: 1
    border.color: Theme.imperial.hairline

    Behavior on color { ColorAnimation { duration: 140 } }

    Row {
        id: row
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
