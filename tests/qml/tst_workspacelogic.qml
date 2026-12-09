import QtQuick
import QtTest

import "../../workspaces/logic.js" as Logic

TestCase {
    name: "WorkspaceLogic"

    function win(over) {
        const w = { address: "0xa1", ws: 1, cls: "foot", title: "term", pinned: false, floating: false, x: 0, y: 0, w: 100, h: 100 }
        for (const k in over)
            w[k] = over[k]
        return w
    }

    function test_normalizeAddress_adds_0x_once() {
        compare(Logic.normalizeAddress("55d2"), "0x55d2")
        compare(Logic.normalizeAddress("0x55d2"), "0x55d2")
    }

    function test_moveCommand_silent_has_follow_false() {
        compare(Logic.moveCommand("55d2", 3, false),
                'hl.dsp.window.move({ window = "address:0x55d2", workspace = 3, follow = false })')
    }

    function test_moveCommand_following_omits_follow() {
        compare(Logic.moveCommand("0x55d2", 3, true),
                'hl.dsp.window.move({ window = "address:0x55d2", workspace = 3 })')
    }

    function test_isTarget_rejects_6_source_zero_and_11() {
        verify(Logic.isTarget(3, 1))
        verify(Logic.isTarget(10, 1))
        verify(!Logic.isTarget(6, 1))
        verify(!Logic.isTarget(3, 3))
        verify(!Logic.isTarget(0, 1))
        verify(!Logic.isTarget(11, 1))
        verify(!Logic.isTarget(-98, 1))
    }

    function test_numbers_always_has_1_to_4() {
        compare(Logic.numbers([], 1).join(","), "1,2,3,4")
    }

    function test_numbers_adds_occupied_and_active_but_never_6() {
        compare(Logic.numbers([10, 9, 6, 2], 5).join(","), "1,2,3,4,5,9,10")
        compare(Logic.numbers([], 6).join(","), "1,2,3,4")
    }

    function test_previewWindows_filters_by_workspace_and_widget_class() {
        const out = Logic.previewWindows([
            win({ address: "0x1", ws: 2 }),
            win({ address: "0x2", ws: 3 }),
            win({ address: "0x3", ws: 2, cls: "com.tk421.widget.btop" })
        ], 2)
        compare(out.length, 1)
        compare(out[0].address, "0x1")
        verify(out[0].movable)
    }

    function test_previewWindows_pinned_on_every_workspace_not_movable() {
        const pip = win({ address: "0x9", ws: 1, pinned: true, floating: true, title: "Picture in picture" })
        const out = Logic.previewWindows([pip], 4)
        compare(out.length, 1)
        verify(!out[0].movable)
    }

    function test_previewWindows_empty_title_falls_back_to_class_then_Window() {
        const out = Logic.previewWindows([
            win({ address: "0x1", title: "", cls: "kitty" }),
            win({ address: "0x2", title: "", cls: "" })
        ], 1)
        compare(out[0].label, "kitty")
        compare(out[0].mark, "K")
        compare(out[1].label, "Window")
        compare(out[1].mark, "?")
    }

    function test_previewWindows_ignores_special_workspace() {
        compare(Logic.previewWindows([win({ ws: -98 })], 1).length, 0)
        compare(Logic.previewWindows([win({ ws: 0 })], 1).length, 0)
    }

    function test_tileRect_clamps_to_the_screen() {
        const r = Logic.tileRect({ x: -100, y: 500, w: 3000, h: 1000 }, 2560, 1080)
        compare(r.x, 0)
        compare(r.w, 1)
        compare(r.y, 500 / 1080)
        compare(r.h, 580 / 1080)
    }

    // Final review: a number that left the pill must not keep a drop target behind (5 emptied, 7 slid into its slot).
    function test_cellAt_ignores_rects_of_numbers_no_longer_in_the_pill() {
        const rects = { "5": { x: 400, y: 8, w: 28, h: 22 }, "7": { x: 400, y: 8, w: 28, h: 22 } }
        compare(Logic.cellAt(410, 15, rects, 1, [1, 2, 3, 4, 7]), 7)
        compare(Logic.cellAt(410, 15, { "5": rects["5"] }, 1, [1, 2, 3, 4, 7]), 0)
    }

    // Final review: Undo must only act on the window it moved, still sitting where it was moved to.
    function test_canUndo_needs_the_window_to_still_be_on_the_target() {
        const info = { address: "0xa1", from: 2, to: 4 }
        verify(Logic.canUndo([{ address: "0xa1", ws: 4 }], info))
        verify(!Logic.canUndo([{ address: "0xa1", ws: 3 }], info))     // the user moved it again
        verify(!Logic.canUndo([{ address: "0xb2", ws: 4 }], info))     // closed; the address may be reused
        verify(!Logic.canUndo([], null))
    }

    // Clicking a number goes to that workspace (the same call as the SUPER+1..9 binds in hypr/hyprland.lua).
    function test_focusCommand_names_the_workspace() {
        compare(Logic.focusCommand(3), "hl.dsp.focus({ workspace = 3 })")
        compare(Logic.focusCommand(10), "hl.dsp.focus({ workspace = 10 })")
    }

    function test_focusCommand_refuses_workspaces_the_pill_never_offers() {
        compare(Logic.focusCommand(6), "")
        compare(Logic.focusCommand(0), "")
        compare(Logic.focusCommand(-98), "")
        compare(Logic.focusCommand(11), "")
    }

    function test_cellAt_hits_a_target_and_misses_source_and_gaps() {
        const rects = { "1": { x: 262, y: 8, w: 28, h: 22 }, "2": { x: 290, y: 8, w: 28, h: 22 } }
        compare(Logic.cellAt(300, 15, rects, 1), 2)
        compare(Logic.cellAt(270, 15, rects, 1), 0)      // over the source number
        compare(Logic.cellAt(500, 15, rects, 1), 0)      // over nothing
    }
}
