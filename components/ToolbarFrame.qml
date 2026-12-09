import QtQuick

// The bar and its popup each clip a slice of the same contour. As the popup
// retracts, the lower arc crosses the seam and becomes the pill's bottom edge.
BarPill {
    required property real panelHeight
    width: parent.width
    height: implicitHeight + panelHeight
    topLeftRadius: implicitHeight / 2
    topRightRadius: topLeftRadius
    bottomLeftRadius: Math.min(22, height / 2)
    bottomRightRadius: bottomLeftRadius
}
