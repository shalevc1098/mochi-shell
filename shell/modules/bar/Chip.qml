import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Clickable pill used by most bar modules. Squishes on press, highlights while its panel is open.
Rectangle {
    id: root

    required property var bar
    property bool active: false
    property real padding: bar.padFor(widgetId, Config.bar.widePadding, 0)
    default property alias content: inner.data
    property alias hovered: area.containsMouse
    property alias pressed: area.pressed
    property alias area: area
    // what this chip is, or what it shows in detail, once the pointer rests on it
    property string tip: ""
    // drawn in the tooltip instead of `tip` (which still decides whether there is one)
    property Component tipBody: null
    // its id in the bar layout (set by the bar): what bar.widgets says its clicks and scrolls do
    property string widgetId: ""
    // false: nothing to show (no battery, no player...): it takes no room on the bar
    property bool available: true
    // on a bar down the side of the screen: as wide as the bar's modules are tall, and as tall
    // as what's inside (stacked)
    readonly property bool vertical: bar.vertical

    function actionContext(): var {
        return {
            screen: root.bar.screen?.name ?? "",
            rect: root.bar.rectOf(root)
        };
    }

    signal clicked(var mouse)
    signal wheel(var event)
    // whole wheel steps (see WheelSteps): +1 per notch up, -1 per notch down
    signal step(int steps)

    implicitHeight: !available ? 0 : vertical ? inner.childrenRect.height + padding * 2 : bar.chipHeight
    implicitWidth: !available ? 0 : vertical ? bar.chipHeight : inner.childrenRect.width + padding * 2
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
        onClicked: mouse => {
            const trigger = mouse.button === Qt.RightButton ? "right" : mouse.button === Qt.MiddleButton ? "middle" : "left";
            const action = Actions.forWidget(root.widgetId, trigger);
            if (action)
                Actions.run(action, root.actionContext());
            else
                root.clicked(mouse);
        }
        onWheel: event => {
            // with either direction set, the wheel is the actions' (an unset one does nothing)
            const up = Actions.forWidget(root.widgetId, "scrollUp");
            const down = Actions.forWidget(root.widgetId, "scrollDown");
            const n = wheelSteps.take(event);
            if (up || down) {
                for (let i = 0; i < Math.abs(n); i++)
                    Actions.run(n > 0 ? up : down, root.actionContext());
                return;
            }
            root.wheel(event);
            if (n !== 0)
                root.step(n);
        }
    }

    Tooltip {
        target: root
        text: root.tip
        body: root.tipBody
        show: root.hovered && !root.active && !root.pressed
        side: root.bar.tooltipSide
    }

    // the squish is for the pill: its content stays at full size (scaled text and icons blur)
    Item {
        id: inner

        scale: 1 / root.scale
        x: root.vertical ? 0 : root.padding
        y: root.vertical ? root.padding : 0
        height: root.vertical ? childrenRect.height : root.bar.chipHeight
        width: root.vertical ? root.bar.chipHeight : childrenRect.width
    }
}
