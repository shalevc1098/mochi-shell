import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Download / upload rate. Click opens the control center on the network page.
Chip {
    id: root

    readonly property bool bits: Config.bar.netSpeed.bits

    padding: Style.gapSm + 2
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "wifi"
    implicitWidth: Config.bar.netSpeed.download || Config.bar.netSpeed.upload ? inner.width + padding * 2 : 0
    onClicked: bar.openControl("wifi", root)

    Component.onCompleted: Net.speedWatchers++
    Component.onDestruction: Net.speedWatchers = Math.max(0, Net.speedWatchers - 1)

    // widest value, so the pill doesn't jitter as numbers change
    TextMetrics {
        id: widest

        font.family: Style.font
        font.pixelSize: root.bar.textSmall
        text: root.bits ? "888.8Mb/s" : "888.8M"
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.gapSm

        Repeater {
            model: [["download", "arrow_downward", "rxRate"], ["upload", "arrow_upward", "txRate"]]

            Row {
                id: rate

                required property var modelData

                visible: Config.bar.netSpeed[modelData[0]]
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: rate.modelData[1]
                    size: root.bar.iconSize - 3
                    color: Net[rate.modelData[2]] > 1024 ? Colors.primary : Colors.surfaceVariantContent
                }

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: widest.advanceWidth
                    text: Net.formatRate(Net[rate.modelData[2]], root.bits)
                    font.pixelSize: root.bar.textSmall
                    font.features: ({
                            "tnum": 1
                        })
                }
            }
        }
    }
}
