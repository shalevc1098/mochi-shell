pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.theme
import qs.components

PageFrame {
    id: root

    property bool all: false // every device, not just the first ones
    readonly property int few: 10

    title: "Bluetooth"
    showSwitch: true
    checked: Bt.enabled
    actionIcon: "radar"
    actionActive: Bt.adapter?.discovering ?? false
    onToggled: Bt.toggle()
    onAction: Bt.setScanning(!(Bt.adapter?.discovering ?? false))

    Component.onDestruction: Bt.setScanning(false)

    MText {
        visible: !Bt.enabled || Bt.devices.length === 0
        width: parent.width
        height: 44
        horizontalAlignment: Text.AlignHCenter
        text: !Bt.available ? "No Bluetooth adapter" : !Bt.enabled ? "Bluetooth is off" : "No devices yet, tap the radar to scan"
        color: Colors.surfaceVariantContent
    }

    Repeater {
        // diffed: pairing re-sorts the list, and a rebuilt row forgot it was trying to connect
        model: ScriptModel {
            values: Bt.enabled ? Bt.devices.slice(0, root.all ? undefined : root.few) : []
        }

        ListRow {
            id: row

            required property var modelData
            // a connect or pair you started that ended without connecting: say so for a moment
            property bool trying: false
            property bool failed: false

            width: parent.width
            icon: Bt.deviceIcon(modelData)
            title: modelData.name || modelData.deviceName || modelData.address
            subtitle: {
                const d = modelData;
                if (d.pairing)
                    return "Pairing...";
                if (failed)
                    return "Couldn't connect. Is it on and nearby?";
                if (d.state === BluetoothDeviceState.Connecting)
                    return "Connecting...";
                if (d.connected)
                    return "Connected";
                return d.paired ? "Paired" : "Available";
            }
            selected: modelData.connected
            // the battery at the end of the row, while connected
            readonly property real level: modelData.connected ? Bt.level(modelData) : -1
            trailing: level >= 0 ? Bt.batteryIcon(level) : ""
            trailingText: level >= 0 ? `${Math.round(level * 100)}%` : ""
            onClicked: {
                failed = false;
                if (modelData.connected) {
                    modelData.disconnect();
                    return;
                }
                trying = true;
                if (!modelData.paired)
                    modelData.pair();
                else
                    modelData.connect();
            }

            Connections {
                target: row.modelData

                function settle(): void {
                    const d = row.modelData;
                    if (!row.trying || d.state === BluetoothDeviceState.Connecting || d.pairing)
                        return;
                    row.trying = false;
                    if (!d.connected) {
                        row.failed = true;
                        failedTimer.restart();
                    }
                }

                function onStateChanged(): void {
                    settle();
                }

                function onPairingChanged(): void {
                    // a finished pairing goes on to connect; a failed one just stops
                    if (!row.modelData.pairing && !row.modelData.paired)
                        settle();
                }
            }

            Timer {
                id: failedTimer

                interval: 5000
                onTriggered: row.failed = false
            }
        }
    }

    ListRow {
        visible: Bt.enabled && !root.all && Bt.devices.length > root.few
        width: parent.width
        icon: "expand_more"
        title: `Show ${Bt.devices.length - root.few} more`
        onClicked: root.all = true
    }
}
