pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

import "ytcover.js" as Yt

// Normalized view of whichever MPRIS player is active (Spotify, browsers, ...).
Singleton {
    id: root

    // Fake track for previewing the layout without a real player.
    property bool mock: false
    property bool mockPlaying: true
    property real mockPosition: 72

    readonly property var player: {
        const list = Mpris.players.values
        let first = null
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying)
                return list[i]
            if (first === null)
                first = list[i]
        }
        return first
    }

    readonly property bool present: mock || player !== null
    readonly property string title: mock ? "The Imperial March" : (player?.trackTitle ?? "")
    readonly property string artist: mock ? "John Williams" : (player?.trackArtist ?? "")
    readonly property string source: mock ? "Spotify" : (player?.identity ?? "")
    readonly property string album: mock ? "Star Wars: The Empire Strikes Back" : (player?.trackAlbum ?? "")
    readonly property string rawArt: mock ? "" : (player?.trackArtUrl ?? "")
    // YouTube in the browser: its own thumbnail instead of the browser's 150 x 83 one (ytcover.js).
    property string ytId: ""
    property string ytTitle: ""      // the title ytId was found for
    property int ytTier: 0           // 0 maxres, 1 hq, 2 gave up
    property int ytTries: 0
    readonly property string ytArt: ytId !== "" && ytTitle === title ? Yt.thumb(ytId, ytTier) : ""
    readonly property string art: ytArt !== "" ? ytArt : rawArt
    readonly property bool playing: mock ? mockPlaying : (player?.isPlaying ?? false)
    readonly property real length: mock ? 186 : (player?.length ?? 0)
    readonly property bool canControl: mock || player !== null
    readonly property bool canSeek: mock || (player?.canSeek ?? false)

    property real position: 0

    // A cover view could not load `url`: drop to the next YouTube thumbnail size (several views may report it).
    function artFailed(url) {
        if (url !== "" && url === ytArt)
            ytTier++
    }

    function lookUpCover() {
        ytLookup.running = false
        if (!mock && Yt.needsLookup(rawArt, title)) {
            ytLookup.wanted = title
            ytLookup.command = ["sqlite3", "-safe", "-readonly",
                                "file:" + Quickshell.env("HOME") + "/.config/vivaldi/Default/History?immutable=1",
                                Yt.sql(title)]
            ytLookup.running = true
        }
    }

    onTitleChanged: {
        ytId = ""
        ytTier = 0
        ytTries = 0
        ytRetry.stop()
        Qt.callLater(lookUpCover)
    }
    onRawArtChanged: if (ytId === "") Qt.callLater(lookUpCover)

    // Read-only and never through a shell: sqlite3 gets the SQL as one argument, -safe blocks its dot commands.
    Process {
        id: ytLookup

        property string wanted: ""

        stdout: StdioCollector {
            onStreamFinished: {
                const id = Yt.videoId(text)
                if (ytLookup.wanted !== root.title)
                    return
                if (id !== "") {
                    root.ytTier = 0
                    root.ytTitle = ytLookup.wanted
                    root.ytId = id
                } else if (root.ytTries < 3) {
                    root.ytTries++
                    ytRetry.restart()      // the browser writes a new page to History a few seconds late
                }
            }
        }
    }

    Timer {
        id: ytRetry
        interval: 4000
        onTriggered: root.lookUpCover()
    }

    function toggle() {
        if (mock) mockPlaying = !mockPlaying
        else if (player?.canTogglePlaying) player.togglePlaying()
    }

    function next() {
        if (!mock && player?.canGoNext) player.next()
    }

    function seek(seconds) {
        const s = Math.max(0, Math.min(length, seconds))
        if (mock) mockPosition = s
        else if (player?.canSeek) player.position = s
        position = s
    }

    function previous() {
        if (mock) mockPosition = 0
        else if (player?.canGoPrevious) player.previous()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.present
        onTriggered: {
            if (root.mock) {
                if (root.mockPlaying)
                    root.mockPosition = (root.mockPosition + 1) % 186
                root.position = root.mockPosition
            } else if (root.player) {
                root.player.positionChanged()
                root.position = root.player.position
            }
        }
    }
}
