.pragma library

// Pure helpers of the lock screen (lock/LockSurface.qml and its cards). Prototype:
// prototypes/lock-caelestia/tk421.html (the Caelestia lock layout in the TK-421 language).
// Tested by tests/qml/tst_locklogic.qml.

// ---- Layout (Caelestia LockTokens: the card is 0.7 x screen height at 16:9, a 600 px centre column x centerScale)

function layout(screenHeight) {
    var cardH = screenHeight * 0.7
    var cardW = cardH * 16 / 9
    var rootW = cardW - 32
    var rootH = cardH - 32
    var cs = Math.min(1, screenHeight / 1440)
    var cw = 600 * cs
    return {
        cardW: Math.round(cardW), cardH: Math.round(cardH),
        rootW: Math.round(rootW), rootH: Math.round(rootH),
        centerScale: cs, centerWidth: Math.round(cw),
        sideWidth: Math.round((rootW - cw - 80) / 2),
        tall: rootH >= 975
    }
}

// ---- Shapes: SVG path data in a w x h box (for PathSvg and Context2D.path)

function fmt(n) {
    return (Math.round(n * 100) / 100).toString()
}

// A polygon (points in 0..1) with each corner cut by a quadratic curve of radius r (fraction of the box, or a list).
function roundedPoly(pts, r, w, h) {
    var n = pts.length
    var d = ""
    for (var i = 0; i < n; i++) {
        var V = pts[i], P = pts[(i - 1 + n) % n], N = pts[(i + 1) % n]
        var rr = Array.isArray(r) ? r[i] : r
        var dp = Math.sqrt((P[0] - V[0]) * (P[0] - V[0]) + (P[1] - V[1]) * (P[1] - V[1]))
        var dn = Math.sqrt((N[0] - V[0]) * (N[0] - V[0]) + (N[1] - V[1]) * (N[1] - V[1]))
        var tp = Math.min(rr, dp / 2) / dp, tn = Math.min(rr, dn / 2) / dn
        var ax = V[0] + (P[0] - V[0]) * tp, ay = V[1] + (P[1] - V[1]) * tp
        var bx = V[0] + (N[0] - V[0]) * tn, by = V[1] + (N[1] - V[1]) * tn
        d += (i ? "L" : "M") + fmt(ax * w) + "," + fmt(ay * h)
            + "Q" + fmt(V[0] * w) + "," + fmt(V[1] * h) + " " + fmt(bx * w) + "," + fmt(by * h)
    }
    return d + "Z"
}

function regular(n, rotDeg, radius) {
    var out = []
    var rot = rotDeg === undefined ? -90 : rotDeg
    var rad = radius === undefined ? 0.5 : radius
    for (var i = 0; i < n; i++) {
        var a = (rot + i * 360 / n) * Math.PI / 180
        out.push([0.5 + rad * Math.cos(a), 0.5 + rad * Math.sin(a)])
    }
    return out
}

// A circle as four cubic curves (no arc command).
function circle(w, h) {
    var k = 0.5523, rx = w / 2, ry = h / 2
    return "M" + fmt(rx) + ",0"
        + "C" + fmt(rx + k * rx) + ",0 " + fmt(w) + "," + fmt(ry - k * ry) + " " + fmt(w) + "," + fmt(ry)
        + "C" + fmt(w) + "," + fmt(ry + k * ry) + " " + fmt(rx + k * rx) + "," + fmt(h) + " " + fmt(rx) + "," + fmt(h)
        + "C" + fmt(rx - k * rx) + "," + fmt(h) + " 0," + fmt(ry + k * ry) + " 0," + fmt(ry)
        + "C0," + fmt(ry - k * ry) + " " + fmt(rx - k * rx) + ",0 " + fmt(rx) + ",0Z"
}

var POLYS = {
    Square: function () { return [[[0.08, 0.08], [0.92, 0.08], [0.92, 0.92], [0.08, 0.92]], 0.1] },
    Diamond: function () { return [[[0.5, 0], [0.96, 0.5], [0.5, 1], [0.04, 0.5]], 0.06] },
    Triangle: function () { return [[[0.5, 0.06], [0.98, 0.9], [0.02, 0.9]], 0.06] },
    Hexagon: function () { return [regular(6, -90), 0.06] },
    HexFlat: function () { return [regular(6, 0), 0.06] },
    Octagon: function () { return [regular(8, -67.5), 0.05] },
    Pentagon: function () { return [regular(5).map(function (p) { return [p[0], p[1] + 0.05] }), 0.06] },
    Chevron: function () { return [[[0.5, 0.04], [0.96, 0.92], [0.5, 0.7], [0.04, 0.92]], 0.06] },
    Arrow: function () { return [[[0.5, 0.04], [0.96, 0.92], [0.5, 0.74], [0.04, 0.92]], 0.1] },
    Bar: function () { return [[[0.3, 0.02], [0.7, 0.02], [0.7, 0.98], [0.3, 0.98]], 0.06] },
    Plate: function () { return [[[0.06, 0.18], [0.94, 0.18], [0.94, 0.82], [0.06, 0.82]], 0.08] },
    RoundSquare: function () { return [[[0, 0], [1, 0], [1, 1], [0, 1]], 0.22] },
    // The avatar plate: Caelestia's clamshell outline sharpened into a flat hexagon, in a box 1 x 0.682.
    Plaque: function () {
        var pts = [[0.171, 0.841], [-0.02, 0.5], [0.171, 0.159], [0.828, 0.159], [1.02, 0.5], [0.828, 0.841]]
        return [pts.map(function (p) { return [(p[0] + 0.02) / 1.04, (p[1] - 0.159) / 0.682] }), 0.05]
    }
}

// The shapes a typed character can take before it settles into a dot.
var CHAR_SHAPES = ["Square", "Diamond", "Triangle", "Hexagon", "HexFlat", "Octagon", "Pentagon", "Chevron", "Bar", "Plate"]

function shape(name, w, h) {
    if (name === "Circle" || !POLYS.hasOwnProperty(name))
        return circle(w, h)
    var spec = POLYS[name]()
    return roundedPoly(spec[0], spec[1], w, h)
}

// Fisher-Yates over a copy; `rand` is injectable for tests.
function shuffled(list, rand) {
    var r = rand || Math.random
    var s = list.slice()
    for (var i = s.length - 1; i > 0; i--) {
        var j = Math.floor(r() * (i + 1))
        var t = s[i]; s[i] = s[j]; s[j] = t
    }
    return s
}

// The point of a polygon's outline in direction `deg` from the box centre (screen angles: -45 is up-right),
// sampled along the unrounded edges. Used to hang the CPU temperature badge on the hexagon.
function outlinePoint(name, deg, size) {
    var pts = POLYS[name] ? POLYS[name]()[0] : regular(48)
    var a = deg * Math.PI / 180
    var dx = Math.cos(a), dy = Math.sin(a)
    var best = null
    for (var i = 0; i < pts.length; i++) {
        var p = pts[i], q = pts[(i + 1) % pts.length]
        // ray (0.5,0.5) + t (dx,dy) against segment p + u (q - p)
        var ex = q[0] - p[0], ey = q[1] - p[1]
        var den = dx * ey - dy * ex
        if (Math.abs(den) < 1e-9)
            continue
        var px = p[0] - 0.5, py = p[1] - 0.5
        var t = (px * ey - py * ex) / den
        var u = (px * dy - py * dx) / den
        if (t > 0 && u >= 0 && u <= 1 && (best === null || t < best))
            best = t
    }
    var tt = best === null ? 0.5 : best
    return { x: (0.5 + dx * tt) * size, y: (0.5 + dy * tt) * size }
}

// ---- Text and system parsing

// PRETTY_NAME (or NAME) from /etc/os-release, quotes removed.
function osName(text) {
    var lines = String(text || "").split("\n")
    var name = ""
    for (var i = 0; i < lines.length; i++) {
        var m = lines[i].match(/^(PRETTY_NAME|NAME)=(.*)$/)
        if (!m)
            continue
        var v = m[2].trim().replace(/^["']|["']$/g, "")
        if (m[1] === "PRETTY_NAME")
            return v
        if (name === "")
            name = v
    }
    return name || "Linux"
}

// "3h 12m", "2d 4h", "7m" from /proc/uptime seconds.
function uptimeShort(seconds) {
    var m = Math.max(0, Math.floor(Number(seconds) / 60) || 0)
    var d = Math.floor(m / 1440), h = Math.floor((m % 1440) / 60), mm = m % 60
    if (d > 0)
        return d + "d " + h + "h"
    if (h > 0)
        return h + "h " + mm + "m"
    return mm + "m"
}

// Caps lock from `hyprctl devices -j`: the main keyboard, or any keyboard when none is marked main.
function capsLock(json) {
    var data
    try {
        data = JSON.parse(json)
    } catch (e) {
        return false
    }
    var kbs = (data && data.keyboards) || []
    var main = kbs.filter(function (k) { return k.main })
    var pool = main.length > 0 ? main : kbs
    return pool.some(function (k) { return k.capsLock === true })
}

// The state line under the password field: an error wins over the caps lock note.
function stateLine(session, caps) {
    if (session && session.messageIsError && session.message !== "")
        return { text: session.message, error: true }
    if (caps)
        return { text: "Caps lock is on", error: false }
    return { text: "", error: false }
}

// The cava card's header state.
function cavaState(present, playing) {
    return !present ? "Silent" : playing ? "Listening" : "Paused"
}

// ---- Isometric speakers (the cava card's "Silent" scene), Isoflow style

// Faces and parts of one cabinet whose footprint centre sits at (cx, foot), scaled by k.
// Every polygon is a list of [x, y] screen points.
function speaker(cx, foot, k) {
    var C = Math.cos(Math.PI / 6), S = Math.sin(Math.PI / 6)
    var W = 34 * k, D = 30 * k, H = 78 * k
    var ox = cx - (W - D) / 2 * C, oy = foot - (W + D) / 2 * S
    function P(x, y, z) { return [ox + (x - y) * C, oy + (x + y) * S - z] }
    function ring(cxx, cz, r) {
        var out = []
        for (var i = 0; i < 40; i++) {
            var t = i / 40 * Math.PI * 2
            out.push(P(cxx + r * Math.cos(t), D, cz + r * Math.sin(t)))
        }
        return out
    }
    var wz = H * 0.33, wr = W * 0.36, tz = H * 0.74, tr = W * 0.17
    return {
        ground: P(W / 2, D / 2, 0),
        shadow: [P(W, 0, 0), P(W, D, 0), P(W + 30 * k, D + 4 * k, 0), P(W + 30 * k, -4 * k, 0)],
        top: [P(0, 0, H), P(W, 0, H), P(W, D, H), P(0, D, H)],
        left: [P(0, D, H), P(W, D, H), P(W, D, 0), P(0, D, 0)],
        right: [P(W, 0, H), P(W, D, H), P(W, D, 0), P(W, 0, 0)],
        woofer: [ring(W / 2, wz, wr), ring(W / 2, wz, wr * 0.78), ring(W / 2, wz, wr * 0.32)],
        tweeter: [ring(W / 2, tz, tr), ring(W / 2, tz, tr * 0.58)],
        led: P(W * 0.82, D, H * 0.08)
    }
}
