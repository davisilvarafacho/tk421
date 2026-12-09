import QtQuick

import "../components"
import "../services"
import "../theme"

// The island's calendar view (820 x 456): month name and arrows top-left, the island clock in the middle (drawn by
// Island.qml), a chip top-right that jumps to the media view while a player exists; the month grid on the left and
// the selected day's ruler on the right. Prototype: prototypes/island-views/index.html
Item {
    id: root

    required property date today
    property date viewDate: today
    property date selected: today
    property var levels: []

    signal picked(date day)
    signal viewed(date month)
    signal jump()

    readonly property var c: Theme.imperial
    readonly property bool onCurrentMonth: viewDate.getFullYear() === today.getFullYear()
                                           && viewDate.getMonth() === today.getMonth()

    function settle() {
        day.settle(false)
    }

    width: 820
    height: 456

    component NavButton: Rectangle {
        id: nav

        property string glyph
        property bool spinning: false
        signal clicked()

        width: 30
        height: 30
        radius: 15
        color: navArea.containsMouse ? Qt.alpha(Theme.imperial.foreground, 0.06) : "transparent"

        Behavior on color { ColorAnimation { duration: 120 } }

        Icon {
            anchors.centerIn: parent
            name: nav.glyph
            size: Theme.iconSize.panel
            color: Theme.imperial.text
            opacity: nav.spinning ? 0.6 : 1

            RotationAnimator on rotation {
                running: nav.spinning
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
                onRunningChanged: if (!running) parent.rotation = 0
            }
        }

        MouseArea {
            id: navArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }

    // Header row: 16..50, level with the island clock.
    Row {
        x: 28
        y: 16
        height: 34
        spacing: 0

        Text {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.locale("en_US").toString(root.viewDate, "MMMM").toUpperCase()
            color: root.c.text
            font.family: Theme.displayFont
            font.pixelSize: 15
            font.weight: Font.DemiBold
            font.letterSpacing: 2.1
        }

        Item { width: 10; height: 1 }

        Text {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.locale("en_US").toString(root.viewDate, "yyyy")
            color: root.c.muted
            font.family: Theme.fontFamily
            font.pixelSize: 15
        }

        Item { width: 14; height: 1 }

        NavButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "chevron_left"
            onClicked: root.viewed(new Date(root.viewDate.getFullYear(), root.viewDate.getMonth() - 1, 1))
        }

        Item { width: 2; height: 1 }

        NavButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "chevron_right"
            onClicked: root.viewed(new Date(root.viewDate.getFullYear(), root.viewDate.getMonth() + 1, 1))
        }

        Item { width: 6; height: 1 }

        Rectangle {
            visible: !root.onCurrentMonth || root.selected.toDateString() !== root.today.toDateString()
            anchors.verticalCenter: parent.verticalCenter
            width: todayLabel.implicitWidth + 22
            height: 26
            radius: 13
            color: todayArea.containsMouse ? Qt.alpha(Theme.imperial.foreground, 0.12) : Qt.alpha(Theme.imperial.foreground, 0.06)

            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                id: todayLabel
                renderType: Text.CurveRendering
                anchors.centerIn: parent
                text: "Today"
                color: root.c.text
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            MouseArea {
                id: todayArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.viewed(root.today)
                    root.picked(root.today)
                }
            }
        }

        Item { width: 4; height: 1 }

        NavButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "refresh"
            spinning: Agenda.syncing
            onClicked: Agenda.sync()
        }
    }

    JumpChip {
        visible: Media.present
        x: parent.width - 28 - width
        y: 18
        onClicked: root.jump()

        Cover {
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 5
        }

        Spectrum {
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 14
            levels: root.levels
            bandOrder: [24, 8, 0, 4, 16]
            barWidth: 2
        }

        Text {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 160)
            text: Media.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.imperial.muted
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    MonthGrid {
        x: 28
        y: 70
        today: root.today
        viewDate: root.viewDate
        selected: root.selected
        onPicked: day => root.picked(day)
        onViewed: month => root.viewed(month)
    }

    Rectangle {
        x: 360
        y: 76
        width: 1
        height: 346
        color: root.c.hairline
    }

    DayPane {
        id: day

        x: 384
        y: 70
        width: 408
        height: 358
        today: root.today
        selected: root.selected
    }
}
