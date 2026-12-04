import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// Popup at the bottom of the focused monitor for volume, mic, brightness, Caps / Num Lock and the
// keyboard layout. Pops up with a bounce when one changes (from keys, the bar, anywhere) and
// tucks away after a moment.
PanelWindow {
    id: root

    property bool shown: false
    property bool armed: false
    property string kind: "volume"   // volume | mic | brightness | caps | num | layout
    property real brightness: 0
    readonly property bool hasLevel: ["volume", "mic", "brightness"].includes(kind)
    readonly property bool lockOn: kind === "caps" ? LockKeys.caps : LockKeys.num

    screen: Quickshell.screens.find(s => s.name === Ui.focusedScreen()) ?? Quickshell.screens[0]
    anchors.bottom: true
    // room around the pill (320 x 60 at most) for its whole shadow: a window just around the pill
    // cut the shadow off a few pixels out, leaving a dark band that looked dropped too low
    margins.bottom: 54
    implicitWidth: 380
    implicitHeight: 120
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: shown || pill.opacity > 0.01
    mask: Region {}
    WlrLayershell.namespace: "mochi-osd"
    WlrLayershell.layer: WlrLayer.Overlay

    function show(what: string): void {
        if (!armed || !Config.osd.enabled)
            return;
        kind = what;
        shown = true;
        hide.restart();
    }

    // ignore the burst of changes while audio devices load or switch
    Timer {
        running: true
        interval: 1500
        onTriggered: root.armed = true
    }

    Timer {
        id: hide

        interval: Config.osd.timeout
        onTriggered: root.shown = false
    }

    Connections {
        target: Audio

        function onVolumeChanged(): void {
            root.show("volume");
        }
        function onMutedChanged(): void {
            root.show("volume");
        }
        function onMicMutedChanged(): void {
            root.show("mic");
        }
        function onSinkChanged(): void {
            root.armed = false;
            rearm.restart();
        }
    }

    Connections {
        target: Config.osd.enabled && Config.osd.brightness ? Brightness : null

        function onAdjusted(name: string, value: real): void {
            root.brightness = value;
            root.show("brightness");
        }
    }

    Connections {
        target: Config.osd.enabled && Config.osd.lockKeys ? LockKeys : null

        function onToggled(key: string, on: bool): void {
            root.show(key);
        }
    }

    Connections {
        target: Config.osd.enabled && Config.osd.keyboardLayout ? Kb : null

        function onKeymapChanged(): void {
            if (Kb.keymap)
                root.show("layout");
        }
    }

    // Caps / Num Lock are polled only while someone shows them
    readonly property bool watchingLocks: Config.osd.enabled && Config.osd.lockKeys
    onWatchingLocksChanged: LockKeys.watchers = Math.max(0, LockKeys.watchers + (watchingLocks ? 1 : -1))
    Component.onCompleted: if (watchingLocks)
        LockKeys.watchers++
    Component.onDestruction: if (watchingLocks)
        LockKeys.watchers = Math.max(0, LockKeys.watchers - 1)

    Timer {
        id: rearm

        interval: 600
        onTriggered: root.armed = true
    }

    // follows the pill's pop (scale and slide), or it would sit apart from it mid-animation
    Shadow {
        target: pill
        visible: Config.appearance.shadows && pill.opacity > 0.01
        radius: pill.radius
        blur: 24
        offsetY: 2
        strength: 0.35
        scale: pill.scale
        transform: Translate {
            y: lift.y
        }
    }

    Rectangle {
        id: pill

        readonly property bool mic: root.kind === "mic"
        readonly property real level: root.kind === "brightness" ? root.brightness : mic ? (Audio.micMuted ? 0 : Audio.micVolume) : (Audio.muted ? 0 : Audio.volume)
        readonly property string icon: {
            switch (root.kind) {
            case "mic":
                return Audio.micIcon;
            case "brightness":
                return level < 0.34 ? "brightness_low" : level < 0.67 ? "brightness_medium" : "brightness_high";
            case "caps":
                return "keyboard_capslock";
            case "num":
                return "dialpad";
            case "layout":
                return "keyboard";
            }
            return Audio.icon;
        }
        // what the toggles and the layout say instead of a level
        readonly property string label: {
            switch (root.kind) {
            case "caps":
                return LockKeys.caps ? "Caps Lock on" : "Caps Lock off";
            case "num":
                return LockKeys.num ? "Num Lock on" : "Num Lock off";
            case "layout":
                return Kb.keymap;
            }
            return "";
        }
        // the badge stays bright for "on" and goes quiet for "off"
        readonly property bool lit: root.hasLevel || root.kind === "layout" || root.lockOn

        anchors.centerIn: parent
        width: root.hasLevel ? 300 : Math.min(320, Math.max(220, labelText.implicitWidth + 44 + 8 + Style.gapMd + Style.gapXl + (codeChip.visible ? codeChip.width + Style.gapSm : 0)))
        height: 60
        radius: height / 2
        color: Colors.alpha(Colors.panel, Config.appearance.panelOpacity)
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.6
        transform: Translate {
            id: lift

            y: root.shown ? 0 : 24

            Behavior on y {
                Anim {
                    kind: root.shown ? "spatial" : "exit"
                }
            }
        }

        Behavior on opacity {
            Anim {
                kind: "effect"
            }
        }
        Behavior on scale {
            Anim {
                kind: root.shown ? "spatial" : "exit"
            }
        }

        Rectangle {
            id: badge

            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            radius: 22
            color: pill.lit ? Colors.primaryContainer : Colors.soft

            Icon {
                anchors.centerIn: parent
                icon: pill.icon
                size: 24
                fill: 1
                color: pill.lit ? Colors.primaryContainerContent : Colors.softContent
            }
        }

        // toggles and layout: a label (and the layout's short code)
        MText {
            id: labelText

            visible: !root.hasLevel
            anchors.left: badge.right
            anchors.leftMargin: Style.gapMd
            anchors.right: codeChip.visible ? codeChip.left : parent.right
            anchors.rightMargin: codeChip.visible ? Style.gapSm : Style.gapXl
            anchors.verticalCenter: parent.verticalCenter
            text: pill.label
            font.weight: Font.DemiBold
        }

        Rectangle {
            id: codeChip

            visible: root.kind === "layout" && Kb.code !== ""
            anchors.right: parent.right
            anchors.rightMargin: Style.gapMd
            anchors.verticalCenter: parent.verticalCenter
            width: codeText.implicitWidth + 16
            height: 28
            radius: 14
            color: Colors.soft

            MText {
                id: codeText

                anchors.centerIn: parent
                optical: true
                text: Kb.code
                color: Colors.softContent
                font.pixelSize: Style.textSm
                font.weight: Font.Bold
            }
        }

        Rectangle {
            id: track

            visible: root.hasLevel
            anchors.left: badge.right
            anchors.leftMargin: Style.gapMd
            anchors.right: value.left
            anchors.rightMargin: Style.gapMd
            anchors.verticalCenter: parent.verticalCenter
            height: 10
            radius: 5
            color: Colors.track

            Rectangle {
                height: parent.height
                radius: parent.radius
                width: Math.max(height, parent.width * Math.min(1, pill.level))
                color: Colors.primary
                visible: pill.level > 0.001

                Behavior on width {
                    Anim {
                        kind: "fast"
                    }
                }
            }
        }

        MText {
            id: value

            visible: root.hasLevel
            anchors.right: parent.right
            anchors.rightMargin: Style.gapLg
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            horizontalAlignment: Text.AlignRight
            text: root.kind !== "brightness" && (pill.mic ? Audio.micMuted : Audio.muted) ? "Off" : `${Math.round(pill.level * 100)}%`
            font.weight: Font.DemiBold
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
