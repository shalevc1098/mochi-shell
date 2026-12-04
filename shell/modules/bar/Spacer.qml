import QtQuick
import qs.config
import qs.theme

// Empty gap ("spacer") or a thin divider line ("separator"). Both can be used many times.
Item {
    id: root

    required property var bar
    required property string kind

    implicitWidth: kind === "separator" ? 9 : Math.max(1, Config.bar.spacerWidth)
    implicitHeight: bar.chipHeight

    Rectangle {
        visible: root.kind === "separator"
        anchors.centerIn: parent
        width: 1
        height: Math.round(parent.height * 0.5)
        radius: 0.5
        color: Colors.outlineVariant
    }
}
