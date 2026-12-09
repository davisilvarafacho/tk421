import QtQuick

import "../components"
import "../services"
import "../theme"

// Headset dropdown (read only): the Corsair HS80 RGB Wireless drawn from assets/headset.svg, the battery shown on the strip
// of the band (four slots, as on the real headset) and as a big percentage, then what the headset reports about the
// microphone, power and firmware. Nothing here writes to the headset. Data: services/Headset.qml. Prototype: prototypes/headset/index.html.
Item {
    id: panel

    readonly property var c: Theme.imperial
    readonly property bool isOpen: Dropdown.current === "headset"
    readonly property bool on: Headset.online
    readonly property color ledColor: Headset.low ? "#ff5a4d" : "#2dff5a"

    // assets/headset.svg is drawn in a 690 x 920 viewBox that starts at 160, 40.
    readonly property real figW: 156
    readonly property real figS: figW / 690

    width: parent.width
    implicitHeight: column.y + column.implicitHeight + 16

    function fx(x) { return (x - 160) * figS }
    function fy(y) { return (y - 40) * figS }

    readonly property string stateTitle: !on ? "No reading" : Headset.batteryState === 1 ? "Charging" : Headset.batteryState === 3 ? "Fully charged" : "On battery"
    readonly property string stateSub: !on ? (Headset.error === "no-dongle" ? "Plug in the dongle" : Headset.error === "permission" ? "No access to the dongle" : "Turn the headset on")
        : Headset.batteryState === 1 ? "Cable connected" : Headset.batteryState === 3 ? "Cable connected" : Headset.low ? "Charge soon" : "Not charging"

    property real pulse: 1
    SequentialAnimation on pulse {
        running: panel.isOpen && panel.on && Headset.batteryState === 1
        loops: Animation.Infinite
        NumberAnimation { to: 0.25; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
    }

    // A label on the left, its value on the right; `level` (0..100, or -1) adds a thin bar before the value.
    component Line: Item {
        id: line

        property string label: ""
        property string value: "--"
        property real level: -1
        property bool alert: false
        property bool mono: false

        width: column.width
        height: 30

        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 18
            text: line.label
            color: panel.c.text
            renderType: Text.CurveRendering
            font.family: Theme.fontFamily
            font.pixelSize: 13
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Item {
                visible: line.level >= 0 && panel.on
                width: 54
                height: 3
                anchors.verticalCenter: parent.verticalCenter

                Rectangle { anchors.fill: parent; color: Theme.tone("#26262C") }
                Rectangle { width: parent.width * Math.max(0, Math.min(100, line.level)) / 100; height: parent.height; color: panel.c.muted }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: line.value
                textFormat: Text.PlainText
                color: line.alert ? panel.c.dangerText : (panel.on ? panel.c.muted : panel.c.faint)
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.features: { "tnum": 1 }
            }
        }
    }

    component Section: Item {
        property string label: ""

        width: column.width
        height: 30

        Text {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            x: 18
            text: parent.label
            color: panel.c.faint
            renderType: Text.CurveRendering
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }

    PanelHeader {
        id: header

        x: 22
        y: 16
        width: parent.width - 44
        title: "HS80 RGB"
        detail: panel.on ? "Wireless dongle" : "Not answering"
        detailColor: panel.on ? Theme.imperial.faint : Theme.imperial.muted
    }

    Column {
        id: column

        x: 22
        y: header.y + header.height + 8
        width: panel.width - 44
        spacing: 0

        // The headset centred, the reading under it.
        Item {
            width: column.width
            height: Math.round(920 * panel.figS) + 4

            Item {
                id: fig

                anchors.horizontalCenter: parent.horizontalCenter
                width: panel.figW
                height: Math.round(920 * panel.figS)
                opacity: panel.on ? 1 : 0.4

                Behavior on opacity { NumberAnimation { duration: 240 } }

                Image {
                    anchors.fill: parent
                    source: Qt.resolvedUrl("../assets/headset.svg")
                    sourceSize: Qt.size(panel.figW * 2, Math.round(920 * panel.figS) * 2)
                    smooth: true
                    mipmap: true
                }

                // The battery strip on the band: four slots, each a quarter.
                Repeater {
                    model: 4

                    delegate: Item {
                        id: pip

                        required property int index

                        readonly property real fill: panel.on ? Math.max(0, Math.min(1, (Headset.battery - pip.index * 25) / 25)) : 0
                        readonly property bool growing: panel.on && Headset.batteryState === 1 && fill < 1 && (pip.index === 0 || Headset.battery >= pip.index * 25)
                        readonly property real a: growing ? Math.max(0.35, fill) * panel.pulse : fill

                        x: panel.fx(478 + pip.index * 20)
                        y: panel.fy(144)
                        width: 14 * panel.figS
                        height: Math.max(2, 3.4 * panel.figS)

                        Rectangle {
                            x: -3; y: -3; width: parent.width + 6; height: parent.height + 6; radius: 3
                            color: panel.ledColor
                            opacity: pip.a * 0.22
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 1
                            color: panel.ledColor
                            opacity: pip.a
                        }
                    }
                }

                // The ring at the tip of the boom lights red while the microphone is muted.
                Rectangle {
                    visible: panel.on && Headset.micMuted
                    x: panel.fx(184) - 1
                    y: panel.fy(916) - 1
                    width: 12 * panel.figS + 2
                    height: 20 * panel.figS + 2
                    radius: width / 2
                    color: "#ff2d2d"
                    opacity: 0.9
                }
            }
        }

        // The reading, centred under the headset.
        Column {
            width: column.width
            spacing: 4

            Item {
                width: parent.width
                height: big.height

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 3

                    Text {
                        id: big

                        text: panel.on ? Headset.percent : "--"
                        color: Headset.low ? panel.c.dangerText : (panel.on ? panel.c.text : panel.c.faint)
                        renderType: Text.CurveRendering
                        font.family: Theme.displayFont
                        font.pixelSize: 38
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.baseline: big.baseline
                        text: "%"
                        color: panel.c.muted
                        renderType: Text.CurveRendering
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                    }
                }
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: panel.stateTitle
                color: panel.c.text
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: Font.Medium
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: panel.stateSub
                wrapMode: Text.WordWrap
                color: panel.c.muted
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
        }

        Section { label: "Microphone"; visible: panel.on }
        Line { label: "Status"; visible: panel.on; value: Headset.micMuted ? "Muted" : "Live"; alert: Headset.micMuted }
        Line { label: "Boom"; visible: panel.on; value: Headset.boomUp ? "Up" : "Down" }
        Line { label: "Input level"; visible: panel.on; value: Math.round(Headset.micLevel) + "%"; level: Headset.micLevel }
        Line {
            label: "Sidetone"
            visible: panel.on
            value: Headset.sidetoneMuted ? "Off" : Math.round(Headset.sidetone) + "%"
            level: Headset.sidetoneMuted ? 0 : Headset.sidetone
        }

        Section { label: "Power"; visible: panel.on }
        Line { label: "Power saving"; visible: panel.on; value: Headset.powerSaving ? "On" : "Off" }
        Line { label: "Turns off after"; visible: panel.on; value: Headset.shutoffMin + " min" }

        Section { label: "Firmware" }
        Line { label: "Headset"; visible: panel.on; value: Headset.hex(Headset.fwHeadset) }
        Line { label: "Bootloader"; visible: panel.on; value: Headset.hex(Headset.fwBootloader) }
        Line { label: "Dongle"; value: Headset.hex(Headset.fwDongle) }

        Item { width: 1; height: panel.on ? 10 : 14 }

        Text {
            x: 18
            width: column.width - 36
            text: panel.on ? "Read only. Checked every 30 s while open." : "The dongle is connected but the headset does not answer. Checked again every 30 s."
            wrapMode: Text.WordWrap
            color: panel.c.faint
            renderType: Text.CurveRendering
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    Connections {
        target: Dropdown

        function onCurrentChanged() {
            if (Dropdown.current === "headset")
                Headset.refresh()
        }
    }

    Component.onCompleted: if (isOpen) Headset.refresh()
}
