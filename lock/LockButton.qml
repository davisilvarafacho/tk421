import QtQuick

import "../components"
import "../theme"

// Round transport button of the lock's media card. `checked` (the play button while playing) turns it into a
// white rounded square, like Caelestia's shape-morphing button.
Rectangle {
    id: btn

    property string icon: ""
    property bool checked: false
    property bool enabledControl: true
    property bool wide: false

    signal clicked()

    implicitWidth: wide ? 88 : 50
    implicitHeight: 50
    radius: area.pressed && enabledControl ? 12 : checked ? 14 : height / 2
    color: !enabledControl ? "transparent"
         : checked ? (area.containsMouse ? Theme.imperial.foreground : Theme.imperial.bright)
         : area.containsMouse ? Theme.tone("#22222A") : Theme.imperial.surfaceAlt
    border.width: 1
    border.color: Theme.imperial.hairline

    Behavior on radius { NumberAnimation { duration: 350; easing.type: Easing.OutBack } }
    Behavior on color { ColorAnimation { duration: 200 } }

    Icon {
        anchors.centerIn: parent
        name: btn.icon
        size: 22
        color: !btn.enabledControl ? Theme.imperial.border : btn.checked ? Theme.imperial.ink : Theme.imperial.text
        gapColor: btn.color
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.enabledControl
        cursorShape: btn.enabledControl ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
