import QtQuick
import qs.config
import qs.theme

// Empty gap ("spacer") or a thin divider line ("separator"). Both can be used many times.
Item {
    id: root

    required property var bar
    property string widgetId: "" // set by the bar: its own settings (bar.widgets)
    required property string kind

    // along the bar: its length; across: as thick as the modules (turned for a side bar)
    readonly property real length: kind === "separator" ? 9 : Math.max(1, Config.bar.spacerWidth)
    implicitWidth: bar.vertical ? bar.chipHeight : length
    implicitHeight: bar.vertical ? length : bar.chipHeight

    Rectangle {
        visible: root.kind === "separator"
        anchors.centerIn: parent
        width: root.bar.vertical ? Math.round(parent.width * 0.5) : 1
        height: root.bar.vertical ? 1 : Math.round(parent.height * 0.5)
        radius: 0.5
        color: Colors.outlineVariant
    }
}
