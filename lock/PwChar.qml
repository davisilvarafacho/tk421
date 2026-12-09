import QtQuick
import QtQuick.Shapes

import "../theme"
import "logic.js" as Logic

// One typed character: it pops in as a random Imperial shape (turning a quarter), then settles into a dot.
// `reveal` shows the real character instead (the eye button).
Item {
    id: ch

    required property int index
    property string shapeName: "Square"
    property string character: ""
    property bool reveal: false
    property bool settled: false

    readonly property real s: 18

    width: 12
    height: 12

    Shape {
        id: glyph

        anchors.centerIn: parent
        width: ch.s
        height: ch.s
        preferredRendererType: Shape.CurveRenderer
        opacity: ch.reveal ? 0 : 1
        scale: 0
        rotation: -90

        Behavior on opacity { NumberAnimation { duration: 200 } }

        ShapePath {
            strokeWidth: -1
            fillColor: Theme.imperial.bright

            PathSvg { path: Logic.shape(ch.settled ? "Circle" : ch.shapeName, ch.s, ch.s) }
        }
    }

    Text {
        anchors.centerIn: parent
        text: ch.character
        textFormat: Text.PlainText
        opacity: ch.reveal ? 1 : 0
        color: Theme.imperial.text
        font.family: Theme.fontFamily
        font.pixelSize: 16

        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    SequentialAnimation {
        running: true

        ParallelAnimation {
            NumberAnimation { target: ch; property: "width"; from: 12; to: 16; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1] }
            NumberAnimation { target: glyph; property: "scale"; from: 0; to: 1; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
            NumberAnimation { target: glyph; property: "rotation"; from: -90; to: 0; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
        }
        PauseAnimation { duration: 30 }
        PropertyAction { target: ch; property: "settled"; value: true }
        ParallelAnimation {
            NumberAnimation { target: glyph; property: "scale"; to: 0.6667; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
            NumberAnimation { target: ch; property: "width"; to: 12; duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1] }
        }
    }
}
