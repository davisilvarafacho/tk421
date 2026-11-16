import QtQuick

import "../theme"

// Orbitron label of a lock tile ("CAVA", "COMMS LOG"): small caps with wide tracking.
Text {
    color: Theme.imperial.faint
    font.family: Theme.displayFont
    font.pixelSize: 11
    font.weight: Font.Medium
    font.letterSpacing: 2.2
    font.capitalization: Font.AllUppercase
    renderType: Text.CurveRendering
}
