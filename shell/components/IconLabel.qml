import QtQuick
import qs.theme

// A Material Symbols icon and its label, lined up by what you see:
// - the gap is measured from the icon's ink, not its box: the glyphs carry different side
//   padding (undo 3 px, edit_document none), so one spacing gave every button a different gap
//   (in a list, `slot` keeps the labels in a column instead)
// - the icon's frame is centered on the label's capital letters, not on the label's line box:
//   by their boxes, icons sat about a pixel low next to the text
Item {
    id: root

    property alias icon: glyph.icon
    property alias iconSize: glyph.size
    property alias iconFill: glyph.fill
    property alias iconColor: glyph.color
    property alias text: label.text
    property alias font: label.font
    // the icon and the label each fade to it: the icon following the label's color chased it,
    // restarting its fade on every frame of the label's, so a selected row's icon stayed white on
    // the light fill until the label was done
    property color color: Colors.surfaceContent
    property real gap: Style.labelGap
    // > 0: the icon centered (by its ink) in a slot this wide and the label after it, so labels
    // in a list (a menu) line up whatever their icons
    property real slot: 0
    readonly property bool hasIcon: glyph.icon !== ""
    // the glyph's ink relative to its pen position (left edge to right edge)
    readonly property rect ink: hasIcon ? iconMetrics.tightBoundingRect(glyph.icon) : Qt.rect(0, 0, 0, 0)
    readonly property real capHeight: -labelMetrics.tightBoundingRect("H").y
    readonly property real dpr: Window.window?.devicePixelRatio ?? 1

    readonly property real iconWidth: slot > 0 ? slot : ink.width
    implicitWidth: (hasIcon || slot > 0 ? iconWidth + gap : 0) + label.implicitWidth
    implicitHeight: Math.max(label.implicitHeight, hasIcon ? glyph.implicitHeight : 0)

    FontMetrics {
        id: iconMetrics

        font: glyph.font
    }

    FontMetrics {
        id: labelMetrics

        font: label.font
    }

    Icon {
        id: glyph

        visible: root.hasIcon
        x: Math.round(((root.iconWidth - root.ink.width) / 2 - root.ink.x) * root.dpr) / root.dpr
        // centered on the label's capitals: the glyphs' frame (the size above the baseline),
        // raised by how far Material Symbols draw below it (measured: ~5.6 % of the size)
        y: Math.round((label.y + label.baselineOffset - root.capHeight / 2 - (baselineOffset - size / 2) - size * 0.056) * root.dpr) / root.dpr
        color: root.color
    }

    MText {
        id: label

        x: root.hasIcon || root.slot > 0 ? root.iconWidth + root.gap : 0
        anchors.verticalCenter: parent.verticalCenter
        color: root.color
    }
}
