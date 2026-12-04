pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Sizes, fonts, corner radii and spacing. Everything scales with the appearance settings.
Singleton {
    id: root

    readonly property real fontScale: Math.max(0.5, Config.appearance.fontScale)
    readonly property real roundScale: Math.max(0, Config.appearance.rounding)
    readonly property real spaceScale: Math.max(0.25, Config.appearance.spacing)

    readonly property list<string> uiFonts: ["Google Sans Flex", "Google Sans", "SF Pro Rounded", "Rubik", "Nunito", "Inter", "Roboto", "Noto Sans"]
    readonly property list<string> monoFonts: ["JetBrains Mono", "CaskaydiaCove Nerd Font", "Fira Code", "DejaVu Sans Mono"]
    readonly property var installedFonts: Qt.fontFamilies()

    readonly property string font: Config.appearance.fontFamily || pick(uiFonts, "sans-serif")
    readonly property string mono: Config.appearance.monoFamily || pick(monoFonts, "monospace")
    readonly property string iconFont: "Material Symbols Rounded"

    // Type scale
    readonly property real textXs: Math.round(11 * fontScale)
    readonly property real textSm: Math.round(12.5 * fontScale)
    readonly property real textMd: Math.round(14 * fontScale)
    readonly property real textLg: Math.round(16 * fontScale)
    readonly property real textXl: Math.round(20 * fontScale)
    readonly property real text2xl: Math.round(28 * fontScale)
    readonly property real text3xl: Math.round(44 * fontScale)

    // Corner radii
    readonly property real radiusXs: 6 * roundScale
    readonly property real radiusSm: 10 * roundScale
    readonly property real radiusMd: 16 * roundScale
    readonly property real radiusLg: 22 * roundScale
    readonly property real radiusXl: 30 * roundScale
    readonly property real radiusFull: 9999 * Math.min(1, roundScale)

    // Spacing
    readonly property real gapXs: Math.round(4 * spaceScale)
    readonly property real gapSm: Math.round(8 * spaceScale)
    readonly property real gapMd: Math.round(12 * spaceScale)
    // between a small icon and its label (buttons, menu rows, section titles): the icon's own
    // side padding already adds to it
    readonly property real iconGap: Math.round(2 * spaceScale)
    readonly property real chipGap: Math.round(4 * spaceScale) // bar chips: icon to value
    readonly property real clockGap: Math.round(8 * spaceScale) // bar clock: time to date
    readonly property real tileGap: Math.round(12 * spaceScale) // control-center tiles: icon to text
    readonly property real rowGap: Math.round(12 * spaceScale) // launcher results: icon to name
    // the same gap measured from the icon's visible edge (IconLabel), where the glyph's own
    // padding no longer counts
    readonly property real inkGap: Math.round(5 * spaceScale)
    // the same for an icon heading a label that isn't a button (section titles, menu rows)
    readonly property real labelGap: Math.round(5 * spaceScale)
    readonly property real gapLg: Math.round(16 * spaceScale)
    readonly property real gapXl: Math.round(24 * spaceScale)

    function pick(list: var, fallback: string): string {
        for (const f of list)
            if (installedFonts.indexOf(f) !== -1)
                return f;
        return fallback;
    }

    function clamp(v: real, lo: real, hi: real): real {
        return Math.max(lo, Math.min(hi, v));
    }
}
