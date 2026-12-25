import QtQuick
import Quickshell.Io
import qs.config
import qs.services
import qs.theme
import qs.components

// A module you define in `bar.custom` (see the README): an icon and/or text, commands for left,
// right and middle click and for scrolling, and optionally a command whose output is shown
// (refreshed every `interval` seconds and right after a click).
Chip {
    id: root

    tip: root.def?.name ?? ""

    required property int index
    readonly property var def: Config.bar.custom?.[index] ?? null
    readonly property string shownText: def?.textCommand && output !== "" ? output : (def?.text ?? "")
    property string output: ""

    function run(cmd: var): void {
        if (cmd) {
            Apps.run(String(cmd));
            refreshSoon.restart();
        }
    }

    padding: bar.padFor(widgetId, shownText !== "" ? Config.bar.modulePadding : Config.bar.iconPadding, 0)
    available: def && (def.icon || shownText !== "")
    onClicked: mouse => run(mouse.button === Qt.RightButton ? def?.rightCommand : mouse.button === Qt.MiddleButton ? def?.middleCommand : def?.command)
    onStep: n => {
        for (let i = 0; i < Math.min(3, Math.abs(n)); i++)
            run(n > 0 ? def?.scrollUpCommand : def?.scrollDownCommand);
    }

    Timer {
        interval: Math.max(1, Number(root.def?.interval ?? 5)) * 1000
        running: !!root.def?.textCommand
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!poll.running)
            poll.running = true
    }

    Timer {
        id: refreshSoon

        interval: 400
        onTriggered: if (root.def?.textCommand && !poll.running)
            poll.running = true
    }

    Process {
        id: poll

        command: ["sh", "-c", String(root.def?.textCommand ?? "")]
        stdout: StdioCollector {
            onStreamFinished: root.output = text.split("\n")[0].trim()
        }
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            visible: !!root.def?.icon
            icon: root.def?.icon ?? ""
            size: root.bar.iconFor(root.widgetId)
            color: root.bar.tint(Colors.surfaceVariantContent)
        }

        MText {
            visible: root.shownText !== ""
            width: Math.min(implicitWidth, root.vertical ? root.width - 4 : 260)
            text: root.shownText
            elide: Text.ElideRight
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
        }
    }
}
