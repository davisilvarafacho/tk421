pragma Singleton
import QtQuick
import QtCore

QtObject {
    id: root

    property alias whiteMode: preferences.whiteMode
    readonly property Settings preferencesStore: Settings {
        id: preferences
        location: StandardPaths.writableLocation(StandardPaths.GenericStateLocation) + "/tk421-shell/theme.ini"
        property bool whiteMode: false
    }

    // One clock keeps panel fills, edges and labels in step, including when a toggle is reversed.
    property real whiteAmount: whiteMode ? 1 : 0
    property bool ready: false
    Component.onCompleted: ready = true

    Behavior on whiteAmount {
        enabled: root.ready && Qt.styleHints.accessibility.motionPreference !== Qt.ReducedMotion
        NumberAnimation { duration: 260; easing.type: Easing.InOutCubic }
    }

    function blend(dark: color, light: color): color {
        const t = whiteAmount
        return Qt.rgba(dark.r + (light.r - dark.r) * t,
                       dark.g + (light.g - dark.g) * t,
                       dark.b + (light.b - dark.b) * t,
                       dark.a + (light.a - dark.a) * t)
    }

    // Map neutral details between graphite and the cool grey of Imperial armour.
    function tone(dark: color): color {
        const t = 1 - dark.hslLightness
        return blend(dark, Qt.rgba((26 + 183 * t) / 255, (33 + 182 * t) / 255,
                                   (40 + 180 * t) / 255, dark.a))
    }

    readonly property color background: root.tone("#CC111418")
    readonly property color border: root.tone("#39414D")
    readonly property color text: root.tone("#E8E6E3")
    readonly property color muted: root.tone("#858B95")
    readonly property string fontFamily: "Geist"
    // The shell process may predate the font install (Qt reads the font list at start): FontLoader registers the file at runtime.
    readonly property FontLoader symbolsLoader: FontLoader { source: "file:///usr/share/fonts/TTF/MaterialSymbolsSharp%5BFILL,GRAD,opsz,wght%5D.ttf" }
    readonly property string symbolsFont: symbolsLoader.status === FontLoader.Ready ? symbolsLoader.font.family : "Material Symbols Sharp"
    readonly property var iconSize: ({ bar: 16, panel: 16, hero: 24 })
    readonly property string displayFont: "Orbitron"
    readonly property string monoFont: "Monaspace Neon"

    readonly property string wallpaper: "/home/tk421/Projects/tk421/theme-engine/collections/star-wars/imperial-destroyer/wallpaper.png"

    // Imperial Destroyer profile (tk421/TK421.md, section 24). Used by the lock screen.
    readonly property QtObject imperial: QtObject {
        readonly property color icon: root.blend("#B5BAC3", "#42505C")
        readonly property color iconDim: root.blend("#6D727B", "#56616B")
        readonly property color steel: root.tone("#B9B6B2")
        readonly property color bright: root.tone("#F2F0ED")
        readonly property color foreground: root.tone("white")
        readonly property color track: root.tone("#1F1F25")
        readonly property color bg: root.tone("#050505")
        readonly property color surface: root.tone("#0C0B0D")
        readonly property color ink: root.tone("#000000")
        readonly property color hairline: root.tone(Qt.rgba(1, 1, 1, 0.09))   // their 1 px edge (the grey border haloed on bright wallpapers)
        readonly property color surfaceAlt: root.tone("#1A1A21")
        readonly property color text: root.tone("#E8E6E3")
        readonly property color muted: root.blend("#8E8B88", "#495561")
        readonly property color faint: root.blend("#75737A", "#515E69")     // third text level on ink (4.5:1, AA for small text): older lines, times, labels
        readonly property color rowHover: root.tone("#0D0D10")  // hover fill of a list row on ink (comms log, power)
        readonly property color accent: root.blend("#506A9B", "#435C74")
        readonly property color accentDim: root.blend("#29384F", "#B1BEC9")
        readonly property color danger: root.blend("#A14D55", "#AC6267")
        readonly property color dangerText: root.blend("#D9808A", "#853840")
        readonly property color border: root.tone("#3F3E44")
    }
}
