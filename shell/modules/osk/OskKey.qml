import QtQuick
import qs.services
import qs.theme
import qs.components

// One key of the on-screen keyboard. A character key has `k` (and `s`, its shifted character);
// a named key has `sym` (Return, Left...); a modifier has `mod`; `action` is the keyboard's own
// (hide, caps). Keys repeat while held, like a real keyboard's.
Rectangle {
    id: root

    property string k: ""
    property string s: ""
    property string sym: ""
    property string mod: ""
    property string action: ""
    property string icon: ""
    property string text: ""

    readonly property string modState: mod ? Osk.mods[mod] : action === "caps" ? (Osk.caps ? "lock" : "") : ""
    readonly property bool lit: modState !== ""
    readonly property bool plain: k !== "" && !icon
    readonly property bool repeats: !mod && !action

    radius: Style.radiusMd
    color: lit ? Colors.primary : area.pressed ? Colors.hover : plain ? Colors.surfaceContainerHighest : Colors.secondaryContainer
    scale: area.pressed ? 0.94 : 1

    Behavior on color {
        CAnim {
            duration: Motion.effectFast
        }
    }
    Behavior on scale {
        Anim {
            kind: "press"
        }
    }

    readonly property color ink: lit ? Colors.primaryContent : area.pressed ? Colors.hoverContent : plain ? Colors.surfaceContent : Colors.secondaryContainerContent

    MText {
        anchors.centerIn: parent
        visible: !root.icon
        text: root.k ? Osk.label(root.k, root.s) : root.text
        color: root.ink
        font.pixelSize: root.k ? Style.textLg : Style.textSm
        font.weight: Font.Medium
        optical: root.k !== ""
    }

    // the other character on this key, small in the corner (digits and symbols)
    MText {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Style.gapXs + 1
        visible: root.s !== "" && !/^[a-z]$/.test(root.k)
        text: Osk.shift ? root.k : root.s
        color: root.ink
        opacity: 0.6
        font.pixelSize: Style.textXs
    }

    Icon {
        anchors.centerIn: parent
        visible: root.icon !== ""
        icon: root.icon
        size: Style.textLg + 4
        fill: root.modState === "lock" ? 1 : 0
        color: root.ink
    }

    // a modifier that stays on gets a bar under its icon
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.gapXs
        visible: root.modState === "lock"
        width: Math.min(parent.width / 3, 18)
        height: 2
        radius: 1
        color: root.ink
    }

    function fire(): void {
        if (mod)
            Osk.tapMod(mod);
        else if (action === "caps")
            Osk.caps = !Osk.caps;
        else if (action === "hide")
            Osk.hide();
        else
            Osk.press(k, s, sym);
    }

    MouseArea {
        id: area

        anchors.fill: parent
        onPressed: {
            root.fire();
            if (root.repeats)
                hold.restart();
        }
        onReleased: hold.stop()
        onCanceled: hold.stop()
    }

    // held: a pause, then the key again and again
    Timer {
        id: hold

        interval: 450
        repeat: true
        onTriggered: {
            interval = 40;
            root.fire();
        }
        onRunningChanged: if (!running)
            interval = 450
    }
}
