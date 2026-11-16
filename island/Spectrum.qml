import QtQuick

import "../theme"

// Spectrum bars grown from the centre line, up and down (or up from the bottom with `fromBottom`). `bandOrder` picks cava bands (empty: all, in order).
Row {
    id: spectrum

    property var levels: []
    property int bands: 24
    property var bandOrder: []
    property real barWidth: 2
    property bool fromBottom: false
    // Depends only on `bands`/`bandOrder`, never on `levels`, so the Repeater is not rebuilt on every frame.
    readonly property var order: bandOrder.length > 0 ? bandOrder : Array.from({ length: bands }, (_, i) => i)

    spacing: order.length > 1 ? (width - barWidth * order.length) / (order.length - 1) : 0

    Repeater {
        model: spectrum.order

        delegate: Item {
            required property int modelData

            width: spectrum.barWidth
            height: spectrum.height

            Rectangle {
                y: spectrum.fromBottom ? parent.height - height : (parent.height - height) / 2
                width: parent.width
                height: Math.max(2, Math.round((spectrum.levels[modelData] ?? 0) * parent.height))
                radius: width / 2
                color: Theme.imperial.muted
            }
        }
    }
}
