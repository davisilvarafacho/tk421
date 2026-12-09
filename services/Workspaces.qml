pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

import "../workspaces/logic.js" as Logic

// State of the workspace preview and of moving a window between workspaces (bar pill + workspaces/WorkspacePanel.qml).
// Hover rule copied from the resources panel: opens 120 ms after the pointer reaches a number (at once when already open),
// closes 180 ms after it leaves the pill and the panel. Moves are silent (the user stays where they are) and can be undone for 5 s.
// Spec: docs/superpowers/specs/2026-11-17-workspace-preview-move-design.md
Singleton {
    id: root

    readonly property bool active: true

    property int shown: 0                    // number being previewed, 0 = closed
    property bool pointerInside: false       // set by the panel
    property bool dragging: false            // a tile is being dragged
    property int dragTarget: 0               // number under the dragged tile, 0 = none
    property var cellRects: ({})             // { "<n>": { x, y, w, h } } of the pill's numbers, screen coordinates
    property var undoInfo: null              // { address, label, from, to } of the last move
    property var windows: []                 // see rebuild()
    readonly property var occupied: windows.map(w => w.ws)
    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0
    // Only reassigned when the list really changes: a new array would rebuild the pill's cells (and re-fire their hover).
    property var numbers: Logic.numbers([], 0)

    function refreshNumbers(): void {
        const n = Logic.numbers(occupied, activeId)
        if (n.join(",") !== numbers.join(",")) {
            numbers = n
            // Forget the rectangles of numbers that left the pill: they would stay drop targets.
            const kept = {}
            for (const k in cellRects)
                if (n.indexOf(Number(k)) >= 0)
                    kept[k] = cellRects[k]
            cellRects = kept
        }
    }

    onWindowsChanged: refreshNumbers()
    onActiveIdChanged: refreshNumbers()

    property int pendingNumber: 0
    property string lastWindowsJson: ""

    property double quietUntil: 0            // after a drop the pointer rests on a number: no preview for a moment, so the toast shows

    function hover(n: int): void {
        if (Date.now() < quietUntil)
            return
        closeTimer.stop()
        if (shown > 0) {
            shown = n
        } else {
            pendingNumber = n
            openTimer.restart()
        }
    }

    function leave(): void {
        openTimer.stop()
        closeTimer.restart()
    }

    function openPreview(n: int): void {
        closeTimer.stop()
        scheduleRefresh()
        shown = n
    }

    function closePreview(): void {
        openTimer.stop()
        closeTimer.stop()
        shown = 0
    }

    onPointerInsideChanged: {
        if (pointerInside)
            closeTimer.stop()
        else if (shown > 0)
            closeTimer.restart()
    }

    // A click on a number in the pill: go to that workspace and drop the preview (the switch is the feedback).
    function focusWorkspace(n: int): void {
        const cmd = Logic.focusCommand(n)
        if (cmd === "")
            return
        Hyprland.dispatch(cmd)
        closePreview()
    }

    function setCellRect(n: int, x: real, y: real, w: real, h: real): void {
        const next = Object.assign({}, cellRects)
        next[String(n)] = { x: x, y: y, w: w, h: h }
        cellRects = next
    }

    function moveWindow(address: string, to: int, from: int, label: string): void {
        if (!Logic.isTarget(to, from))
            return
        Hyprland.dispatch(Logic.moveCommand(address, to, false))
        quietUntil = Date.now() + 800
        undoInfo = { address: address, label: label, from: from, to: to }
        undoTimer.restart()
        scheduleRefresh()
    }

    function undo(): void {
        const u = undoInfo
        if (!u)
            return
        const ok = Logic.canUndo(windows, u)
        undoInfo = null
        undoTimer.stop()
        if (ok)         // the window is gone or was moved again: do nothing (addresses can be reused)
            Hyprland.dispatch(Logic.moveCommand(u.address, u.from, false))
        scheduleRefresh()
    }

    function scheduleRefresh(): void {
        refreshTimer.restart()
    }

    // Plain objects for logic.js, from the compositor's own window list. Positions are in screen pixels.
    function rebuild(): void {
        const out = []
        for (const t of Hyprland.toplevels.values) {
            if (!t.address)
                continue
            const o = t.lastIpcObject ?? {}
            const ws = t.workspace?.id ?? o.workspace?.id ?? 0
            if (ws <= 0)
                continue        // a stale toplevel the compositor no longer lists, or one on a special workspace
            out.push({
                address: Logic.normalizeAddress(t.address),
                ws: ws,
                cls: o.class ?? "",
                title: t.title ?? o.title ?? "",
                pinned: o.pinned ?? false,
                floating: o.floating ?? false,
                x: o.at?.[0] ?? 0,
                y: o.at?.[1] ?? 0,
                w: o.size?.[0] ?? 0,
                h: o.size?.[1] ?? 0
            })
        }
        const json = JSON.stringify(out)
        if (json !== lastWindowsJson) {         // an identical list must not rebuild the preview's tiles (it would end a drag)
            lastWindowsJson = json
            windows = out
        }
        if (undoInfo && !windows.some(w => w.address === undoInfo.address))
            undoInfo = null         // the window closed: nothing left to undo
        // The number list can shrink while the panel is open (a workspace emptied): fall back to the nearest listed number.
        if (shown > 0 && numbers.indexOf(shown) < 0) {
            let best = numbers[0]
            for (const n of numbers)
                if (Math.abs(n - shown) < Math.abs(best - shown))
                    best = n
            shown = best
        }
    }

    // The Wayland toplevel of a window address, for the preview's live capture; null until the compositor announced it.
    function toplevelFor(address: string): var {
        const a = Logic.normalizeAddress(address)
        for (const t of Hyprland.toplevels.values)
            if (t.address && Logic.normalizeAddress(t.address) === a)
                return t.wayland
        return null
    }

    function windowCounts(): string {
        const c = {}
        for (const w of windows)
            c[w.ws] = (c[w.ws] ?? 0) + 1
        return Object.keys(c).sort((a, b) => a - b).map(k => k + ":" + c[k]).join(",")
    }

    Timer {
        id: openTimer
        interval: 120
        onTriggered: root.openPreview(root.pendingNumber)
    }

    Timer {
        id: closeTimer
        interval: 180
        onTriggered: if (!root.dragging && !root.pointerInside) root.shown = 0
    }

    Timer {
        id: undoTimer
        interval: 5000
        onTriggered: root.undoInfo = null
    }

    // Ask the compositor for fresh window data, then rebuild once it has had time to answer.
    Timer {
        id: refreshTimer
        interval: 120
        onTriggered: {
            Hyprland.refreshToplevels()
            rebuildTimer.restart()
        }
    }

    Timer {
        id: rebuildTimer
        interval: 300
        onTriggered: root.rebuild()
    }

    Connections {
        target: Hyprland.toplevels

        function onValuesChanged() {
            rebuildTimer.restart()
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (["movewindowv2", "openwindow", "closewindow", "changefloatingmode", "pin", "windowtitlev2"].indexOf(event.name) >= 0)
                root.scheduleRefresh()
        }
    }

    Component.onCompleted: scheduleRefresh()

    IpcHandler {
        target: "workspaces"

        function status(): string {
            return "shown=" + root.shown + " dragging=" + root.dragging + " target=" + root.dragTarget
                + " windows=" + root.windowCounts() + " undo=" + (root.undoInfo ? "yes" : "no")
        }

        // Geometry the preview draws, no titles: "<ws> x,y wxh pinned" per line.
        function layout(): string {
            return root.windows.map(w => w.ws + " " + w.x + "," + w.y + " " + w.w + "x" + w.h + (w.pinned ? " pinned" : "") + (w.floating ? " floating" : "")).join("\n")
        }

        function open(n: int): void {
            root.openPreview(n)
        }

        function close(): void {
            root.closePreview()
        }

        function undo(): void {
            root.undo()
        }

        // For tests on a throwaway window only: moves it silently to workspace n.
        function move(address: string, n: int): void {
            const a = Logic.normalizeAddress(address)
            const w = root.windows.find(x => x.address === a)
            root.moveWindow(a, n, w ? w.ws : 0, w ? (w.title || w.cls) : a)
        }
    }
}
