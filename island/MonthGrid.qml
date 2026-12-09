import QtQuick

import "../services"
import "../theme"

// Month grid of the island's calendar view. Sunday-first (Brazil). Under each number, one short tick per event (up
// to four); today is the filled square, the selected day a ring. The wheel flips months (WheelHandler never fires in
// this shell). The month name and arrows live in CalendarView's header. Prototype: prototypes/island-views/index.html
Item {
    id: root

    required property date today
    property date viewDate: today
    property date selected: today

    signal picked(date day)
    signal viewed(date month)

    readonly property var c: Theme.imperial
    readonly property var weekdays: ["S", "M", "T", "W", "T", "F", "S"]
    readonly property date gridStart: {
        const first = new Date(viewDate.getFullYear(), viewDate.getMonth(), 1)
        return new Date(first.getFullYear(), first.getMonth(), 1 - first.getDay())
    }
    readonly property bool onCurrentMonth: viewDate.getFullYear() === today.getFullYear()
                                           && viewDate.getMonth() === today.getMonth()

    // Month change: the grid slides in from the side it came from.
    readonly property int monthIndex: viewDate.getFullYear() * 12 + viewDate.getMonth()
    property int lastMonthIndex: monthIndex
    property int slideFrom: 0
    property real wheelAcc: 0

    onMonthIndexChanged: {
        slideFrom = monthIndex > lastMonthIndex ? 18 : -18
        lastMonthIndex = monthIndex
        slide.restart()
    }

    implicitWidth: 308
    implicitHeight: 26 + 6 * 52

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            root.wheelAcc += wheel.angleDelta.y
            if (Math.abs(root.wheelAcc) >= 120) {
                const step = root.wheelAcc < 0 ? 1 : -1
                root.wheelAcc = 0
                root.viewed(new Date(root.viewDate.getFullYear(), root.viewDate.getMonth() + step, 1))
            }
        }
    }

    Item {
        id: holder

        width: parent.width
        height: parent.height

        ParallelAnimation {
            id: slide

            NumberAnimation { target: holder; property: "x"; from: root.slideFrom; to: 0; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: holder; property: "opacity"; from: 0.2; to: 1; duration: 260 }
        }

        Row {
            id: dows

            Repeater {
                model: root.weekdays

                delegate: Item {
                    required property string modelData

                    width: 44
                    height: 26

                    Text {
                        renderType: Text.CurveRendering
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: root.c.faint
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // The current week gets a soft band behind it.
        Rectangle {
            visible: root.onCurrentMonth
            y: grid.y + Math.floor((root.today.getDate() - 1 + new Date(root.today.getFullYear(), root.today.getMonth(), 1).getDay()) / 7) * 52
            width: parent.width
            height: 52
            radius: 14
            color: Qt.alpha(Theme.imperial.foreground, 0.035)
        }

        Grid {
            id: grid

            anchors.top: dows.bottom
            columns: 7

            Repeater {
                model: 42

                delegate: Item {
                    id: cell

                    required property int index

                    readonly property date day: new Date(root.gridStart.getFullYear(), root.gridStart.getMonth(),
                                                         root.gridStart.getDate() + index)
                    readonly property bool outside: day.getMonth() !== root.viewDate.getMonth()
                    readonly property bool isToday: day.toDateString() === root.today.toDateString()
                    readonly property bool isSelected: day.toDateString() === root.selected.toDateString()
                    readonly property int load: Math.min(4, Agenda.eventsOn(day).length)

                    width: 44
                    height: 52

                    Rectangle {
                        y: 6
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 34
                        height: 34
                        radius: 11
                        color: cell.isToday ? root.c.text : dayArea.containsMouse ? Qt.alpha(Theme.imperial.foreground, 0.06) : "transparent"
                        border.width: cell.isSelected && !cell.isToday ? 1 : 0
                        border.color: Qt.alpha(Theme.imperial.foreground, 0.5)

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            renderType: Text.CurveRendering
                            anchors.centerIn: parent
                            text: cell.day.getDate()
                            color: cell.isToday ? Theme.imperial.ink : cell.outside ? Theme.tone("#4F4E54")
                                 : cell.index % 7 === 0 || cell.index % 7 === 6 ? Theme.tone("#A9A7A4") : root.c.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.weight: cell.isToday ? Font.DemiBold : Font.Normal
                        }
                    }

                    // Event load: one 5 px tick per event.
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 44
                        spacing: 2
                        opacity: cell.outside ? 0.4 : 1

                        Repeater {
                            model: cell.load

                            delegate: Rectangle {
                                width: 5
                                height: 2
                                radius: 1
                                color: cell.isToday || cell.isSelected ? root.c.text : root.c.muted
                            }
                        }
                    }

                    MouseArea {
                        id: dayArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: cell.load > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor      // the hand only where there is something to see
                        onClicked: root.picked(cell.day)
                    }
                }
            }
        }
    }
}
