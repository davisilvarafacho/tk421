import QtQuick

import "../components"
import "../services"
import "../theme"
import "../usage"

// Toolbar item for the headset, beside the keyboard button: icon, battery percentage and a thin meter. Click opens the
// panel (dropdown/HeadsetPanel.qml). Dimmed with "--" while the headset does not answer (off or out of range). Read only.
Item {
    id: chip

    readonly property var c: Theme.imperial
    readonly property bool panelOpen: Dropdown.current === "headset"
    readonly property bool lit: area.containsMouse || chip.panelOpen

    implicitWidth: 8 + 16 + 8 + 26 + 8 + 30 + 8
    implicitHeight: 22

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: chip.c.surfaceAlt
        opacity: chip.lit ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 140 } }
    }

    Icon {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        name: "headphones"
        size: Theme.iconSize.bar
        color: chip.lit ? chip.c.text : (Headset.online ? Theme.imperial.icon : Theme.imperial.iconDim)

        Behavior on color { ColorAnimation { duration: 140 } }
    }

    Text {
        x: 8 + 16 + 8
        width: 26
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 1     // Orbitron digits sit ~1px high at this size
        text: Headset.online ? Headset.percent + "%" : "--"
        color: Headset.low ? chip.c.dangerText : (Headset.online ? chip.c.text : chip.c.muted)
        font.family: Theme.displayFont
        font.pixelSize: 10
        font.weight: Font.Medium
        font.letterSpacing: 0.4
        renderType: Text.CurveRendering
    }

    Meter {
        x: 8 + 16 + 8 + 26 + 8
        width: 30
        anchors.verticalCenter: parent.verticalCenter
        value: Headset.online ? Headset.battery : 0
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Dropdown.toggle("headset")
    }
}
