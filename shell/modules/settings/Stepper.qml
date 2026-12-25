import QtQuick
import qs.services
import qs.theme
import qs.components

// A number with - and + beside it, for sizes and times: one line instead of a slider's two.
// Hold a button to keep going (faster the longer it's held), or scroll over it.
Row {
    id: root

    property real value
    property real from: 0
    property real to: 100
    property real step: 1
    property int decimals: step < 1 ? 1 : 0
    property string suffix: "px"
    property string zeroText: "" // shown instead of 0 (e.g. "Auto")

    signal moved(real value)

    function nudge(steps: int): void {
        const v = Math.max(from, Math.min(to, Math.round((value + steps * step) / step) * step));
        if (v !== value)
            moved(Number(v.toFixed(decimals)));
    }

    spacing: 2

    IconButton {
        id: minus

        anchors.verticalCenter: parent.verticalCenter
        size: 32
        icon: "remove"
        enabled: root.value > root.from
        opacity: enabled ? 1 : 0.4
        onClicked: root.nudge(-1)
    }

    MText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(64, implicitWidth)
        horizontalAlignment: Text.AlignHCenter
        text: root.value === 0 && root.zeroText ? root.zeroText : `${Number(root.value).toFixed(root.decimals)}${root.suffix === "px" ? " px" : root.suffix}`
        font.features: ({
                "tnum": 1
            })

        WheelHandler {
            enabled: !Ui.scrolling
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => root.nudge(event.angleDelta.y > 0 ? 1 : -1)
        }
    }

    IconButton {
        id: plus

        anchors.verticalCenter: parent.verticalCenter
        size: 32
        icon: "add"
        enabled: root.value < root.to
        opacity: enabled ? 1 : 0.4
        onClicked: root.nudge(1)
    }

    // holding a button repeats it, speeding up
    Timer {
        id: repeat

        property int dir: 0
        property int count: 0

        interval: count < 1 ? 400 : count < 8 ? 110 : 45
        repeat: true
        running: dir !== 0
        onRunningChanged: count = 0
        onTriggered: {
            count++;
            root.nudge(dir);
        }
    }
    Binding {
        target: repeat
        property: "dir"
        value: minus.pressed ? -1 : plus.pressed ? 1 : 0
    }
}
