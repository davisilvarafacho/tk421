import QtQuick

import "../components"
import "../services"
import "../theme"
import "daylogic.js" as Day

// The selected day in the island's calendar view: its name and event count, the day's load as isometric slabs,
// all-day chips, then an hour ruler where every timed event is as tall as it lasts (side by side when they overlap).
// On today, past events dim, a white line marks now and the next event carries how long is left.
// Prototype: prototypes/island-views/index.html
Item {
    id: root

    required property date selected
    required property date today

    readonly property var c: Theme.imperial
    readonly property bool isToday: selected.toDateString() === today.toDateString()
    readonly property var list: Agenda.eventsOn(selected)
    readonly property var allDay: list.filter(e => e.allday)
    readonly property var placed: Day.layout(list)
    readonly property int nowMinutes: today.getHours() * 60 + today.getMinutes()
    readonly property int nextIndex: isToday ? Day.nextIndex(placed, nowMinutes) : -1
    readonly property bool offline: Agenda.status === "stale" || Agenda.status === "error"

    readonly property int hour: 44
    readonly property int first: Day.firstHour(placed)
    readonly property int last: 24

    implicitWidth: 408
    implicitHeight: 358

    function yOf(minutes) {
        return (minutes / 60 - first) * hour + 6
    }

    // Scrolls the ruler to the hour that matters (now on today, the first event otherwise).
    function settle(animated) {
        const target = Math.max(0, Math.min(ruler.contentHeight - ruler.height,
                                            yOf(Day.anchor(isToday, nowMinutes, placed)) - 6))
        scroll.stop()
        if (animated) {
            scroll.to = target
            scroll.start()
        } else {
            ruler.contentY = target
        }
    }

    onSelectedChanged: Qt.callLater(settle, true)
    Component.onCompleted: Qt.callLater(settle, false)

    // Header: the day, then the date and how many events it holds.
    Column {
        id: head

        y: -2
        width: parent.width - stack.width - 12
        spacing: 4

        Text {
            renderType: Text.CurveRendering
            text: root.isToday ? "Today" : Qt.locale("en_US").toString(root.selected, "dddd")
            color: root.c.text
            font.family: Theme.fontFamily
            font.pixelSize: 22
            font.weight: Font.DemiBold
            font.letterSpacing: -0.2
            lineHeight: 24      // a tight 1.1 line box, so the date sits right under it
            lineHeightMode: Text.FixedHeight
        }

        Row {
            spacing: 8

            Text {
                renderType: Text.CurveRendering
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.locale("en_US").toString(root.selected, "d MMMM")
                      + (root.list.length === 0 ? ""
                         : "  ·  " + root.list.length + (root.list.length === 1 ? " event" : " events"))
                color: root.c.muted
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            Rectangle {
                visible: root.offline
                anchors.verticalCenter: parent.verticalCenter
                width: offlineLabel.implicitWidth + 16
                height: 20
                radius: 10
                color: Qt.alpha(Theme.imperial.foreground, 0.06)

                Text {
                    id: offlineLabel
                    renderType: Text.CurveRendering
                    anchors.centerIn: parent
                    text: "Offline"
                    color: root.c.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }

    IsoStack {
        id: stack

        anchors.right: parent.right
        anchors.rightMargin: 4
        y: -8
        visible: root.list.length > 0      // an empty day gets the big scene instead
        count: root.list.length
        day: root.selected.toDateString()
    }

    Column {
        id: chips

        y: 66
        width: parent.width
        spacing: 6

        Repeater {
            model: root.allDay

            delegate: Rectangle {
                id: chip

                required property var modelData

                width: chips.width
                height: 32
                radius: 10
                color: root.c.surfaceAlt

                Icon {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    name: "calendar_today"
                    size: Theme.iconSize.panel
                    color: root.c.muted
                }

                Text {
                    id: chipSub
                    renderType: Text.CurveRendering
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width * 0.4)
                    text: chip.modelData.sub
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.c.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Text {
                    renderType: Text.CurveRendering
                    x: 38
                    anchors.verticalCenter: parent.verticalCenter
                    width: chipSub.x - x - 10
                    text: chip.modelData.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.c.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
            }
        }
    }

    Flickable {
        id: ruler

        y: chips.y + (root.allDay.length > 0 ? chips.height + 8 : 0)
        width: parent.width
        height: parent.height - y
        visible: root.list.length > 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: (root.last - root.first) * root.hour + 12

        NumberAnimation {
            id: scroll
            target: ruler
            property: "contentY"
            duration: 420
            easing.type: Easing.OutCubic
        }

        // Hour lines with their labels.
        Repeater {
            model: root.last - root.first + 1

            delegate: Item {
                required property int index

                y: index * root.hour + 6
                width: ruler.width
                height: 1

                Text {
                    renderType: Text.CurveRendering
                    y: -6
                    width: 28
                    horizontalAlignment: Text.AlignRight
                    text: String((root.first + parent.index) % 24).padStart(2, "0")
                    color: root.c.faint
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }

                Rectangle {
                    x: 38
                    width: parent.width - x
                    height: 1
                    color: Qt.alpha(Theme.imperial.foreground, 0.06)
                }
            }
        }

        Repeater {
            model: root.placed

            delegate: Rectangle {
                id: block

                required property var modelData
                required property int index

                readonly property var event: root.list[modelData.index]
                readonly property bool next: index === root.nextIndex
                readonly property bool past: root.isToday && modelData.end <= root.nowMinutes
                readonly property real lane: (ruler.width - 44) / modelData.lanes

                x: 44 + modelData.lane * lane
                y: root.yOf(modelData.start) + 1
                width: lane - (modelData.lanes > 1 ? 4 : 0)
                height: Math.max(26, (modelData.end - modelData.start) / 60 * root.hour - 2)
                radius: 9
                color: next ? root.c.surfaceAlt : blockHover.hovered ? Theme.tone("#121217") : root.c.rowHover
                border.width: 1
                border.color: next ? Qt.alpha(Theme.imperial.foreground, 0.22) : root.c.hairline
                opacity: past ? 0.45 : 1
                clip: true

                Behavior on color { ColorAnimation { duration: 120 } }

                HoverHandler { id: blockHover }

                // A 1 px tick on the left edge: white on the next event, faint on the rest.
                Rectangle {
                    x: 1
                    y: 7
                    width: 1
                    height: parent.height - 14
                    color: block.next ? root.c.text : root.c.faint
                }

                Text {
                    id: blockTime
                    renderType: Text.CurveRendering
                    x: 12
                    y: 7
                    text: block.event.time
                    color: block.next ? root.c.text : root.c.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }

                Rectangle {
                    id: untilTag
                    visible: block.next
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    y: 5
                    width: untilLabel.implicitWidth + 14
                    height: 18
                    radius: 8
                    color: root.c.text

                    Text {
                        id: untilLabel
                        renderType: Text.CurveRendering
                        anchors.centerIn: parent
                        text: block.next ? Day.until(block.modelData.start - root.nowMinutes) : ""
                        color: Theme.imperial.ink
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    renderType: Text.CurveRendering
                    x: blockTime.x + blockTime.implicitWidth + 8
                    y: 7
                    width: (untilTag.visible ? untilTag.x - 8 : parent.width - 10) - x
                    text: block.event.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.c.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Text {
                    renderType: Text.CurveRendering
                    visible: block.height >= 40 && text !== ""
                    x: 12
                    y: 25
                    width: parent.width - 22
                    text: block.event.sub
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.c.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }
        }

        // Now: a white line with a dot on the hour axis.
        Item {
            visible: root.isToday
            y: root.yOf(root.nowMinutes)
            x: 34
            width: ruler.width - x
            height: 1

            Rectangle {
                width: parent.width
                height: 1
                color: root.c.text
            }

            Rectangle {
                x: -3
                y: -3
                width: 7
                height: 7
                radius: 3.5
                color: root.c.text
            }
        }
    }

    // Edge fade: hints that the ruler continues below.
    Rectangle {
        anchors.left: ruler.left
        anchors.right: ruler.right
        anchors.bottom: ruler.bottom
        height: 28
        visible: ruler.visible && !ruler.atYEnd

        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: root.c.ink }
        }
    }

    // Empty day: the "clear skies" scene, the sun where the hour is (noon on other days).
    Item {
        y: 66
        width: parent.width
        height: parent.height - y
        visible: root.list.length === 0

        FreeDay {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            hour: root.isToday ? root.today.getHours() + root.today.getMinutes() / 60 : 12
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 222
            spacing: 4

            Text {
                renderType: Text.CurveRendering
                anchors.horizontalCenter: parent.horizontalCenter
                text: Agenda.status === "unconfigured" ? "Calendar not set up"
                    : root.offline ? "Calendar offline" : "Nothing planned"
                color: root.c.text
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: Font.Medium
            }

            Text {
                renderType: Text.CurveRendering
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.offline ? "Showing the last sync" : "Clear skies all day"
                color: root.c.muted
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
        }
    }
}
