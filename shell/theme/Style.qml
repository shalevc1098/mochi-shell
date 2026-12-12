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

    // mochi's own font, Google Sans Flex (SIL Open Font License, its license beside it): it comes
    // with mochi and is loaded into it alone, so the shell looks the same wherever it runs (and on
    // the login screen, which sees only the system's fonts). A file per weight: Qt draws a
    // variable font loaded this way in its regular weight only (scripts/gen-fonts.py cuts them).
    readonly property Instantiator ownFont: Instantiator {
        model: [100, 200, 300, 400, 500, 600, 700, 800, 900]

        delegate: FontLoader {
            required property int modelData

            source: Qt.resolvedUrl(`../assets/fonts/GoogleSansFlex-${modelData}.ttf`)
        }
    }
    // what Google Sans Flex lacks (symbols in window titles) comes from Noto Sans Symbols 2, which
    // assets/fonts/fonts.conf puts right after it
    readonly property FontLoader symbolsFont: FontLoader {
        source: Qt.resolvedUrl("../assets/fonts/NotoSansSymbols2-Regular.otf")
    }
    readonly property string font: Config.appearance.fontFamily || (ownFont.count > 3 && ownFont.objectAt(3).status === FontLoader.Ready ? ownFont.objectAt(3).name : pick(uiFonts, "sans-serif"))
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

    // Where a "1"'s stem sits, by "family|weight", as shares of the font size: `stem` from where
    // the glyph starts (its pen position), `off` right of the middle of its ink. The eye follows
    // the stem, so MText's optical centering centers a "1" on it; flags differ too much for one
    // nudge (SF Pro Rounded's is long, Google Sans Flex's short, and Nunito's 1 stands on a foot,
    // its stem already in the middle). Read from the glyph itself, drawn once off screen by a
    // probe in the window that asked.
    property var oneStems: ({})
    property var oneProbing: ({})

    function measureOne(family: string, weight: int, host: Item): void {
        const key = `${family}|${weight}`;
        if (key in oneStems || oneProbing[key])
            return;
        oneProbing[key] = true;
        oneProbe.createObject(host, {
            family: family,
            weight: weight,
            key: key
        });
    }

    readonly property Component oneProbe: Component {
        Canvas {
            required property string family
            required property int weight
            required property string key
            readonly property int px: 64
            property bool done: false

            width: 140
            height: 140
            renderTarget: Canvas.Image
            renderStrategy: Canvas.Immediate
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.fillStyle = "#000";
                // a 10 px bar: the pixels it covers give the drawing's scale (it draws at the
                // screen's, and hands back only the top left of that)
                ctx.fillRect(0, 0, 10, 2);
                ctx.font = `${weight} ${px}px "${family}"`;
                ctx.fillText("1", 10, 90);
                const im = ctx.getImageData(0, 0, width, height);
                ctx.reset(); // nothing of it ever shows
                const w = im.width;
                const at = (x, y) => im.data[(y * w + x) * 4 + 3];
                let scale = 0;
                while (scale < w && at(scale, 0) > 128)
                    scale++;
                scale /= 10;
                const cols = new Array(w).fill(0);
                for (let y = Math.ceil(4 * scale); y < im.height; y++)
                    for (let x = 0; x < w; x++)
                        cols[x] += at(x, y);
                const top = Math.max(...cols);
                const ink = cols.map((c, x) => c > 255 ? x : -1).filter(x => x >= 0);
                // the stem: the columns inked nearly top to bottom (a flag or a foot covers less)
                const stem = cols.map((c, x) => c >= top * 0.6 ? x : -1).filter(x => x >= 0);
                const mid = ink.length > 0 ? (stem[0] + stem[stem.length - 1] + 1) / 2 / scale : 0;
                const v = ink.length > 0 && scale > 0 ? {
                    stem: (mid - 10) / px,
                    off: ((stem[0] + stem[stem.length - 1]) - (ink[0] + ink[ink.length - 1])) / 2 / (px * scale)
                } : null;
                const all = Object.assign({}, root.oneStems);
                all[key] = v;
                root.oneStems = all;
                done = true;
                destroy();
            }
            // its text went away before it was drawn: let the next one ask again
            Component.onDestruction: if (!done)
                delete root.oneProbing[key]
        }
    }
}
