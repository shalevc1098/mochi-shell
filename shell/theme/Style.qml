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
    readonly property real textXs: Math.round(Config.appearance.text.xs * fontScale)
    readonly property real textSm: Math.round(Config.appearance.text.sm * fontScale)
    readonly property real textMd: Math.round(Config.appearance.text.md * fontScale)
    readonly property real textLg: Math.round(Config.appearance.text.lg * fontScale)
    readonly property real textXl: Math.round(Config.appearance.text.xl * fontScale)
    readonly property real text2xl: Math.round(Config.appearance.text.xxl * fontScale)
    readonly property real text3xl: Math.round(Config.appearance.text.huge * fontScale)

    // Corner radii
    readonly property real radiusXs: Config.appearance.corners.xs * roundScale
    readonly property real radiusSm: Config.appearance.corners.sm * roundScale
    readonly property real radiusMd: Config.appearance.corners.md * roundScale
    readonly property real radiusLg: Config.appearance.corners.lg * roundScale
    readonly property real radiusXl: Config.appearance.corners.xl * roundScale
    readonly property real radiusFull: 9999 * Math.min(1, roundScale)

    // Spacing
    readonly property real gapXs: Math.round(Config.appearance.gaps.xs * spaceScale)
    readonly property real gapSm: Math.round(Config.appearance.gaps.sm * spaceScale)
    readonly property real gapMd: Math.round(Config.appearance.gaps.md * spaceScale)
    // between a small icon and its label (buttons, menu rows, section titles): the icon's own
    // side padding already adds to it
    readonly property real iconGap: Math.round(Config.appearance.gaps.appIcon * spaceScale)
    readonly property real chipGap: Math.round(Config.bar.iconGap * spaceScale) // bar chips: icon to value
    readonly property real clockGap: Math.round(Config.bar.clockGap * spaceScale) // bar clock: time to date
    readonly property real tileGap: Math.round(Config.appearance.gaps.tileIcon * spaceScale) // control-center tiles: icon to text
    readonly property real rowGap: Math.round(Config.appearance.gaps.launcherIcon * spaceScale) // launcher results: icon to name
    // the same gap measured from the icon's visible edge (IconLabel), where the glyph's own
    // padding no longer counts
    readonly property real inkGap: Math.round(Config.appearance.gaps.buttonIcon * spaceScale)
    // the same for an icon heading a label that isn't a button (section titles, menu rows)
    readonly property real labelGap: Math.round(Config.appearance.gaps.titleIcon * spaceScale)
    readonly property real gapLg: Math.round(Config.appearance.gaps.lg * spaceScale)
    readonly property real gapXl: Math.round(Config.appearance.gaps.xl * spaceScale)

    // a gap or padding from the settings, scaled like the spacing above
    function space(px: real): real {
        return Math.round(px * spaceScale);
    }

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
