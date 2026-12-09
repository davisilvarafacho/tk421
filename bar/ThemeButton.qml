import QtQuick
import QtQuick.Controls

import "../components"
import "../theme"

AbstractButton {
    id: button

    implicitWidth: 24
    implicitHeight: 22
    hoverEnabled: true
    text: Theme.whiteMode ? "Switch to dark mode" : "Switch to white mode"
    Accessible.name: text
    onClicked: Theme.whiteMode = !Theme.whiteMode

    background: Rectangle {
        radius: 8
        color: Theme.imperial.surfaceAlt
        visible: button.hovered || button.visualFocus
    }

    contentItem: Item {
        Icon {
            anchors.centerIn: parent
            name: Theme.whiteMode ? "dark_mode" : "light_mode"
            color: button.hovered ? Theme.imperial.text : Theme.imperial.icon
        }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
