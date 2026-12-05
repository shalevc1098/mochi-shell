import QtQuick

// What's inside a bar module: its items side by side, or stacked (icon above value) on a bar
// down the side of the screen. Placed by hand, exactly as the Row with middle-anchored items it
// replaces placed them: one after another (hidden or empty items take no room), centered across
// at round(H / 2) - round(h / 2) (what anchoring to the middle gives). The items mustn't have
// anchors of their own.
//   Not a Row that hands its items to a Column on a side bar: an item hidden when it moved
// over and shown later was never drawn (the Bluetooth icon, whose service comes up after the
// bar). And nothing is measured while this is hidden: hiding a module hides everything in it,
// which read as "empty" and kept the module hidden.
Item {
    id: root

    required property Item chip
    property real spacing: 0
    readonly property bool vertical: chip?.bar?.vertical ?? false

    function half(v: real): real {
        return Math.floor(v / 2 + 0.5);
    }

    function relayout(): void {
        if (!visible)
            return;
        const shown = c => c.visible && c.width > 0 && c.height > 0;
        let across = 0;
        for (const c of children)
            if (shown(c))
                across = Math.max(across, vertical ? c.width : c.height);
        let along = 0, n = 0;
        for (const c of children) {
            if (!shown(c))
                continue;
            if (vertical) {
                c.x = half(width) - half(c.width);
                c.y = along;
                along += c.height + spacing;
            } else {
                c.x = along;
                c.y = half(height) - half(c.height);
                along += c.width + spacing;
            }
            n++;
        }
        const length = n > 0 ? along - spacing : 0;
        implicitWidth = vertical ? across : length;
        implicitHeight = vertical ? length : across;
    }

    // as tall as the bar's modules along a top or bottom bar (like the Row it replaces), as
    // wide as the module down the side (the bar's size, not the module's: that follows this)
    width: vertical ? (parent?.width ?? implicitWidth) : implicitWidth
    height: vertical ? implicitHeight : (chip?.bar?.chipHeight ?? implicitHeight)
    onWidthChanged: relayout()
    onHeightChanged: relayout()
    onVerticalChanged: relayout()
    onSpacingChanged: relayout()
    // (a moment later: shown or hidden is what decides whether the module itself is shown, and
    // measuring right then looped back into that)
    onVisibleChanged: Qt.callLater(relayout)

    // follow every item's size and visibility
    property var watched: []
    onChildrenChanged: {
        for (const c of children)
            if (!watched.includes(c)) {
                watched.push(c);
                c.widthChanged.connect(relayout);
                c.heightChanged.connect(relayout);
                c.visibleChanged.connect(() => Qt.callLater(relayout));
            }
        relayout();
    }
    Component.onCompleted: relayout()
}
