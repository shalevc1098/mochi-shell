import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Appears (with a pop) while the mic, camera or screen is in use, a recording runs, or the replay
// buffer keeps the last seconds. Click while recording to stop it; else with the replay buffer on,
// click to save a replay.
Chip {
    id: root

    readonly property bool replay: Replay.running && Config.replay.showInBar
    tip: [Privacy.any ? Privacy.summary : "", replay ? `Replay buffer: the last ${Config.replay.seconds} s` : "", Tools.recording ? "Click to stop recording" : replay ? "Click to save a replay" : ""].filter(t => t).join("\n")

    // its own second tick: Time.now only moves once a minute when the bar clock hides seconds
    property real recNow: Date.now()
    readonly property real recSeconds: Tools.recording ? Math.max(0, (recNow - Tools.recordStart) / 1000) : 0

    available: Privacy.any || replay
    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    color: Privacy.recording ? Colors.errorContainer : Colors.tertiaryContainer
    scale: available ? (pressed ? 0.92 : 1) : 0.4
    onClicked: {
        if (Tools.recording)
            Tools.toggleRecording("");
        else if (Replay.running)
            Replay.save();
    }

    Timer {
        running: Tools.recording
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.recNow = Date.now()
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Rectangle {
            visible: Privacy.recording
            width: 10
            height: 10
            radius: 5
            color: Colors.error
        }
        MText {
            visible: Privacy.recording
            text: Players.formatTime(root.recSeconds)
            color: Colors.errorContainerContent
            font.pixelSize: Math.round(root.bar.textFor(root.widgetId, root.bar.textSmall) * (root.vertical ? 0.85 : 1))
            font.weight: Font.DemiBold
        }
        Icon {
            visible: Privacy.mic
            icon: "mic"
            size: root.bar.iconFor(root.widgetId) - 2
            fill: 1
            color: Colors.tertiaryContainerContent
        }
        Icon {
            visible: Privacy.camera
            icon: "videocam"
            size: root.bar.iconFor(root.widgetId) - 2
            fill: 1
            color: Colors.tertiaryContainerContent
        }
        // (the replay buffer's own capture shows as this, not as sharing the screen)
        Icon {
            visible: root.replay
            icon: "replay"
            size: root.bar.iconFor(root.widgetId) - 2
            fill: 1
            color: Colors.tertiaryContainerContent
        }
        Icon {
            visible: Privacy.sharing && !root.replay
            icon: "screen_share"
            size: root.bar.iconFor(root.widgetId) - 2
            fill: 1
            color: Colors.tertiaryContainerContent
        }
    }
}
