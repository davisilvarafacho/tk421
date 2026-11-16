import QtQuick

import "../services"
import "logic.js" as Logic

// The lock card's content, Caelestia's three columns: cava, fetch and media on the left; clock, plaque and
// password in the centre; resources and the comms log on the right. `geo` is Logic.layout(screen height).
Item {
    id: root

    required property var session
    required property var geo
    property bool active: false
    property alias input: center.input

    function reshuffle() {
        center.reshuffle()
    }

    width: geo.rootW
    height: geo.rootH

    Binding {
        target: Resources
        property: "lockWatched"
        value: root.active
    }

    Column {
        id: left

        width: root.geo.sideWidth
        height: parent.height
        spacing: 12

        CavaCard {
            id: cava
            width: parent.width
            height: implicitHeight
            active: root.active
            tall: root.geo.tall
        }

        FetchCard {
            id: fetch
            width: parent.width
            height: implicitHeight
            active: root.active
            sideWidth: root.geo.sideWidth
            rootHeight: root.geo.rootH
        }

        MediaCard {
            width: parent.width
            height: parent.height - cava.height - fetch.height - 2 * parent.spacing
        }
    }

    LockCenter {
        id: center

        x: left.width + 40
        height: parent.height
        session: root.session
        centerScale: root.geo.centerScale
        active: root.active
    }

    Column {
        x: center.x + center.width + 40
        width: root.geo.sideWidth
        height: parent.height
        spacing: 12

        ResourcesCard {
            id: res
            width: parent.width
            height: implicitHeight
            active: root.active
            sideWidth: root.geo.sideWidth
        }

        CommsCard {
            width: parent.width
            height: parent.height - res.height - parent.spacing
            active: root.active
        }
    }
}
