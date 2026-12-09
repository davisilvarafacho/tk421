import QtQuick

import "../components"
import "../services"

// Right-hand capsule of the bar, the mirror of the CPU/RAM/GPU capsule. Items are added to the Row:
// notifications now; network, Bluetooth and power get their own specs.
Item {
    id: toolbar

    implicitWidth: 8 + row.implicitWidth + 11

    implicitHeight: frame.implicitHeight
    clip: true
    onWidthChanged: Notifications.dockWidth = width
    Component.onCompleted: Notifications.dockWidth = width

    ToolbarFrame {
        id: frame
        panelHeight: Math.max(Dropdown.dockHeight, Notifications.dockHeight,
                              ClaudeUsage.dockHeight, CodexUsage.dockHeight)
    }

    Row {
        id: row

        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        UsageChip {}
        UsageChip { usage: CodexUsage; useCodeIcon: true }
        KeyboardButton {}
        HeadsetChip {}
        ThemeButton {}
        NetworkButton {}
        BluetoothButton {}
        VolumeButton {}
        MicButton {}
        NotificationBell {}
        PowerButton {}
    }
}
