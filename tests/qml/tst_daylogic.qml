import QtQuick
import QtTest

import "../../island/daylogic.js" as D

TestCase {
    name: "DayLogic"

    function ev(time, minutes) {
        return { allday: false, time: time, minutes: minutes, title: time }
    }

    function test_minutesOf() {
        compare(D.minutesOf("09:30"), 570)
        compare(D.minutesOf("00:00"), 0)
        compare(D.minutesOf("All day"), -1)
    }

    function test_layout_skips_all_day_and_keeps_list_index() {
        const list = [{ allday: true, time: "All day", title: "Holiday" }, ev("09:00", 30)]
        const got = D.layout(list)
        compare(got.length, 1)
        compare(got[0].index, 1)
        compare(got[0].start, 540)
        compare(got[0].end, 570)
        compare(got[0].lane, 0)
        compare(got[0].lanes, 1)
    }

    function test_layout_short_or_missing_duration_still_takes_room() {
        // An event without an end (or an old cache without `minutes`) is drawn as half an hour.
        const got = D.layout([ev("09:00", 0), { allday: false, time: "09:10", title: "old" }])
        compare(got[0].end, 570)
        compare(got[1].end, 580)
        compare(got[1].lane, 1)      // they overlap
    }

    function test_layout_overlaps_share_lanes() {
        const got = D.layout([ev("15:00", 45), ev("15:30", 60), ev("17:00", 30)])
        compare([got[0].lane, got[1].lane, got[2].lane], [0, 1, 0])
        compare([got[0].lanes, got[1].lanes, got[2].lanes], [2, 2, 1])
    }

    function test_layout_reuses_a_free_lane() {
        const got = D.layout([ev("09:00", 120), ev("09:30", 30), ev("10:00", 30)])
        compare([got[0].lane, got[1].lane, got[2].lane], [0, 1, 1])
    }

    function test_nextIndex() {
        const l = D.layout([ev("08:00", 30), ev("10:00", 30), ev("12:00", 30)])
        compare(D.nextIndex(l, 9 * 60), 1)
        compare(D.nextIndex(l, 10 * 60), 2)      // starting right now is no longer "next"
        compare(D.nextIndex(l, 13 * 60), -1)
    }

    function test_left() {
        const list = [{ allday: true, time: "All day" }, ev("08:00", 30), ev("10:00", 30)]
        compare(D.left(list, 9 * 60), 1)
        compare(D.left(list, 7 * 60), 2)
    }

    function test_until() {
        compare(D.until(5), "in 5 min")
        compare(D.until(60), "in 1 h")
        compare(D.until(135), "in 2 h 15 min")
    }

    function test_firstHour() {
        compare(D.firstHour([]), 6)
        compare(D.firstHour(D.layout([ev("05:30", 30)])), 5)
        compare(D.firstHour(D.layout([ev("09:00", 30)])), 6)
    }

    function test_anchor() {
        compare(D.anchor(true, 14 * 60, []), 13 * 60)
        compare(D.anchor(false, 0, D.layout([ev("10:00", 30)])), 9 * 60 + 30)
        compare(D.anchor(false, 0, []), 8 * 60)
    }
}
