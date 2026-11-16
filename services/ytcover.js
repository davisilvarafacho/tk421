.pragma library

// Sharp covers for YouTube in the browser (services/Media.qml). Chromium-based browsers (Vivaldi) export only a
// 150 x 83 thumbnail they write to /tmp, and no page URL, over MPRIS. The video is found instead by its title in
// Vivaldi's History database (read-only, `immutable=1`, only the newest matching watch URL), and its own thumbnail
// is loaded from i.ytimg.com. Tested by tests/qml/tst_ytcover.qml.

// Only browser players hand over a temp-file thumbnail; real covers (Spotify) are left alone.
function needsLookup(artUrl, title) {
    return String(title) !== "" && /^file:\/\/\/tmp\/\./.test(String(artUrl))
}

// The SQL for sqlite3 (passed as one argv entry, never through a shell). Titles come from strangers: control
// characters are dropped and quotes doubled, so the title stays one string literal.
function sql(title) {
    var t = String(title).replace(/[\u0000-\u001f\u007f]/g, " ").replace(/'/g, "''")
    // YouTube prefixes the tab title with "(3) " while notifications are pending (most of the history), so the
    // title may start up to 8 characters in.
    return "SELECT url FROM urls WHERE (url LIKE 'https://www.youtube.com/watch?%'"
        + " OR url LIKE 'https://music.youtube.com/watch?%'"
        + " OR url LIKE 'https://www.youtube.com/shorts/%')"
        + " AND instr(title, '" + t + "') BETWEEN 1 AND 8"
        + " ORDER BY last_visit_time DESC LIMIT 1;"
}

// The 11-character video id of a watch URL, "" if there is none.
function videoId(url) {
    var m = /[?&]v=([A-Za-z0-9_-]{11})(?:[&#\s]|$)/.exec(String(url))
        || /\/shorts\/([A-Za-z0-9_-]{11})(?:[?&#\s]|$)/.exec(String(url))
    return m ? m[1] : ""
}

// Thumbnail URL by tier: 0 the 1280 px one, 1 the 480 px one (always exists), 2 none (give up, keep the browser's).
function thumb(id, tier) {
    if (id === "" || tier > 1)
        return ""
    return "https://i.ytimg.com/vi/" + id + "/" + (tier === 0 ? "maxresdefault" : "hqdefault") + ".jpg"
}
