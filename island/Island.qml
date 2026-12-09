import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

import "../components"
import "../services"
import "../theme"
import "../widgets/logic.js" as WidgetLogic

// Dynamic Island: replaces the bar clock. Idle pill -> media pill -> volume HUD -> calendar/agenda card.
// Priority: open > notify > pill > hud > media > idle. Media has two sizes: a 300 x 42 pill (cover, clock and date,
// live spectrum) and, while hovered, the 600 x 132 now-playing deck. The card opens only on a click, into one of two
// views picked by where the click lands: the clock / date part opens the calendar view (820 x 456), the music part
// (cover, title, spectrum) the media view (720 x 340); a chip in each view jumps to the other. It closes on a click
// outside or Esc. Prototype of the views: prototypes/island-views/index.html Prototype: prototypes/island-now-playing/index.html Hangs from the top edge of the screen (see `silhouette`). Prototype: prototypes/dynamic-island/index.html
PanelWindow {
    id: win

    readonly property var c: Theme.imperial

    readonly property int idleHeight: 42      // the island hangs from the top edge of the screen
    readonly property int contentCenter: 19   // clock, art and equalizer sit here; the rest of the idle height is bottom padding
    readonly property int flare: 10           // radius of the concave curve where it meets the edge

    property bool hovered: false      // the pointer is on the island (with a short enter delay and leave grace)
    property bool pinned: false       // the card is open: a click on the island or IPC `toggle`
    property bool hud: false
    property string tab: "agenda"      // open view: agenda (calendar) | media; set by where the click lands
    readonly property bool open: pinned
    readonly property bool playing: Media.playing
    // Music state: while a player plays, and for a minute after it pauses, so the deck can resume it.
    readonly property bool mediaShown: Media.present && (Media.playing || pauseGrace.running)
    readonly property bool media: mediaShown && !open && !hud && !pill && !notify
    readonly property bool deck: media && hovered
    // Music pill: cover, clock + date and spectrum hugging the clock, 14 px apart, 16 px from the ends.
    readonly property int miniWidth: Math.round(miniClock.implicitWidth) + 2 * (16 + 14) + 24 + 36
    readonly property bool mini: media && !hovered
    readonly property int bands: 48
    property var levels: Array(bands).fill(0)      // live spectrum from cava, 0..1 per band (bass first)
    readonly property bool pill: Hud.active && !open      // a brief confirmation, above the volume HUD
    readonly property bool notify: Notifications.toast !== null && !open      // a notification popup, above the HUD

    property date viewDate: clock.date
    property date selected: clock.date

    anchors.top: true
    margins.top: 0      // flush with the screen edge
    implicitWidth: 880      // the open card (820) plus a flare on each side
    implicitHeight: 510
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "tk421-island"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // The open card closes on a click outside it or on Esc.
    HyprlandFocusGrab {
        windows: [win]
        active: win.open
        onCleared: win.pinned = false
    }

    Shortcut {
        sequence: "Escape"
        enabled: win.open
        onActivated: win.pinned = false
    }

    Timer {
        id: pauseGrace
        interval: 60000
    }

    Connections {
        target: Media

        function onPlayingChanged() {
            if (!Media.playing)
                pauseGrace.restart()
        }
    }

    // Live spectrum: cava reads what PipeWire plays, 48 bands at 60 fps, only while the music state or an open view
    // shows and music plays.
    Process {
        running: (win.media || win.open) && Media.playing
        command: ["cava", "-p", Quickshell.shellPath("island/cava.conf")]
        stdout: SplitParser {
            onRead: line => win.levels = WidgetLogic.parseFrame(line, win.bands, 1000)
        }
        onRunningChanged: if (!running) win.levels = Array(win.bands).fill(0)
    }

    // Only the island itself takes input; the rest of the window is click-through.
    mask: Region { item: card }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    component Ease: NumberAnimation {
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
    }

    // 0 while the card is shorter than `bottom` (the lower edge of a piece of content) plus 40 px, 1 once it clears
    // it by 100 px: content is gone before the collapsing card gets down to it.
    function reveal(bottom) {
        return Math.max(0, Math.min(1, (card.height - bottom - 40) / 60))
    }

    onOpenChanged: {
        Notifications.islandOpen = open
        if (open) {
            hud = false
            Agenda.refreshIfStale()
            calendarView.settle()
        } else {
            viewDate = clock.date
            selected = clock.date
            tab = "agenda"
        }
    }

    Connections {
        target: Audio

        function onChanged() {
            if (!win.open) {
                win.hud = true
                hudTimer.restart()
            }
        }
    }

    Timer {
        id: hudTimer
        interval: 1600
        onTriggered: win.hud = false
    }

    Timer {
        id: enterTimer
        interval: 120      // passing over the island does nothing
        onTriggered: win.hovered = true
    }

    Timer {
        id: closeTimer
        interval: 260
        onTriggered: win.hovered = false
    }

    IpcHandler {
        target: "island"

        function toggle(): void {
            win.pinned = !win.pinned
        }

        function tab(name: string): void {
            if (name === "agenda" || name === "calendar")
                win.tab = "agenda"
            else if (name === "media")
                win.tab = "media"
        }

        function currentTab(): string {
            return win.tab
        }

        // Select a day of the agenda (YYYY-MM-DD), for visual checks.
        function selectDate(iso: string): void {
            const p = iso.split("-")
            const day = new Date(parseInt(p[0]), parseInt(p[1]) - 1, parseInt(p[2]))

            if (!isNaN(day.getTime())) {
                win.selected = day
                win.viewDate = day
            }
        }
    }

    // Silhouette of the card: stuck to the top edge, concave flares where it meets the edge, rounded bottom
    // corners. It follows the card's animated size; the card itself only clips and positions the content.
    Shape {
        id: silhouette

        readonly property real f: win.flare
        readonly property real w: card.width
        readonly property real h: card.height
        readonly property real r: Math.max(0, Math.min(card.radius, h - f, w / 2))

        anchors.horizontalCenter: card.horizontalCenter
        y: 0
        width: w + 2 * f
        height: h
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: win.c.ink
            // A faint light hairline: the grey Imperial border read as a halo against bright wallpapers.
            strokeColor: win.notify && toastView.critical ? win.c.danger : win.c.hairline
            strokeWidth: 1

            // Starts above the screen so the closing top line is never drawn.
            startX: 0
            startY: -2
            PathLine { x: 0; y: 0 }
            PathArc { x: silhouette.f; y: silhouette.f; radiusX: silhouette.f; radiusY: silhouette.f; direction: PathArc.Clockwise }
            PathLine { x: silhouette.f; y: silhouette.h - silhouette.r }
            PathArc { x: silhouette.f + silhouette.r; y: silhouette.h; radiusX: silhouette.r; radiusY: silhouette.r; direction: PathArc.Counterclockwise }
            PathLine { x: silhouette.f + silhouette.w - silhouette.r; y: silhouette.h }
            PathArc { x: silhouette.f + silhouette.w; y: silhouette.h - silhouette.r; radiusX: silhouette.r; radiusY: silhouette.r; direction: PathArc.Counterclockwise }
            PathLine { x: silhouette.f + silhouette.w; y: silhouette.f }
            PathArc { x: silhouette.w + 2 * silhouette.f; y: 0; radiusX: silhouette.f; radiusY: silhouette.f; direction: PathArc.Clockwise }
            PathLine { x: silhouette.w + 2 * silhouette.f; y: -2 }
        }
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: 0

        width: win.open ? (win.tab === "media" ? 720 : 820) : win.notify ? 360 : win.pill ? 290 : win.hud ? 340 : win.deck ? 600 : win.mini ? win.miniWidth : 144
        height: win.open ? (win.tab === "media" ? 340 : 456) : win.notify ? toastView.height : win.pill || win.hud ? 52 : win.deck ? 132 : win.idleHeight
        radius: 18      // one radius in every state; leaves a straight wall below the flare in the idle pill (38 - 10 - 18)
        color: "transparent"
        clip: true
        // SUPER+Space: the launcher (launcher/Launcher.qml, Overlay layer) grows out of this exact shape and covers it.
        opacity: Launch.open ? 0 : 1

        Behavior on opacity { NumberAnimation { duration: Launch.open ? 0 : 200 } }

        Binding { target: Launch; property: "islandWidth"; value: card.width }
        Binding { target: Launch; property: "islandHeight"; value: card.height }

        Behavior on width { Ease { duration: win.open || win.deck ? 520 : 340 } }
        Behavior on height { Ease { duration: win.open || win.deck ? 520 : 340 } }
        Behavior on radius { Ease { duration: win.open ? 520 : 340 } }

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    closeTimer.stop()
                    if (win.notify)
                        Notifications.toastHovered = true      // hovering a popup expands it, it does not open the card
                    else
                        enterTimer.restart()      // hovering grows the music pill into the deck; only a click opens the card
                } else {
                    Notifications.toastHovered = false
                    enterTimer.stop()
                    closeTimer.restart()
                    if (!Media.playing && pauseGrace.running)
                        pauseGrace.restart()      // paused from the deck: keep it reachable a while longer
                }
            }
        }

        // A click on the island opens the card (the deck's buttons take their own clicks first), into the view of the
        // part it lands on: the music pill's ends and the deck's left (cover, title) open media, the clock and date
        // (and every other state) open the calendar. The zone under the pointer lights up faintly.
        MouseArea {
            id: openArea

            // [x, y, width, height, tab] of the zone at x, for the current state.
            function zoneAt(x) {
                if (win.mini) {
                    const w = win.miniWidth
                    if (x < 47) return [6, 5, 38, 32, "media"]
                    if (x >= w - 59) return [w - 58, 5, 52, 32, "media"]
                    return [48, 5, w - 108, 32, "agenda"]
                }
                if (win.deck) {
                    // The clock column plus 14 px each side and 10 px above and below; the music part takes the rest.
                    const cx = deckView.x + deckTime.x - 14
                    const cy = deckView.y + deckTime.y - 10
                    return x < cx - 4 ? [8, 8, cx - 14, 110, "media"]
                                      : [cx, cy, deckTime.width + 28, deckTime.height + 20, "agenda"]
                }
                return [0, 0, 0, 0, "agenda"]
            }

            readonly property var zone: containsMouse && (win.mini || win.deck) ? zoneAt(mouseX) : null

            anchors.fill: parent
            z: -1
            enabled: !win.open && !win.notify
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                enterTimer.stop()
                if (mouse.button === Qt.MiddleButton) {
                    Launch.toggleRequested()      // the middle button opens the launcher, as SUPER+Space does
                    return
                }
                win.tab = zoneAt(mouse.x)[4]
                win.pinned = true
            }

            Rectangle {
                visible: openArea.zone !== null
                x: openArea.zone ? openArea.zone[0] : 0
                y: openArea.zone ? openArea.zone[1] : 0
                width: openArea.zone ? openArea.zone[2] : 0
                height: openArea.zone ? openArea.zone[3] : 0
                radius: 12
                color: Qt.alpha(Theme.imperial.foreground, 0.05)
            }
        }

        // 2. Music pill: cover thumb, clock and short date, a 9-bar spectrum mirrored around its centre line.
        Item {
            width: parent.width
            height: win.idleHeight
            opacity: win.mini ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: win.mini ? 140 : 0 }
                    NumberAnimation { duration: win.mini ? 220 : 100 }
                }
            }

            Cover {
                x: 16
                anchors.verticalCenter: parent.top
                anchors.verticalCenterOffset: parent.height / 2
                width: 24
                height: 24
                radius: 7
            }

            Row {
                id: miniClock

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.top
                anchors.verticalCenterOffset: parent.height / 2 + 3      // +3: the digits' ink sits above the text box centre
                spacing: 10

                Text {
                    anchors.baseline: miniDate.baseline
                    renderType: Text.CurveRendering
                    text: Qt.formatTime(clock.date, "HH:mm")
                    color: win.c.text
                    font.family: Theme.displayFont
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    font.letterSpacing: 1.4
                }

                Text {
                    id: miniDate
                    renderType: Text.CurveRendering
                    text: Qt.locale("en_US").toString(clock.date, "ddd d MMM")
                    color: win.c.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            Spectrum {
                x: parent.width - width - 16
                anchors.verticalCenter: parent.top
                anchors.verticalCenterOffset: parent.height / 2
                width: 36
                height: 18
                levels: win.levels
                bandOrder: [40, 24, 12, 4, 0, 6, 16, 28, 44]      // highs at the ends, bass in the middle
                barWidth: 2
            }
        }

        // 3. Now-playing deck (music + hover): cover, title, artist, transport and spectrum, a large clock and the date.
        Item {
            id: deckView

            x: (parent.width - width) / 2
            width: 600
            height: 126      // 132 minus 6 px of bottom padding, as the idle pill
            opacity: win.deck ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: win.deck ? 160 : 0 }
                    NumberAnimation { duration: win.deck ? 240 : 90 }
                }
            }

            Cover {
                id: deckCover
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                width: 96
                height: 96
                radius: 14
            }

            Column {
                id: deckTime
                anchors.right: parent.right
                anchors.rightMargin: 26
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.right: parent.right
                    renderType: Text.CurveRendering
                    text: Qt.formatTime(clock.date, "HH:mm")
                    color: win.c.text
                    font.family: Theme.displayFont
                    font.pixelSize: 50
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }

                Item { width: 1; height: 8 }

                Text {
                    anchors.right: parent.right
                    renderType: Text.CurveRendering
                    text: Qt.locale("en_US").toString(clock.date, "dddd").toUpperCase()
                    color: win.c.text
                    font.family: Theme.displayFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.6
                }

                Item { width: 1; height: 4 }

                Text {
                    anchors.right: parent.right
                    renderType: Text.CurveRendering
                    text: Qt.locale("en_US").toString(clock.date, "d MMMM").toUpperCase()
                    color: win.c.faint
                    font.family: Theme.displayFont
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    font.letterSpacing: 1.4
                }
            }

            Column {
                x: deckCover.x + deckCover.width + 18
                anchors.verticalCenter: parent.verticalCenter
                width: deckTime.x - x - 40      // leaves room for both click zones' padding

                Text {
                    width: parent.width
                    renderType: Text.CurveRendering
                    text: Media.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: win.c.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }

                Item { width: 1; height: 2 }

                Text {
                    width: parent.width
                    renderType: Text.CurveRendering
                    text: Media.artist
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: win.c.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }

                Item { width: 1; height: 12 }

                Row {
                    x: -8
                    width: parent.width + 8
                    spacing: 6

                    DeckButton { id: prevButton; glyph: "skip_previous"; onClicked: Media.previous() }
                    DeckButton { glyph: Media.playing ? "pause" : "play_arrow"; main: true; onClicked: Media.toggle() }
                    DeckButton { id: nextButton; glyph: "skip_next"; onClicked: Media.next() }

                    Spectrum {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 3 * 32 - 3 * 6 - 8
                        height: 28
                        levels: win.levels
                        bandOrder: Array.from({ length: 24 }, (_, i) => 2 * i)      // every other of cava's 48 bands
                        barWidth: Math.max(2, (width - 6 * 23) / 24)
                    }
                }

                Item { width: 1; height: 10 }

                // Track progress, as wide as the transport row so the column ends on one edge.
                Rectangle {
                    width: parent.width
                    height: 2
                    radius: 1
                    color: win.c.surfaceAlt

                    Rectangle {
                        width: Media.length > 0 ? parent.width * Math.max(0, Math.min(1, Media.position / Media.length)) : 0
                        height: parent.height
                        radius: 1
                        color: win.c.muted
                    }
                }
            }
        }

        // Clock: one element, centred in every state.
        Text {
            renderType: Text.CurveRendering
            id: time

            anchors.horizontalCenter: parent.horizontalCenter
            y: win.open ? 20 : 7      // 7 puts the Orbitron digits' ink at the pill's vertical centre; 20 the views' header row
            scale: win.open ? 0.7 : 0.66
            transformOrigin: Item.Top
            opacity: (win.hud || win.pill || win.notify || win.media) && !win.open ? 0 : 1
            textFormat: Text.RichText
            // The open views show HH:mm only, as in the prototype; the idle pill keeps the muted seconds.
            text: Qt.formatTime(clock.date, "HH:mm") + (win.open ? "" : "<font color=\"" + win.c.muted + "\">:" + Qt.formatTime(clock.date, "ss") + "</font>")
            color: win.c.text
            font.family: Theme.displayFont
            font.pixelSize: 30
            font.weight: Font.Medium
            font.letterSpacing: 2

            Behavior on y { Ease { duration: win.open ? 520 : 340 } }
            Behavior on scale { Ease { duration: win.open ? 520 : 340 } }
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        // Volume HUD (brightness will reuse it once a backend exists).
        Row {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 12
            opacity: win.hud && !win.pill && !win.notify && !win.open ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: win.hud ? 120 : 0 }
                    NumberAnimation { duration: win.hud ? 240 : 120 }
                }
            }

            readonly property bool off: Audio.muted || Audio.volume <= 0
            readonly property int cells: 20
            readonly property int lit: Math.round(Math.max(0, Math.min(1, Audio.volume)) * cells)

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: parent.off ? "volume_off" : "volume_up"
                size: 18
                color: parent.off ? win.c.dangerText : win.c.text
            }

            // Segmented power-cell gauge (same as the sound flyout). Prototype: prototypes/sound-flyout/hud.html
            Item {
                id: gauge

                readonly property real step: width / parent.cells

                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 18 - 44 - 24
                height: 12

                Repeater {
                    model: gauge.parent.cells

                    delegate: Rectangle {
                        required property int index
                        readonly property bool on: index < gauge.parent.lit

                        // Pixel-snapped so every cell stays crisp.
                        x: Math.round(index * gauge.step)
                        width: Math.round((index + 1) * gauge.step) - x - 2
                        height: 12
                        radius: 1
                        color: !on ? Theme.tone("#26252A")
                            : gauge.parent.off ? Theme.tone("#4A494E")
                            : index === gauge.parent.lit - 1 ? win.c.accent : win.c.text

                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }
            }

            Text {
                renderType: Text.CurveRendering
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 1
                width: 44
                horizontalAlignment: Text.AlignRight
                textFormat: Text.RichText
                text: Audio.muted ? "MUTE"
                    : Math.round(Math.max(0, Math.min(1, Audio.volume)) * 100)
                        + "<span style=\"font-size:9px; color:" + win.c.muted + "\">%</span>"
                color: Audio.muted ? win.c.dangerText : win.c.text
                font.family: Theme.displayFont
                font.pixelSize: Audio.muted ? 11 : 13
                font.letterSpacing: Audio.muted ? 1.5 : 0
                font.weight: Font.Medium
            }
        }

        // Hud pill: a glyph or an image, a label and a state (power actions, opening a tray app). Services/Hud.qml.
        Item {
            anchors.fill: parent
            opacity: win.pill && !win.notify ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: win.pill ? 120 : 0 }
                    NumberAnimation { duration: win.pill ? 240 : 120 }
                }
            }

            Icon {
                visible: Hud.glyph !== ""
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                name: Hud.glyph
                size: Theme.iconSize.bar      // the label starts at x 48: a 24 px hero glyph would leave 4 px
                color: win.c.text
            }

            Image {
                visible: Hud.image !== ""
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                source: Hud.image
                sourceSize: Qt.size(36, 36)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            Text {
                x: 48
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 1      // Orbitron's digits sit ~1px high at this size
                width: stateText.x - x - 8
                text: Hud.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: win.c.muted
                renderType: Text.CurveRendering
                font.family: Theme.displayFont
                font.pixelSize: 9
                font.letterSpacing: 1.6
                font.capitalization: Font.AllUppercase
            }

            Text {
                id: stateText

                x: parent.width - 20 - implicitWidth
                anchors.verticalCenter: parent.verticalCenter
                text: Hud.state
                textFormat: Text.PlainText
                color: win.c.text
                renderType: Text.CurveRendering
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }

        // Notification popup (services/Notifications.qml). Prototype: prototypes/notifications/index.html
        NotificationToast {
            id: toastView

            opacity: win.notify ? 1 : 0
            visible: opacity > 0
            hovered: win.notify && Notifications.toastHovered
            onDismissed: Notifications.hideToast(true)

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: win.notify ? 120 : 0 }
                    NumberAnimation { duration: win.notify ? 240 : 120 }
                }
            }
        }

        // Open views: calendar and media, cross-faded and centred while the card re-sizes between them. Each piece
        // fades with the card's height (`reveal`) so nothing pokes out of the collapsing silhouette; opening un-blurs it.
        Item {
            id: body

            property real veil: win.open ? 0 : 1      // 1 = blurred, 0 = sharp
            property real shown: win.open ? 1 : 0

            anchors.fill: parent
            opacity: shown * win.reveal(140)
            scale: win.open ? 1 : 0.97
            transformOrigin: Item.Top
            visible: opacity > 0

            // Only rendered through the blur while it is animating, so settled text stays crisp.
            layer.enabled: veil > 0.001
            layer.effect: MultiEffect {
                blurEnabled: true
                blurMax: 32
                blur: body.veil * 0.25      // 0.25 of blurMax = 8 px
            }

            Behavior on shown {
                SequentialAnimation {
                    PauseAnimation { duration: win.open ? 140 : 0 }
                    NumberAnimation { duration: win.open ? 320 : 60 }
                }
            }
            Behavior on scale { Ease { duration: win.open ? 520 : 60 } }
            Behavior on veil {
                SequentialAnimation {
                    PauseAnimation { duration: win.open ? 140 : 0 }
                    NumberAnimation { duration: win.open ? 380 : 60 }
                }
            }

            CalendarView {
                id: calendarView

                x: (parent.width - width) / 2
                today: clock.date
                viewDate: win.viewDate
                selected: win.selected
                levels: win.levels
                opacity: win.tab === "agenda" ? 1 : 0
                visible: opacity > 0
                onPicked: day => win.selected = day
                onViewed: month => win.viewDate = month
                onJump: win.tab = "media"

                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: win.tab === "agenda" ? 160 : 0 }
                        NumberAnimation { duration: win.tab === "agenda" ? 260 : 120 }
                    }
                }
            }

            MediaView {
                x: (parent.width - width) / 2
                today: clock.date
                levels: win.levels
                opacity: win.tab === "media" ? 1 : 0
                visible: opacity > 0
                onJump: win.tab = "agenda"

                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: win.tab === "media" ? 160 : 0 }
                        NumberAnimation { duration: win.tab === "media" ? 260 : 120 }
                    }
                }
            }
        }
    }
}
