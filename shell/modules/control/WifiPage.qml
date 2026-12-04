pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking
import qs.services
import qs.theme
import qs.components

// Wi-Fi networks. Known / open networks connect on click; secured ones ask for a password inline.
PageFrame {
    id: root

    property var asking: null

    title: "Wi-Fi"
    showSwitch: true
    checked: Net.wifiEnabled
    onToggled: Net.toggleWifi()

    Component.onCompleted: Net.setScanning(true)
    Component.onDestruction: Net.setScanning(false)

    MText {
        visible: !Net.wifiEnabled || Net.networks.length === 0
        width: parent.width
        height: 44
        horizontalAlignment: Text.AlignHCenter
        text: Net.wifiEnabled ? "Looking for networks..." : "Wi-Fi is off"
        color: Colors.surfaceVariantContent
    }

    Repeater {
        // diffed: a rescan re-sorts by signal, and a plain array model rebuilt every row (wiping
        // a half-typed password)
        model: ScriptModel {
            values: Net.wifiEnabled ? Net.networks.slice(0, 10) : []
        }

        Column {
            id: entry

            required property var modelData
            readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe

            width: parent.width

            ListRow {
                width: parent.width
                icon: Net.wifiIcon(entry.modelData.signalStrength)
                title: entry.modelData.name
                subtitle: entry.modelData.connected ? "Connected" : entry.modelData.stateChanging ? "Connecting..." : entry.modelData.known ? "Saved" : entry.secured ? "Secured" : "Open"
                trailing: entry.secured ? "lock" : ""
                selected: entry.modelData.connected
                busy: entry.modelData.stateChanging
                onClicked: {
                    const n = entry.modelData;
                    if (n.connected)
                        n.disconnect();
                    else if (n.known || !entry.secured)
                        n.connect();
                    else
                        root.asking = root.asking === n ? null : n;
                }
            }

            // inline password prompt
            Rectangle {
                visible: root.asking === entry.modelData
                width: parent.width
                height: visible ? 48 : 0
                radius: height / 2
                color: Colors.field

                TextInput {
                    id: psk

                    anchors.left: parent.left
                    anchors.leftMargin: Style.gapLg
                    anchors.right: go.left
                    anchors.rightMargin: Style.gapSm
                    anchors.verticalCenter: parent.verticalCenter
                    echoMode: TextInput.Password
                    color: Colors.surfaceContent
                    font.family: Style.font
                    font.pixelSize: Style.textMd
                    focus: visible
                    onVisibleChanged: if (visible) {
                        text = "";
                        forceActiveFocus();
                    }
                    onAccepted: go.clicked()

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: psk.text === ""
                        text: "Password"
                        color: Colors.surfaceVariantContent
                    }
                }

                IconButton {
                    id: go

                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "arrow_forward"
                    variant: "filled"
                    onClicked: {
                        if (psk.text.length > 0) {
                            entry.modelData.connectWithPsk(psk.text);
                            root.asking = null;
                        }
                    }
                }
            }
        }
    }
}
