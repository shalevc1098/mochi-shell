import QtQuick
import qs.theme
import qs.components

// Clickable pill used by most bar modules. Squishes on press, highlights while its panel is open.
Rectangle {
    id: root

    required property var bar
    property bool active: false
    property real padding: Style.gapMd
    default property alias content: inner.data
    property alias hovered: area.containsMouse
    property alias pressed: area.pressed
    property alias area: area
    // what this chip is, or what it shows in detail, once the pointer rests on it
    property string tip: ""

    signal clicked(var mouse)
    signal wheel(var event)
    // whole wheel steps (see WheelSteps): +1 per notch up, -1 per notch down
    signal step(int steps)

    implicitHeight: bar.chipHeight
    implicitWidth: inner.childrenRect.width + padding * 2
    radius: bar.radiusFor(height)
    color: active ? Colors.soft : Colors.alpha(Colors.soft, 0)
    scale: area.held ? 0.92 : 1

    Behavior on scale {
        Anim {
            kind: "press"
        }
    }
    Behavior on color {
        CAnim {}
    }

    WheelSteps {
        id: wheelSteps
    }

    StateLayer {
        id: area

        color: Colors.surfaceContent
        hoverOpacity: Colors.crisp ? 0.1 : 0.08
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => root.clicked(mouse)
        onWheel: event => {
            root.wheel(event);
            const n = wheelSteps.take(event);
            if (n !== 0)
                root.step(n);
        }
    }

    Tooltip {
        target: root
        text: root.tip
        show: root.hovered && !root.active && !root.pressed
        above: !root.bar.atTop
    }

    // the squish is for the pill: its content stays at full size (scaled text and icons blur)
    Item {
        id: inner

        scale: 1 / root.scale
        x: root.padding
        height: parent.height
        width: childrenRect.width
    }
}
