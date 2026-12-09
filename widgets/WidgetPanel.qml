import QtQuick
import QtQuick.Effects

import "../theme"
import "../components"

// The quiet ink panel every desktop widget sits in: the shell's 20 px radius, opaque black, faint hairline.
// A small Orbitron label top-left, an optional Geist note top-right, content below (a Column).
Rectangle {
    id: panel

    property string label: ""
    property string aside: ""
    property url icon: ""
    property string iconName: ""               // optional monochrome mark before the label (an SVG in assets/)
    default property alias content: body.data

    implicitHeight: body.y + body.implicitHeight + 20
    radius: 20
    color: Theme.imperial.ink
    border.width: 1
    border.color: Theme.imperial.hairline

    Image {
        id: mark

        x: 20
        y: 16
        width: 15
        height: 15
        visible: panel.icon.toString() !== ""
        source: panel.icon
        layer.enabled: Theme.whiteMode
        layer.effect: MultiEffect { brightness: -0.65 }
        sourceSize: Qt.size(15, 15)
    }

    Icon {
        id: symbolMark
        x: 20
        y: 16
        visible: panel.iconName !== ""
        name: panel.iconName
        color: Theme.imperial.muted
        size: 15
    }

    Text {
        x: (mark.visible || symbolMark.visible) ? 20 + 15 + 9 : 20
        y: 19
        text: panel.label
        color: Theme.imperial.muted
        renderType: Text.CurveRendering
        font.family: Theme.displayFont
        font.pixelSize: 10
        font.letterSpacing: 2.2
        font.capitalization: Font.AllUppercase
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 18
        text: panel.aside
        textFormat: Text.PlainText
        color: Theme.imperial.faint
        renderType: Text.CurveRendering
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Column {
        id: body

        x: 20
        y: 43
        width: panel.width - 40
    }
}
