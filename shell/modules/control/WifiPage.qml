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
    property bool all: false // every network, not just the first ones
    readonly property int few: 10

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
            values: Net.wifiEnabled ? Net.networks.slice(0, root.all ? undefined : root.few) : []
        }

        Column {
            id: entry

            required property var modelData
            readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe

            // the kinds a password is enough for (not a company's sign-in, nor old WEP)
            readonly property bool takesPassword: [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(modelData.security)
            property bool tried: false // you asked for it: a try NetworkManager makes itself says nothing
            property string failure: ""

            width: parent.width

            // a wrong password: the network counts as saved by then, so without asking again a
            // click just tried the same one for good
            Connections {
                target: entry.modelData

                function onConnectionFailed(reason: int): void {
                    if (!entry.tried)
                        return;
                    entry.tried = false;
                    const password = reason === ConnectionFailReason.NoSecrets && entry.takesPassword;
                    entry.failure = password ? "Wrong password? Try again" : reason === ConnectionFailReason.WifiNetworkLost ? "Out of reach" : "Couldn't connect";
                    if (password)
                        root.asking = entry.modelData;
                }
                function onConnectedChanged(): void {
                    if (entry.modelData.connected) {
                        entry.failure = "";
                        entry.tried = false;
                    }
                }
            }

            ListRow {
                width: parent.width
                icon: Net.wifiIcon(entry.modelData.signalStrength)
                title: entry.modelData.name
                subtitle: entry.modelData.connected ? "Connected" : entry.modelData.stateChanging ? "Connecting..." : entry.failure ? entry.failure : entry.modelData.known ? "Saved" : entry.secured ? "Secured" : "Open"
                trailing: entry.secured ? "lock" : ""
                selected: entry.modelData.connected
                busy: entry.modelData.stateChanging
                onClicked: {
                    const n = entry.modelData;
                    if (n.connected)
                        n.disconnect();
                    else if (n.known || !entry.secured) {
                        entry.failure = "";
                        entry.tried = true;
                        n.connect();
                    } else if (!entry.takesPassword)
                        entry.failure = "Needs setting up in NetworkManager first";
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
                            entry.failure = "";
                            entry.tried = true;
                            entry.modelData.connectWithPsk(psk.text);
                            root.asking = null;
                        }
                    }
                }
            }
        }
    }

    ListRow {
        visible: Net.wifiEnabled && !root.all && Net.networks.length > root.few
        width: parent.width
        icon: "expand_more"
        title: `Show ${Net.networks.length - root.few} more`
        onClicked: root.all = true
    }
}
