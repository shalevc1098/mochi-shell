import QtQuick
import qs.theme

Text {
    id: root

    // Center by the glyphs' real bounds instead of the font's line box (digits in most fonts
    // sit above the middle of the line). Use for short labels centered in pills and badges.
    property bool optical: false
    // color changes fade; off for text that's reused for something else (the calendar's rolling
    // week rows take on the next row's days: a fade there flickered between the two rows' colors)
    property bool fades: true

    // Big text (clock digits...) is drawn from the glyphs' real outlines: Qt's default renderer
    // scales a small pre-made glyph, which leaves ragged edges and turns hairline details (the
    // sharp tip inside a 9) into gray smears at these sizes. A same-color outline thickens the
    // glyphs by a hair, which closes slivers thinner than a pixel (they'd show as a stray dot).
    // Not for text colored word by word (the outline takes the base color).
    readonly property bool big: font.pixelSize >= 40
    renderType: big ? Text.CurveRendering : Text.QtRendering
    style: big && textFormat !== Text.StyledText && textFormat !== Text.RichText ? Text.Outline : Text.Normal
    styleColor: color
    // Left to guess, Qt drew any text with a tag in it as HTML: a copied <img ...> showed as an empty
    // clipboard row, and a window or song title could load pictures.
    textFormat: Text.PlainText
    color: Colors.surfaceContent
    font.family: Style.font
    font.pixelSize: Style.textMd
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight

    Behavior on color {
        enabled: root.fades

        CAnim {}
    }

    // A "1" centered by its outline reads as sitting right of center: its flag reaches left while
    // the eye follows the stem. So a "1" is centered on its stem, where this font has it
    // (Style.oneStems; measured, since Qt gives a small glyph's outline in whole pixels), and
    // 10-19 move left by half the stem's offset. Until the font's "1" has been read, a typical
    // amount.
    readonly property string oneKey: optical && /^1\d?$/.test(text) ? `${font.family}|${font.weight}` : ""
    readonly property var one: oneKey === "" ? null : Style.oneStems[oneKey] ?? null
    // the point centered across: the ink's middle, or a "1"'s stem
    readonly property real middle: text === "1" && one ? one.stem * font.pixelSize : digits.tightBoundingRect.x + digits.tightBoundingRect.width / 2 + (oneKey === "" ? 0 : (one?.off ?? 0.09) * font.pixelSize * (text === "1" ? 1 : 0.5))
    onOneKeyChanged: if (oneKey !== "")
        Style.measureOne(font.family, font.weight, root)
    Component.onCompleted: if (oneKey !== "")
        Style.measureOne(font.family, font.weight, root)

    transform: Translate {
        readonly property real dpr: root.Window.window?.devicePixelRatio ?? 1

        x: root.optical ? Math.round((root.width / 2 - root.middle) * dpr) / dpr : 0
        y: root.optical ? Math.round((root.height / 2 - (glyphs.ascent + line.tightBoundingRect.y + line.tightBoundingRect.height / 2)) * dpr) / dpr : 0
    }

    FontMetrics {
        id: glyphs

        font: root.font
    }

    TextMetrics {
        id: digits

        font: root.font
        text: root.optical ? root.text : ""
    }

    // Up and down, numbers are centered by all ten digits' ink, not each one's own: a 2 sits flat
    // on the baseline while a 3 or 5 dips a hair below it, so each was nudged differently and the
    // 2 in the workspace numbers sat a pixel low. All digits now share one baseline.
    TextMetrics {
        id: line

        font: root.font
        text: !root.optical ? "" : /^\d+$/.test(root.text) ? "0123456789" : root.text
    }
}
