.pragma library

// Pure rules of the workspace preview and the move-window drag. Prototype: prototypes/workspaces/index.html
// Spec: docs/superpowers/specs/2026-11-17-workspace-preview-move-design.md

var MAX = 10                 // workspaces 1..10 exist in the Hyprland config
var WIDGETS = 6              // the desktop widgets workspace: never a target, never previewed windows moved there
var BASE = [1, 2, 3, 4]      // always shown in the pill
var WIDGET_CLASS = "com.tk421.widget."

function normalizeAddress(a) {
    var s = String(a)
    return s.indexOf("0x") === 0 ? s : "0x" + s
}

// The Lua expression for `hyprctl dispatch` / Hyprland.dispatch. Following is the default: only the silent move names `follow`.
function moveCommand(address, ws, follow) {
    return 'hl.dsp.window.move({ window = "address:' + normalizeAddress(address) + '", workspace = ' + ws
        + (follow ? "" : ", follow = false") + " })"
}

// Going to a workspace: the same call as the SUPER+1..9 binds. Empty for numbers the pill never offers.
function focusCommand(n) {
    return isUserWorkspace(n) ? "hl.dsp.focus({ workspace = " + n + " })" : ""
}

function isTarget(n, from) {
    return Number.isInteger(n) && n >= 1 && n <= MAX && n !== WIDGETS && n !== from
}

function isUserWorkspace(n) {
    return Number.isInteger(n) && n >= 1 && n <= MAX && n !== WIDGETS
}

// Numbers for the pill: 1..4 always, plus occupied workspaces and the active one when they are 5..10 (never 6).
function numbers(occupied, active) {
    var out = BASE.slice()
    var extra = (occupied || []).concat([active])
    for (var i = 0; i < extra.length; i++) {
        var n = extra[i]
        if (isUserWorkspace(n) && out.indexOf(n) < 0)
            out.push(n)
    }
    return out.sort(function (a, b) { return a - b })
}

function markOf(cls, title) {
    var seg = String(cls || "").split(".").pop()
    var c = (seg !== "" ? seg : String(title || "")).charAt(0)
    return c === "" ? "?" : c.toUpperCase()
}

// Tiles for the preview of workspace n: its windows, plus every pinned window (they follow the user everywhere).
function previewWindows(wins, n) {
    var out = []
    for (var i = 0; i < wins.length; i++) {
        var w = wins[i]
        var cls = w.cls || ""
        if (cls.indexOf(WIDGET_CLASS) === 0)
            continue
        if (!w.pinned && !(w.ws > 0 && w.ws === n))
            continue
        var t = {}
        for (var k in w)
            t[k] = w[k]
        t.movable = !w.pinned
        t.label = w.title || cls || "Window"
        t.mark = markOf(cls, w.title)
        out.push(t)
    }
    return out
}

function tileRect(win, screenW, screenH) {
    var x0 = Math.max(0, win.x), y0 = Math.max(0, win.y)
    var x1 = Math.min(screenW, win.x + win.w), y1 = Math.min(screenH, win.y + win.h)
    return {
        x: x0 / screenW,
        y: y0 / screenH,
        w: Math.max(0, x1 - x0) / screenW,
        h: Math.max(0, y1 - y0) / screenH
    }
}

// Which number is under the pointer (screen coordinates) while dragging a window that lives on `from`; 0 for none.
// `numbers` is what the pill shows now: a rectangle left behind by a number that went away must not stay a drop target.
function cellAt(px, py, rects, from, numbers) {
    for (var k in rects) {
        if (numbers && numbers.indexOf(Number(k)) < 0)
            continue
        var r = rects[k]
        if (px >= r.x && px < r.x + r.w && py >= r.y && py < r.y + r.h)
            return isTarget(Number(k), from) ? Number(k) : 0
    }
    return 0
}

// Undo only acts on the window it moved, still on the workspace it was moved to (an address can be reused after a close).
function canUndo(wins, info) {
    if (!info)
        return false
    for (var i = 0; i < wins.length; i++)
        if (wins[i].address === info.address && wins[i].ws === info.to)
            return true
    return false
}
