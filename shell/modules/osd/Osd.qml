import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.theme
import qs.components

// Popup at the bottom (or top) of the focused monitor for volume, mic, brightness, Caps / Num
// Lock, the keyboard layout and the toggles (Wi-Fi, Bluetooth, keep awake, night light, power
// mode, do not disturb). Pops up with a bounce when one changes (from keys, the bar, a rule,
// anywhere) and tucks away after a moment.
PanelWindow {
    id: root

    property bool shown: false
    property bool armed: false
    // volume | mic | brightness | caps | num | layout | wifi | bluetooth | keepawake | nightlight |
    // powerprofile | dnd
    property string kind: "volume"
    property real brightness: 0
    readonly property bool hasLevel: ["volume", "mic", "brightness"].includes(kind)
    readonly property bool lockOn: kind === "caps" ? LockKeys.caps : LockKeys.num

    screen: Quickshell.screens.find(s => s.name === Ui.focusedScreen()) ?? Quickshell.screens[0]
    readonly property bool atTop: Config.osd.position === "top"
    anchors.bottom: !atTop
    anchors.top: atTop
    // room around the pill (320 x 60 at most) for its whole shadow: a window just around the pill
    // cut the shadow off a few pixels out, leaving a dark band that looked dropped too low
    // (`osd.bottom` is the distance from the edge it's at). Closer than that room, the pill moves
    // toward the edge inside the window instead (`edgeShift`).
    margins.bottom: Math.max(0, Config.osd.bottom - 30)
    margins.top: Math.max(0, Config.osd.bottom - 30)
    readonly property real edgeShift: Math.max(0, 30 - Config.osd.bottom) * (atTop ? -1 : 1)
    implicitWidth: Config.osd.width + 20 + 60
    implicitHeight: Config.osd.height + 60
    // Normal with no zone of its own: the compositor keeps it out of the space a bar or a docked
    // dock reserves on that edge, so it sits just above them rather than over them
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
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

    // the toggles: shown when one changes, whatever changed it
    readonly property bool wifiOn: Net.wifiEnabled
    readonly property bool btOn: Bt.enabled
    readonly property bool awakeOn: Ui.keepAwake || Rules.keepAwake
    readonly property bool nightOn: Tools.nightLight || Rules.nightLight
    readonly property int profile: PowerMode.profile
    readonly property bool dndOn: Notifs.dnd
    onWifiOnChanged: if (Config.osd.wifi && Net.hasWifi)
        show("wifi")
    onBtOnChanged: if (Config.osd.bluetooth && Bt.available)
        show("bluetooth")
    onAwakeOnChanged: if (Config.osd.keepAwake)
        show("keepawake")
    onNightOnChanged: if (Config.osd.nightLight && Tools.canNightLight)
        show("nightlight")
    onProfileChanged: if (Config.osd.powerProfile && PowerMode.ready)
        show("powerprofile")
    onDndOnChanged: if (Config.osd.dnd)
        show("dnd")

    Connections {
        target: Config.osd.enabled && Config.osd.keyboardLayout ? Kb : null

        function onKeymapChanged(): void {
            if (Kb.keymap)
                root.show("layout");
        }
    }

    // Caps / Num Lock are polled only while someone shows them
    readonly property bool watchingLocks: Config.osd.enabled && Config.osd.lockKeys
    // (runs for the first value too, while this is made: counting again in onCompleted kept the
    // polling on after the setting was turned off)
    onWatchingLocksChanged: LockKeys.watchers = Math.max(0, LockKeys.watchers + (watchingLocks ? 1 : -1))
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
        // close to the edge the window cuts the shadow off there: fade it out instead of a hard
        // line above a bar
        fadeSide: root.edgeShift === 0 ? "" : (root.atTop ? "top" : "bottom")
        fadeEdge: root.atTop ? 0 : root.height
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
            case "wifi":
                return root.wifiOn ? "wifi" : "wifi_off";
            case "bluetooth":
                return root.btOn ? "bluetooth" : "bluetooth_disabled";
            case "keepawake":
                return "coffee";
            case "nightlight":
                return "nightlight";
            case "powerprofile":
                return root.profile === PowerProfile.Performance ? "bolt" : root.profile === PowerProfile.PowerSaver ? "eco" : "balance";
            case "dnd":
                return root.dndOn ? "do_not_disturb_on" : "notifications";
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
            case "wifi":
                return root.wifiOn ? "Wi-Fi on" : "Wi-Fi off";
            case "bluetooth":
                return root.btOn ? "Bluetooth on" : "Bluetooth off";
            case "keepawake":
                return root.awakeOn ? "Keep awake on" : "Keep awake off";
            case "nightlight":
                return root.nightOn ? "Night light on" : "Night light off";
            case "powerprofile":
                return root.profile === PowerProfile.Performance ? "Performance" : root.profile === PowerProfile.PowerSaver ? "Power saver" : "Balanced";
            case "dnd":
                return root.dndOn ? "Do not disturb on" : "Do not disturb off";
            }
            return "";
        }
        // the badge stays bright for "on" and goes quiet for "off"
        readonly property bool lit: {
            switch (root.kind) {
            case "caps":
            case "num":
                return root.lockOn;
            case "wifi":
                return root.wifiOn;
            case "bluetooth":
                return root.btOn;
            case "keepawake":
                return root.awakeOn;
            case "nightlight":
                return root.nightOn;
            case "dnd":
                return root.dndOn;
            }
            return true;
        }

        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.edgeShift
        width: root.hasLevel ? Config.osd.width : Math.min(Config.osd.width + 20, Math.max(220, labelText.implicitWidth + 44 + 8 + Style.gapMd + Style.gapXl + (codeChip.visible ? codeChip.width + Style.gapSm : 0)))
        height: Config.osd.height
        radius: height / 2
        color: Colors.alpha(Colors.panel, Config.appearance.panelOpacity)
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.6
        transform: Translate {
            id: lift

            y: root.shown ? 0 : (root.atTop ? -24 : 24)

            Spring on y {
                kind: root.shown ? "spatial" : "exit"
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

            x: (pill.height - height) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: pill.height - 16
            height: width
            radius: width / 2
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

                Spring on width {
                    kind: "fast"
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
