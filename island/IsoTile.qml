import QtQuick

import "../theme"
import QtQuick.Shapes

// A faint isometric floor tile (a rhombus with a hairline and two centre lines) for the island's small iso scenes.
Shape {
    id: tile

    width: 280
    height: Math.round(width * 0.577)
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: Qt.alpha(Theme.imperial.foreground, 0.1)
        strokeWidth: 1
        fillColor: Qt.alpha(Theme.imperial.foreground, 0.025)
        startX: tile.width / 2; startY: 0
        PathLine { x: tile.width; y: tile.height / 2 }
        PathLine { x: tile.width / 2; y: tile.height }
        PathLine { x: 0; y: tile.height / 2 }
        PathLine { x: tile.width / 2; y: 0 }
    }

    ShapePath {
        strokeColor: Qt.alpha(Theme.imperial.foreground, 0.05)
        strokeWidth: 1
        fillColor: "transparent"
        startX: tile.width / 4; startY: tile.height / 4
        PathLine { x: tile.width * 3 / 4; y: tile.height * 3 / 4 }
        PathMove { x: tile.width * 3 / 4; y: tile.height / 4 }
        PathLine { x: tile.width / 4; y: tile.height * 3 / 4 }
    }
}
