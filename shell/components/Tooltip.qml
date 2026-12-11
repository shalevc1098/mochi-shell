import QtQuick
import qs.config
import Quickshell
import qs.theme

// A short label beside an item once the pointer has rested on it for a moment (Material's plain
// tooltip). `show` is the caller's hover state; the label waits a beat so passing over a row of
// icons doesn't flash one under each.
PopupWindow {
    id: root

    required property Item target
    property string text
    // drawn instead of the text: a card of details (the weather's), in the panels' colors
    property Component body: null
    property bool show: false
    property bool above: false // for a bar at the bottom of the screen
    // where it shows: below | above | right | left (beside a bar on the left / right edge)
    property string side: above ? "above" : "below"
    property bool armed: false

    readonly property int edge: ({
            below: Edges.Bottom,
            above: Edges.Top,
            right: Edges.Right,
            left: Edges.Left
        })[side] ?? Edges.Bottom

    anchor.item: target
    anchor.rect.x: !target ? 0 : side === "right" ? target.width + 6 : side === "left" ? -6 : target.width / 2
    anchor.rect.y: !target ? 0 : side === "above" ? -6 : side === "below" ? target.height + 6 : target.height / 2
    anchor.rect.width: 1
    anchor.rect.height: 1
    anchor.edges: edge
    anchor.gravity: edge
    implicitWidth: Math.ceil(body ? card.implicitWidth + Style.gapLg * 2 : label.implicitWidth + Style.gapMd * 2)
    implicitHeight: Math.ceil(body ? card.implicitHeight + Style.gapLg * 2 : label.implicitHeight + Style.gapSm * 2)
    color: "transparent"
    visible: armed && show && text !== ""

    onShowChanged: {
        if (show)
            wait.restart();
        else
            armed = false;
    }

    Timer {
        id: wait

        interval: Config.bar.tooltipDelay
        onTriggered: root.armed = root.show
    }

    Rectangle {
        anchors.fill: parent
        radius: root.body ? Style.radiusLg : Style.radiusXs
        color: root.body ? Colors.panel : Colors.inverseSurface
        border.width: root.body ? 1 : 0
        border.color: Colors.outlineVariant

        // made only while it shows: nothing of it stays around between hovers
        Loader {
            id: card

            anchors.centerIn: parent
            active: root.body !== null && root.armed && root.show
            sourceComponent: root.body
        }

        MText {
            id: label

            anchors.centerIn: parent
            visible: !root.body
            text: root.text
            color: Colors.inverseOnSurface
            font.pixelSize: Style.textSm
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideNone
        }
    }
}
