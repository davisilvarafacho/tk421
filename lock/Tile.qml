import QtQuick

import "../theme"

// One block of the lock card: graphite surface, the island's hairline, 18 px corners.
Rectangle {
    color: Theme.imperial.surface
    radius: 18
    border.width: 1
    border.color: Theme.imperial.hairline
}
