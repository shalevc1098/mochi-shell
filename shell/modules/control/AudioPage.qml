pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.theme
import qs.components

PageFrame {
    id: root

    property bool inputs: false

    title: inputs ? "Microphone" : "Sound output"

    Repeater {
        model: root.inputs ? Audio.sources : Audio.sinks

        ListRow {
            required property var modelData
            readonly property bool current: modelData === (root.inputs ? Audio.source : Audio.sink)

            width: parent.width
            icon: root.inputs ? "mic" : (modelData.name ?? "").includes("bluez") ? "headphones" : "speaker"
            title: Audio.nodeName(modelData)
            subtitle: current ? "In use" : ""
            selected: current
            onClicked: root.inputs ? Audio.setSource(modelData) : Audio.setSink(modelData)
        }
    }

    // per-app volume (playback streams)
    MText {
        visible: !root.inputs && Audio.streams.length > 0
        topPadding: Style.gapSm
        leftPadding: Style.gapSm
        text: "Apps"
        color: Colors.primary
        font.weight: Font.DemiBold
    }

    Repeater {
        model: root.inputs ? [] : Audio.streams

        Row {
            id: app

            required property var modelData
            readonly property var props: modelData.properties ?? {}

            width: parent.width
            spacing: Style.gapSm
            leftPadding: Style.gapSm

            AppIcon {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 28
                name: app.props["application.icon-name"] ?? (app.props["application.process.binary"] ?? "")
                fallback: "audio-x-generic"
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 28 - Style.gapSm * 3

                MText {
                    width: parent.width
                    text: app.props["application.name"] ?? Audio.nodeName(app.modelData)
                    font.pixelSize: Style.textSm
                    font.weight: Font.Medium
                }

                MSlider {
                    width: parent.width
                    height: 28
                    value: app.modelData.audio?.muted ? 0 : (app.modelData.audio?.volume ?? 0)
                    onMoved: v => {
                        if (app.modelData.audio) {
                            app.modelData.audio.muted = false;
                            app.modelData.audio.volume = v;
                        }
                    }
                }
            }
        }
    }
}
