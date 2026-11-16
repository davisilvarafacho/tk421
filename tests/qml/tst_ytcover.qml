import QtQuick
import QtTest

import "../../services/ytcover.js" as Yt

TestCase {
    name: "YtCover"

    function test_needsLookup() {
        verify(Yt.needsLookup("file:///tmp/..com.vivaldi.Vivaldi.6dKjoM", "la dolce vita"))
        verify(!Yt.needsLookup("https://i.scdn.co/image/ab67", "Visceral"))      // Spotify gives a real cover
        verify(!Yt.needsLookup("file:///tmp/..com.vivaldi.Vivaldi.6dKjoM", ""))
        verify(!Yt.needsLookup("", "x"))
    }

    function test_sql_escapes_quotes_and_strips_control_characters() {
        const q = Yt.sql("it's\na \"test\"")
        verify(q.indexOf("'it''s a \"test\"'") > 0)
        verify(q.indexOf("\n") < 0)
        verify(q.indexOf("youtube.com/watch") > 0)
        verify(q.indexOf("LIMIT 1") > 0)
    }

    function test_videoId() {
        compare(Yt.videoId("https://www.youtube.com/watch?v=Le1ekbRou14\n"), "Le1ekbRou14")
        compare(Yt.videoId("https://music.youtube.com/watch?list=RD&v=Le1ekbRou14&t=3"), "Le1ekbRou14")
        compare(Yt.videoId("https://www.youtube.com/watch?v=short"), "")
        compare(Yt.videoId(""), "")
        compare(Yt.videoId("https://www.youtube.com/shorts/Le1ekbRou14"), "Le1ekbRou14")
        verify(Yt.sql("Song").indexOf("BETWEEN 1 AND 8") > 0)
    }

    function test_thumb_tiers() {
        compare(Yt.thumb("Le1ekbRou14", 0), "https://i.ytimg.com/vi/Le1ekbRou14/maxresdefault.jpg")
        compare(Yt.thumb("Le1ekbRou14", 1), "https://i.ytimg.com/vi/Le1ekbRou14/hqdefault.jpg")
        compare(Yt.thumb("Le1ekbRou14", 2), "")
        compare(Yt.thumb("", 0), "")
    }
}
