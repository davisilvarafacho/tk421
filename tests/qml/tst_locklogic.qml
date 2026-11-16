import QtQuick
import QtTest

import "../../lock/logic.js" as Logic

TestCase {
    name: "LockLogic"

    function test_layout_1080() {
        const l = Logic.layout(1080)
        compare(l.cardH, 756)
        compare(l.cardW, 1344)
        compare(l.rootH, 724)
        compare(l.centerScale, 0.75)
        compare(l.centerWidth, 450)
        compare(l.sideWidth, 391)          // Caelestia's own reference width at 1080 p
        compare(l.tall, false)
    }

    function test_layout_1440() {
        const l = Logic.layout(1440)
        compare(l.centerScale, 1)
        compare(l.centerWidth, 600)
        compare(l.tall, true)
    }

    function test_shape_paths() {
        const sq = Logic.shape("Square", 100, 100)
        verify(sq.startsWith("M"))
        verify(sq.endsWith("Z"))
        compare((sq.match(/Q/g) || []).length, 4)
        compare((Logic.shape("Hexagon", 10, 10).match(/Q/g) || []).length, 6)
        verify(Logic.shape("Circle", 10, 10).indexOf("C") > 0)
        compare(Logic.shape("nope", 10, 10), Logic.shape("Circle", 10, 10))
        // every char shape has a path
        for (const n of Logic.CHAR_SHAPES)
            verify(Logic.shape(n, 18, 18).length > 20, n)
    }

    function test_shuffled_keeps_items() {
        let seed = 0.3
        const s = Logic.shuffled(Logic.CHAR_SHAPES, () => { seed = (seed * 9301 + 0.49297) % 1; return seed })
        compare(s.length, Logic.CHAR_SHAPES.length)
        compare(s.slice().sort().join(), Logic.CHAR_SHAPES.slice().sort().join())
    }

    function test_outlinePoint_hexagon() {
        const p = Logic.outlinePoint("Hexagon", -45, 100)
        verify(p.x > 50 && p.y < 50)                 // up-right of the centre
        const r = Math.hypot(p.x - 50, p.y - 50)
        verify(r > 40 && r <= 50, r)
    }

    function test_osName() {
        compare(Logic.osName('NAME="Arch Linux"\nPRETTY_NAME="Arch Linux"\nID=arch\n'), "Arch Linux")
        compare(Logic.osName("NAME=Foo\n"), "Foo")
        compare(Logic.osName(""), "Linux")
    }

    function test_uptimeShort() {
        compare(Logic.uptimeShort(3 * 3600 + 12 * 60 + 5), "3h 12m")
        compare(Logic.uptimeShort(2 * 86400 + 4 * 3600), "2d 4h")
        compare(Logic.uptimeShort(7 * 60), "7m")
        compare(Logic.uptimeShort("x"), "0m")
    }

    function test_capsLock() {
        compare(Logic.capsLock('{"keyboards":[{"name":"a","main":false,"capsLock":true},{"name":"b","main":true,"capsLock":false}]}'), false)
        compare(Logic.capsLock('{"keyboards":[{"name":"b","main":true,"capsLock":true}]}'), true)
        compare(Logic.capsLock('{"keyboards":[{"name":"a","capsLock":true}]}'), true)
        compare(Logic.capsLock("not json"), false)
    }

    function test_stateLine() {
        compare(Logic.stateLine({ messageIsError: true, message: "Authentication failed. Try again." }, true).error, true)
        compare(Logic.stateLine({ messageIsError: false, message: "Verifying…" }, true).text, "Caps lock is on")
        compare(Logic.stateLine({ messageIsError: false, message: "" }, false).text, "")
    }

    function test_cavaState() {
        compare(Logic.cavaState(false, false), "Silent")
        compare(Logic.cavaState(true, true), "Listening")
        compare(Logic.cavaState(true, false), "Paused")
    }

    function test_speaker_geometry() {
        const s = Logic.speaker(100, 120, 1)
        compare(s.top.length, 4)
        compare(s.woofer.length, 3)
        verify(Math.abs(s.ground[0] - 100) < 0.01)
        verify(Math.abs(s.ground[1] - 120) < 0.01)
        verify(s.top[0][1] < s.ground[1])           // the cabinet stands above its footprint
    }
}
