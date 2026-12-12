import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Download / upload rate. Click opens the control center on the network page.
Chip {
    id: root

    readonly property bool bits: Config.bar.netSpeed.bits

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "wifi"
    available: Config.bar.netSpeed.download || Config.bar.netSpeed.upload
    onClicked: bar.openControl("wifi", root)

    Component.onCompleted: Net.speedWatchers++
    Component.onDestruction: Net.speedWatchers = Math.max(0, Net.speedWatchers - 1)

    // down a side bar: a size smaller, whole numbers from 10 up and no "/s" (5.4K, 12K, 614B),
    // so the widest value still fits across the bar
    readonly property real textSize: Math.round(root.bar.textFor(root.widgetId, root.bar.textSmall) * (root.vertical ? 0.85 : 1))
    function label(rate: real): string {
        const s = Net.formatRate(rate, root.bits);
        if (!root.vertical)
            return s;
        return s.replace("/s", "").replace(/^(\d{2,})\.\d/, "$1");
    }

    // widest value, so the pill doesn't jitter as numbers change
    TextMetrics {
        id: widest

        font.family: Style.font
        font.pixelSize: root.textSize
        text: root.vertical ? (root.bits ? "888Mb" : "888M") : root.bits ? "888.8Mb/s" : "888.8M"
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: Style.space(Config.bar.netSpeed.gap)

        Repeater {
            model: [["download", "arrow_downward", "rxRate"], ["upload", "arrow_upward", "txRate"]]

            Row {
                id: rate

                required property var modelData

                visible: Config.bar.netSpeed[modelData[0]]
                spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, -3)

                Icon {
                    visible: !root.vertical
                    anchors.verticalCenter: parent.verticalCenter
                    icon: rate.modelData[1]
                    size: root.bar.iconFor(root.widgetId) - 3
                    color: Net[rate.modelData[2]] > 1024 ? Colors.primary : root.bar.tint(Colors.surfaceVariantContent)
                }

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.vertical ? Math.min(widest.advanceWidth, root.bar.chipHeight - 2) : widest.advanceWidth
                    horizontalAlignment: root.vertical ? Text.AlignHCenter : Text.AlignLeft
                    text: root.label(Net[rate.modelData[2]])
                    font.pixelSize: root.textSize
                    font.features: ({
                            "tnum": 1
                        })
                }
            }
        }
    }
}
