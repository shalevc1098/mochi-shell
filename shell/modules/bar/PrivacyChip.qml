import QtQuick
import qs.services
import qs.theme
import qs.components

// Appears (with a pop) while the mic, camera or screen is in use, or a recording runs.
// Click while recording to stop it.
Chip {
    id: root

    tip: Privacy.summary + (Tools.recording ? "\nClick to stop recording" : "")

    // its own second tick: Time.now only moves once a minute when the bar clock hides seconds
    property real recNow: Date.now()
    readonly property real recSeconds: Tools.recording ? Math.max(0, (recNow - Tools.recordStart) / 1000) : 0

    implicitWidth: Privacy.any ? inner.width + padding * 2 : 0
    padding: Style.gapSm + 2
    color: Privacy.recording ? Colors.errorContainer : Colors.tertiaryContainer
    scale: Privacy.any ? (pressed ? 0.92 : 1) : 0.4
    onClicked: if (Tools.recording)
        Tools.toggleRecording("")

    Timer {
        running: Tools.recording
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.recNow = Date.now()
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Rectangle {
            visible: Privacy.recording
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 10
            radius: 5
            color: Colors.error
        }
        MText {
            visible: Privacy.recording
            anchors.verticalCenter: parent.verticalCenter
            text: Players.formatTime(root.recSeconds)
            color: Colors.errorContainerContent
            font.pixelSize: root.bar.textSmall
            font.weight: Font.DemiBold
        }
        Icon {
            visible: Privacy.mic
            anchors.verticalCenter: parent.verticalCenter
            icon: "mic"
            size: root.bar.iconSize - 2
            fill: 1
            color: Colors.tertiaryContainerContent
        }
        Icon {
            visible: Privacy.camera
            anchors.verticalCenter: parent.verticalCenter
            icon: "videocam"
            size: root.bar.iconSize - 2
            fill: 1
            color: Colors.tertiaryContainerContent
        }
        Icon {
            visible: Privacy.sharing
            anchors.verticalCenter: parent.verticalCenter
            icon: "screen_share"
            size: root.bar.iconSize - 2
            fill: 1
            color: Colors.tertiaryContainerContent
        }
    }
}
