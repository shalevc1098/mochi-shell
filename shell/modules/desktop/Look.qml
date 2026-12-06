import QtQuick
import qs.config
import qs.theme

// One desktop widget's own colors. Its accent (`accent`: primary | secondary | tertiary, or a
// #rrggbb) stands in for the theme's primary roles, and its card (`cardColor`: bar | dark | tinted |
// neutral, at `opacity`) sits behind it. Bar is the default: the bar's own color and see-through,
// so the widgets look like part of the same shell as the bar, and follow it when it changes.
QtObject {
    id: look

    required property var widget
    property string fallback: "primary" // the accent when the widget names none
    property string baseKind: "bar" // the card when it names no color
    property real baseOpacity: 1 // for the cards other than the bar's

    readonly property string family: String(widget?.accent || fallback)
    readonly property bool custom: /^#[0-9a-fA-F]{6}$/.test(family)
    readonly property string kind: String(widget?.cardColor || baseKind)
    readonly property real opacity: Math.max(0, Math.min(1, Number(widget?.opacity ?? (kind === "bar" ? Config.bar.opacity : baseOpacity))))

    // a custom color's other tones: its hue at Material's tone lightness (the theme's own come
    // from matugen; this is near enough for a card or a highlight)
    function tone(t: real): color {
        const c = Qt.color(family);
        return Qt.hsla(Math.max(0, c.hslHue), c.hslSaturation, t / 100, 1);
    }
    function pick(p: color, s: color, t: color, c: color): color {
        return custom ? c : family === "secondary" ? s : family === "tertiary" ? t : p;
    }

    readonly property color accent: pick(Colors.primary, Colors.secondary, Colors.tertiary, custom ? Qt.color(family) : "black")
    readonly property color accentContent: pick(Colors.primaryContent, Colors.secondaryContent, Colors.tertiaryContent, custom ? tone(Qt.color(family).hslLightness > 0.6 ? 10 : 98) : "black")
    readonly property color accentContainer: pick(Colors.primaryContainer, Colors.secondaryContainer, Colors.tertiaryContainer, custom ? tone(Colors.dark ? 30 : 90) : "black")
    readonly property color accentContainerContent: pick(Colors.primaryContainerContent, Colors.secondaryContainerContent, Colors.tertiaryContainerContent, custom ? tone(Colors.dark ? 90 : 10) : "black")
    // the hands and digits take a custom color as it is: it's what was picked
    readonly property color accentFixed: pick(Colors.primaryFixed, Colors.secondaryFixed, Colors.tertiaryFixed, custom ? Qt.color(family) : "black")
    readonly property color accentFixedDim: pick(Colors.primaryFixedDim, Colors.secondaryFixedDim, Colors.tertiaryFixedDim, custom ? tone(80) : "black")
    readonly property color accentFixedVariantContent: pick(Colors.primaryFixedVariantContent, Colors.secondaryFixedVariantContent, Colors.tertiaryFixedVariantContent, custom ? tone(30) : "black")

    readonly property color card: Colors.alpha(kind === "neutral" ? Colors.surfaceContainer : kind === "tinted" ? Colors.widget : kind === "dark" ? Colors.surface : Colors.role(Config.bar.background, Colors.panel), opacity)
}
