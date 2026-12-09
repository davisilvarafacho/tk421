import QtQuick
import QtQuick.Shapes

import "../components"
import "../theme"
import "logic.js" as Logic

// The password pill (Caelestia's PasswordInput in the TK-421 language): lock / eye button, placeholder or one shape
// per typed character, and an enter button that becomes a white arrow once there is something to send.
// The real text lives in a hidden TextInput, which owns the keyboard focus.
Rectangle {
    id: root

    required property var session
    property real maxWidth: 360
    property alias input: field
    property bool reveal: false
    property var queue: Logic.shuffled(Logic.CHAR_SHAPES)

    readonly property bool busy: session.status === "verifying"
    readonly property bool has: field.text.length > 0

    function reshuffle() {
        queue = Logic.shuffled(Logic.CHAR_SHAPES)
    }

    width: has ? maxWidth : Math.min(maxWidth, placeholderMetrics.width * 1.05 + 30 + 30 + 24 + 24)
    height: 40
    radius: 20
    color: Theme.imperial.surface
    border.width: 1
    border.color: has || field.activeFocus ? Qt.alpha(Theme.imperial.foreground, 0.16) : Theme.imperial.hairline

    Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] } }
    Behavior on border.color { ColorAnimation { duration: 200 } }

    TextInput {
        id: field

        width: 1
        height: 1
        opacity: 0
        echoMode: TextInput.Password
        enabled: root.session.status !== "verifying" && root.session.status !== "authorized"
        cursorVisible: false

        onAccepted: root.session.submit(text)

        onTextChanged: {
            // Only typing clears an error: the field is also emptied by the denial itself, mid-way through
            // LockSession.deny(), and clearing there would leave a stale message behind.
            if (text.length > 0)
                root.session.clearError()
            // Keep the shapes in step with the text: append, drop from the end, or clear.
            if (text.length === 0) {
                chars.clear()
                root.reveal = false
                return
            }
            while (chars.count > text.length)
                chars.remove(chars.count - 1)
            for (let i = chars.count; i < text.length; i++)
                chars.append({ shapeName: root.queue[i % root.queue.length] })
        }

        Keys.onEscapePressed: event => {
            if (text.length > 0) {
                text = ""
                event.accepted = true
            } else {
                event.accepted = false
            }
        }
    }

    TextMetrics {
        id: placeholderMetrics
        font.family: Theme.fontFamily
        font.pixelSize: 14
        text: "Enter your password"
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: field.forceActiveFocus()
    }

    // Left: lock (or eye while revealing), a turning octagon while PAM works.
    Item {
        id: iconWrap

        x: 5
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30

        Rectangle {
            anchors.fill: parent
            radius: 15
            color: eyeArea.containsMouse && !root.busy ? Theme.imperial.surfaceAlt : "transparent"
        }

        Icon {
            anchors.centerIn: parent
            visible: !root.busy
            name: root.reveal ? "visibility" : "lock"
            size: 18
            color: eyeArea.containsMouse ? Theme.imperial.text : Theme.imperial.muted
        }

        Shape {
            anchors.centerIn: parent
            width: 18
            height: 18
            visible: root.busy
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: Theme.imperial.steel
                PathSvg { path: Logic.shape("Octagon", 18, 18) }
            }

            RotationAnimation on rotation {
                running: root.busy
                from: 0
                to: 360
                duration: 1100
                loops: Animation.Infinite
            }
        }

        MouseArea {
            id: eyeArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: root.has
            cursorShape: root.has ? Qt.PointingHandCursor : Qt.IBeamCursor
            onClicked: {
                root.reveal = !root.reveal
                field.forceActiveFocus()
            }
        }
    }

    Item {
        id: middle

        anchors.left: iconWrap.right
        anchors.right: enter.left
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        height: parent.height
        clip: true

        Text {
            anchors.centerIn: parent
            text: root.busy ? "Verifying..." : "Enter your password"
            color: root.busy ? Theme.imperial.steel : Theme.imperial.faint
            opacity: root.has ? 0 : 1
            font.family: Theme.fontFamily
            font.pixelSize: 14

            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        ListView {
            id: list

            readonly property real full: contentWidth

            anchors.verticalCenter: parent.verticalCenter
            x: (parent.width - Math.min(full, parent.width)) / 2 - Math.max(0, full - parent.width)
            width: Math.max(full, 1)
            height: 18
            orientation: ListView.Horizontal
            spacing: 5
            interactive: false
            model: ListModel { id: chars }

            delegate: PwChar {
                required property string shapeName
                y: 3
                character: field.text.charAt(index)
                reveal: root.reveal
            }

            remove: Transition {
                NumberAnimation { property: "opacity"; to: 0; duration: 220 }
                NumberAnimation { property: "scale"; to: 0.5; duration: 220 }
            }

            displaced: Transition {
                NumberAnimation { property: "x"; duration: 200 }
            }

            Behavior on x { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }
    }

    // Right: a grey circle with an arrow, or a white arrow shape once there is text.
    Item {
        id: enter

        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            rotation: 90
            scale: !root.has ? 1 : enterArea.pressed ? 0.6 : enterArea.containsMouse ? 0.8 : 0.7

            Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }

            ShapePath {
                strokeWidth: -1
                fillColor: root.has ? Theme.imperial.bright : Theme.imperial.surfaceAlt
                PathSvg { path: Logic.shape(root.has ? "Arrow" : "Circle", 30, 30) }

                Behavior on fillColor { ColorAnimation { duration: 400 } }
            }
        }

        Icon {
            anchors.centerIn: parent
            name: "arrow_forward"
            size: 20
            color: Theme.imperial.muted
            gapColor: Theme.imperial.surfaceAlt
            opacity: root.has ? 0 : 1

            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        MouseArea {
            id: enterArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: root.has && !root.busy
            cursorShape: Qt.PointingHandCursor
            onClicked: root.session.submit(field.text)
        }
    }

    Connections {
        target: root.session

        function onStatusChanged() {
            if (root.session.status === "denied") {
                field.text = ""
                root.reshuffle()
                field.forceActiveFocus()
            }
        }
    }
}
