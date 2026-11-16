.pragma library

// Pure helpers of the island's calendar view (island/DayPane.qml): places the selected day's timed events on the
// hour ruler. Tested by tests/qml/tst_daylogic.qml.

// "HH:MM" -> minutes since midnight; -1 for anything else ("All day").
function minutesOf(time) {
    var m = /^(\d{1,2}):(\d{2})$/.exec(String(time))
    return m ? parseInt(m[1], 10) * 60 + parseInt(m[2], 10) : -1
}

// Timed events of a day (sorted by start, as Agenda.eventsOn returns them) with their ruler lane. An event without
// a duration (no DTEND, or an old cache without `minutes`) takes half an hour, so it never collapses to a line.
// Returns [{ index (into list), start, end, lane, lanes }]; `lanes` is the widest overlap the event is part of.
function layout(list) {
    var out = []
    var ends = []
    for (var i = 0; i < list.length; i++) {
        var e = list[i]
        if (e.allday)
            continue
        var start = minutesOf(e.time)
        if (start < 0)
            continue
        var end = start + Math.max(30, Number(e.minutes) || 0)
        var lane = -1
        for (var k = 0; k < ends.length; k++) {
            if (ends[k] <= start) {
                lane = k
                break
            }
        }
        if (lane < 0) {
            lane = ends.length
            ends.push(end)
        } else {
            ends[lane] = end
        }
        out.push({ index: i, start: start, end: end, lane: lane, lanes: 1 })
    }
    for (var a = 0; a < out.length; a++) {
        var widest = 0
        for (var b = 0; b < out.length; b++) {
            if (out[b].start < out[a].end && out[b].end > out[a].start)
                widest = Math.max(widest, out[b].lane)
        }
        out[a].lanes = widest + 1
    }
    return out
}

// Index into `placed` of the first event that has not started yet, -1 if none.
function nextIndex(placed, now) {
    for (var i = 0; i < placed.length; i++) {
        if (placed[i].start > now)
            return i
    }
    return -1
}

// How many timed events of `list` are still ahead of `now`.
function left(list, now) {
    var n = 0
    for (var i = 0; i < list.length; i++) {
        if (!list[i].allday && minutesOf(list[i].time) > now)
            n++
    }
    return n
}

function until(m) {
    if (m < 60)
        return "in " + m + " min"
    return "in " + Math.floor(m / 60) + " h" + (m % 60 > 0 ? " " + (m % 60) + " min" : "")
}

// The ruler starts at 06:00, or earlier when an event does.
function firstHour(placed) {
    var h = 6
    for (var i = 0; i < placed.length; i++)
        h = Math.min(h, Math.floor(placed[i].start / 60))
    return h
}

// Minute the ruler scrolls to: an hour before now on today, half an hour before the first event otherwise, 08:00
// on an empty day.
function anchor(isToday, now, placed) {
    if (isToday)
        return now - 60
    if (placed.length > 0)
        return placed[0].start - 30
    return 8 * 60
}
