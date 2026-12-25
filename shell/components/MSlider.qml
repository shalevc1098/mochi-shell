import QtQuick
import qs.services
import qs.theme

// Material 3 Expressive slider: thick track split by a thin handle, optional icon inside.
// The handle thins out while held and the fill springs to new values when they change
// from outside (e.g. a volume key).
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0.05
    property string icon: ""
    property bool live: true
    property bool wheelEnabled: true // off inside scrolling pages so scrolling never changes values

    readonly property bool dragging: area.pressed
    readonly property real ratio: Style.clamp((value - from) / ((to - from) || 1), 0, 1)
    property real dragRatio: 0
    property real shown: dragging ? dragRatio : ratio

    readonly property real trackHeight: height - 8
    readonly property real trackRadius: Math.min(trackHeight / 2, Style.radiusMd)
    readonly property real handleWidth: dragging ? 2 : 4
    readonly property real gap: 5
    readonly property real handleX: shown * (width - handleWidth)

    signal moved(real value)
    signal iconClicked

    implicitWidth: 240
    implicitHeight: 44

    Spring on shown {
        enabled: !root.dragging
        kind: "fast"
        unit: root.width - root.handleWidth
    }

    // active part
    Rectangle {
        y: (root.height - root.trackHeight) / 2
        height: root.trackHeight
        width: Math.max(0, root.handleX - root.gap)
        visible: width > 0.5
        color: Colors.primary
        topLeftRadius: root.trackRadius
        bottomLeftRadius: root.trackRadius
        topRightRadius: Math.min(4, width / 2)
        bottomRightRadius: Math.min(4, width / 2)
    }

    // inactive part
    Rectangle {
        id: rest

        x: root.handleX + root.handleWidth + root.gap
        y: (root.height - root.trackHeight) / 2
        height: root.trackHeight
        width: Math.max(0, root.width - x)
        visible: width > 0.5
        color: Colors.track
        topRightRadius: root.trackRadius
        bottomRightRadius: root.trackRadius
        topLeftRadius: Math.min(4, width / 2)
        bottomLeftRadius: Math.min(4, width / 2)

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: Math.min(root.trackRadius, parent.width / 2) - 2
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: 4
            radius: 2
            color: Colors.primary
            visible: parent.width > 16
        }
    }

    // handle
    Rectangle {
        x: root.handleX
        width: root.handleWidth
        height: root.height
        radius: width / 2
        color: Colors.primary

        Behavior on width {
            Anim {
                kind: "fast"
            }
        }
    }

    Icon {
        id: glyph

        visible: root.icon !== ""
        x: Math.max(10, (root.trackHeight - size) / 2 + 2)
        anchors.verticalCenter: parent.verticalCenter
        icon: root.icon
        size: Math.min(22, root.trackHeight - 12)
        fill: 1
        color: root.handleX - root.gap > x + size + 4 ? Colors.primaryContent : Colors.softContent
    }

    MouseArea {
        id: area

        function update(x: real): void {
            root.dragRatio = Style.clamp(x / root.width, 0, 1);
            if (root.live)
                root.moved(root.from + root.dragRatio * (root.to - root.from));
        }

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                update(mouse.x);
        }
        onReleased: {
            if (!root.live)
                root.moved(root.from + root.dragRatio * (root.to - root.from));
        }
        onWheel: wheel => {
            if (!root.wheelEnabled || Ui.scrolling) {
                wheel.accepted = false;
                return;
            }
            const n = wheelSteps.take(wheel);
            if (n !== 0)
                root.moved(Style.clamp(root.value + n * root.step * (root.to - root.from), root.from, root.to));
        }
    }

    WheelSteps {
        id: wheelSteps
    }

    // tapping the icon (e.g. to mute) instead of seeking
    MouseArea {
        visible: glyph.visible
        x: glyph.x - 6
        width: glyph.width + 12
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: root.iconClicked()
    }
}
