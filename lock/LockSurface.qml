import Quickshell
import QtQuick
import QtQuick.Effects

import "../theme"
import "logic.js" as Logic

// One output's lock: the desktop as it was (lock/capture.lua's screenshot, slightly dimmed, no blur) under the
// Caelestia lock layout in the TK-421 language (prototype prototypes/lock-caelestia/tk421.html; the faithful copy
// is prototypes/lock-caelestia/index.html, source in .inspirations/caelestia-shell/modules/lock).
// Opening (Caelestia's LockSurface timings): an ink badge with the Death Star spins in (180 -> 360 deg, scale 0 -> 1),
// then the mark spins out while the badge grows into the card (0.7 x screen height, 16:9) and the content scales in.
// Unlocking plays it backwards and fades the badge away.
Item {
    id: root

    required property var session
    property string screenName: ""      // picks this output's screenshot (lock/capture.lua)

    // 0 = the desktop as it was (the screenshot, sharp), 1 = locked (dimmed a little)
    property real veil: 0
    property bool unlocking: false
    readonly property var geo: Logic.layout(height > 0 ? height : 1080)
    readonly property int cardRadius: 28

    signal finished()

    Behavior on veil { NumberAnimation { duration: root.unlocking ? 600 : 1100; easing.type: Easing.OutExpo } }

    Rectangle {
        anchors.fill: parent
        color: Theme.imperial.bg
    }

    // The desktop just before locking. cache: false, or the next lock would show this one's picture.
    Image {
        id: shot
        anchors.fill: parent
        source: root.screenName !== "" ? "file://" + Quickshell.env("XDG_RUNTIME_DIR") + "/tk421-lock/" + root.screenName + ".png" : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: false
    }

    // Fallback when there is no screenshot (grim failed or timed out): the Imperial wallpaper.
    Image {
        id: wallpaper
        anchors.fill: parent
        source: "file://" + Theme.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: shot.status === Image.Ready ? shot : wallpaper
        brightness: -0.25 * root.veil   // only a slight dimming, no blur: the desktop stays as it was
        autoPaddingEnabled: false
        visible: shot.status === Image.Ready || wallpaper.status === Image.Ready
    }

    // A click anywhere outside the controls gives the keyboard back to the password.
    MouseArea {
        anchors.fill: parent
        onClicked: content.input.forceActiveFocus()
    }

    Item {
        id: badge

        anchors.centerIn: parent
        width: 256
        height: 256
        rotation: 180
        scale: 0

        Rectangle {
            id: badgeBg

            anchors.fill: parent
            radius: 64
            color: Theme.imperial.ink
            border.width: 1
            border.color: Theme.imperial.hairline
        }

        Image {
            id: mark

            anchors.centerIn: parent
            width: 150
            height: 150
            rotation: 180
            source: Qt.resolvedUrl("../assets/deathstar.svg")
            sourceSize: Qt.size(300, 300)
            smooth: true
        }

        LockContent {
            id: content

            anchors.centerIn: parent
            session: root.session
            geo: root.geo
            active: !root.unlocking
            opacity: 0
            scale: 0
        }
    }

    // Caelestia's curves (plugin/src/Caelestia/Config/tokens.hpp).
    readonly property var curveStandard: [0.2, 0, 0, 1, 1, 1]
    readonly property var curveAccel: [0.3, 0, 1, 1, 1, 1]
    readonly property var curveDecel: [0, 0, 0, 1, 1, 1]
    readonly property var curveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var curveSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var curveEffects: [0.34, 0.8, 0.34, 1, 1, 1]

    SequentialAnimation {
        id: openAnim

        ParallelAnimation {
            NumberAnimation { target: badge; property: "scale"; to: 1; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveFastSpatial }
            NumberAnimation { target: badge; property: "rotation"; to: 360; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveAccel }
        }
        ParallelAnimation {
            NumberAnimation { target: mark; property: "rotation"; to: 360; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveDecel }
            NumberAnimation { target: mark; property: "opacity"; to: 0; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveEffects }
            NumberAnimation { target: content; property: "opacity"; to: 1; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveEffects }
            NumberAnimation { target: content; property: "scale"; to: 1; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
            NumberAnimation { target: badgeBg; property: "radius"; to: root.cardRadius; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
            NumberAnimation { target: badge; property: "width"; to: root.geo.cardW; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
            NumberAnimation { target: badge; property: "height"; to: root.geo.cardH; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
        }
        ScriptAction {
            script: {
                // From here the card follows the screen size (an output change while locked).
                badge.width = Qt.binding(() => root.unlocking ? badge.width : root.geo.cardW)
                badge.height = Qt.binding(() => root.unlocking ? badge.height : root.geo.cardH)
                content.input.forceActiveFocus()
            }
        }
    }

    SequentialAnimation {
        id: closeAnim

        ParallelAnimation {
            NumberAnimation { target: badge; property: "width"; to: 256; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
            NumberAnimation { target: badge; property: "height"; to: 256; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
            NumberAnimation { target: badgeBg; property: "radius"; to: 64; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
            NumberAnimation { target: content; property: "scale"; to: 0; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSpatial }
            NumberAnimation { target: content; property: "opacity"; to: 0; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveStandard }
            NumberAnimation { target: mark; property: "opacity"; to: 1; duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveStandard }
            SequentialAnimation {
                PauseAnimation { duration: 200 }
                NumberAnimation { target: badge; property: "opacity"; to: 0; duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveStandard }
            }
        }
        ScriptAction { script: root.finished() }
    }

    Connections {
        target: root.session

        function onGranted() {
            root.unlocking = true
            root.veil = 0
            openAnim.stop()
            closeAnim.start()
        }
    }

    Component.onCompleted: {
        veil = 1
        openAnim.start()
        content.input.forceActiveFocus()
    }
}
