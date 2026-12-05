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
    implicitWidth: Math.ceil(label.implicitWidth + Style.gapMd * 2)
    implicitHeight: Math.ceil(label.implicitHeight + Style.gapSm * 2)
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
        radius: Style.radiusXs
        color: Colors.inverseSurface

        MText {
            id: label

            anchors.centerIn: parent
            text: root.text
            color: Colors.inverseOnSurface
            font.pixelSize: Style.textSm
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideNone
        }
    }
}
